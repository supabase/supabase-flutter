import 'dart:async';

import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import '../utils.dart';

Uri _callbackUrl(String expiresIn, {String? type}) => Uri.parse(
  'http://localhost/callback#access_token=my_access_token'
  '&expires_in=$expiresIn'
  '&refresh_token=my_refresh_token'
  '&token_type=bearer'
  '${type == null ? '' : '&type=$type'}',
);

void main() {
  late AuthClient client;

  setUp(() {
    client = AuthClient(
      url: 'https://example.supabase.co',
      httpClient: MockSupabaseHttpClient()..stubUser(),
      asyncStorage: TestAsyncStorage(),
      flowType: AuthFlowType.implicit,
    );
  });

  group('getSessionFromUrl', () {
    test('reads the session when expires_in is a whole number', () async {
      final response = await client.getSessionFromUrl(_callbackUrl('3600'));

      expect(response.session.expiresIn, 3600);
    });

    for (final expiresIn in ['3600.0', '1e3', 'abc', '']) {
      test('throws an AuthException when expires_in is "$expiresIn"', () async {
        await expectLater(
          client.getSessionFromUrl(_callbackUrl(expiresIn)),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              'Invalid expires_in detected.',
            ),
          ),
        );
      });
    }

    test('takes the message from error without error_description', () async {
      await expectLater(
        client.getSessionFromUrl(
          Uri.parse('http://localhost/callback#error=access_denied'),
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'access_denied',
          ),
        ),
      );
    });

    for (final (type, redirectType) in [
      ('recovery', AuthRedirectType.passwordRecovery),
      ('email_change', AuthRedirectType.emailChange),
      ('magiclink', AuthRedirectType.signIn),
      (null, AuthRedirectType.signIn),
    ]) {
      test('reports a $type link as ${redirectType.name}', () async {
        final response = await client.getSessionFromUrl(
          _callbackUrl('3600', type: type),
        );

        expect(response.redirectType, redirectType);
      });
    }

    for (final (heldUserId, expected) in [
      (testUserId, AuthChangeEvent.userUpdated),
      ('another-user-id', AuthChangeEvent.signedIn),
      (null, AuthChangeEvent.signedIn),
    ]) {
      test(
        'stores the user of an email_change link and emits '
        '${expected.name} with a held session of ${heldUserId ?? 'no user'}',
        () async {
          final implicitClient = AuthClient(
            url: 'https://example.supabase.co',
            httpClient: MockSupabaseHttpClient()
              ..stubUser(user: testUserJson(email: 'new@email.com')),
            asyncStorage: TestAsyncStorage(),
            flowType: AuthFlowType.implicit,
          );
          addTearDown(implicitClient.dispose);
          if (heldUserId != null) {
            await signInTestUser(implicitClient, userId: heldUserId);
          }
          final events = <AuthChangeEvent>[];
          final subscription = implicitClient.onAuthStateChange.listen(
            (state) => events.add(state.event),
          );
          addTearDown(subscription.cancel);

          final response = await implicitClient.getSessionFromUrl(
            _callbackUrl('3600', type: 'email_change'),
          );
          await pumpEventQueue();

          expect(response.session.user.email, 'new@email.com');
          expect(response.redirectType, AuthRedirectType.emailChange);
          expect(implicitClient.currentUser?.email, 'new@email.com');
          expect(events, [AuthChangeEvent.initialSession, expected]);
        },
      );
    }

    test(
      'decides the email_change event against the restored session',
      () async {
        final storage = _GatedStorage();
        final signedIn = AuthClient(
          url: 'https://example.supabase.co',
          httpClient: MockSupabaseHttpClient(),
          asyncStorage: storage,
          persistSession: true,
        );
        await signInTestUser(signedIn);
        await signedIn.dispose();
        storage.gate = Completer<void>();
        final implicitClient = AuthClient(
          url: 'https://example.supabase.co',
          httpClient: MockSupabaseHttpClient()
            ..stubUser(user: testUserJson(email: 'new@email.com')),
          asyncStorage: storage,
          persistSession: true,
          autoRefreshToken: false,
          flowType: AuthFlowType.implicit,
        );
        addTearDown(implicitClient.dispose);
        final events = <AuthChangeEvent>[];
        final subscription = implicitClient.onAuthStateChange.listen(
          (state) => events.add(state.event),
        );
        addTearDown(subscription.cancel);

        final response = implicitClient.getSessionFromUrl(
          _callbackUrl('3600', type: 'email_change'),
        );
        await pumpEventQueue();
        storage.gate!.complete();
        await response;
        await pumpEventQueue();

        expect(implicitClient.currentUser?.email, 'new@email.com');
        expect(events, [
          AuthChangeEvent.initialSession,
          AuthChangeEvent.userUpdated,
        ]);
      },
    );

    test(
      'does not store a session after a sign-out during the restore',
      () async {
        final storage = _GatedStorage();
        final signedIn = AuthClient(
          url: 'https://example.supabase.co',
          httpClient: MockSupabaseHttpClient(),
          asyncStorage: storage,
          persistSession: true,
        );
        await signInTestUser(signedIn);
        await signedIn.dispose();
        storage.gate = Completer<void>();
        final implicitClient = AuthClient(
          url: 'https://example.supabase.co',
          httpClient: MockSupabaseHttpClient()..stubUser(),
          asyncStorage: storage,
          persistSession: true,
          autoRefreshToken: false,
          flowType: AuthFlowType.implicit,
        );
        addTearDown(implicitClient.dispose);
        final events = <AuthChangeEvent>[];
        final subscription = implicitClient.onAuthStateChange.listen(
          (state) => events.add(state.event),
        );
        addTearDown(subscription.cancel);

        final response = implicitClient.getSessionFromUrl(_callbackUrl('3600'));
        await pumpEventQueue();
        final signedOut = implicitClient.signOut();
        storage.gate!.complete();
        await signedOut;
        await response;
        await pumpEventQueue();

        expect(implicitClient.currentSession, isNull);
        expect(events, [AuthChangeEvent.initialSession]);
      },
    );

    for (final (heldUserId, expected) in [
      (testUserId, AuthChangeEvent.userUpdated),
      ('another-user-id', AuthChangeEvent.signedIn),
      (null, AuthChangeEvent.signedIn),
    ]) {
      test('emits ${expected.name} for a PKCE email change code with a held '
          'session of ${heldUserId ?? 'no user'}', () async {
        final storage = TestAsyncStorage();
        final httpClient = MockSupabaseHttpClient()
          ..stubUser()
          ..stubSignIn();
        final requester = AuthClient(
          url: 'https://example.supabase.co/auth/v1',
          httpClient: httpClient,
          asyncStorage: storage,
          autoRefreshToken: false,
        );
        addTearDown(requester.dispose);
        await signInTestUser(requester);
        await requester.updateUser(UserAttributes(email: 'new@email.com'));
        final pkceClient = AuthClient(
          url: 'https://example.supabase.co/auth/v1',
          httpClient: httpClient,
          asyncStorage: storage,
          autoRefreshToken: false,
        );
        addTearDown(pkceClient.dispose);
        if (heldUserId != null) {
          await signInTestUser(pkceClient, userId: heldUserId);
        }
        final events = <AuthChangeEvent>[];
        final subscription = pkceClient.onAuthStateChange.listen(
          (state) => events.add(state.event),
        );
        addTearDown(subscription.cancel);

        final response = await pkceClient.exchangeCodeForSession('code');
        await pumpEventQueue();

        expect(response.redirectType, AuthRedirectType.emailChange);
        expect(pkceClient.currentUser?.id, testUserId);
        expect(events, [AuthChangeEvent.initialSession, expected]);
      });
    }

    group('with the pkce flow', () {
      late MockSupabaseHttpClient httpClient;
      late AuthClient pkceClient;

      setUp(() {
        httpClient = MockSupabaseHttpClient()..stubUser();
        pkceClient = AuthClient(
          url: 'https://example.supabase.co',
          httpClient: httpClient,
          asyncStorage: TestAsyncStorage(),
        );
        addTearDown(pkceClient.dispose);
      });

      for (final url in [
        _callbackUrl('3600'),
        _callbackUrl('3600', type: 'recovery'),
        Uri.parse(
          'myapp://login-callback?access_token=my_access_token'
          '&expires_in=3600&refresh_token=my_refresh_token&token_type=bearer',
        ),
      ]) {
        test('rejects the tokens of the implicit flow link $url', () async {
          final events = <AuthChangeEvent>[];
          final subscription = pkceClient.onAuthStateChange.listen(
            (state) => events.add(state.event),
            onError: (_) {},
          );
          addTearDown(subscription.cancel);

          await expectLater(
            pkceClient.getSessionFromUrl(url),
            throwsA(
              isA<AuthPKCEGrantCodeExchangeException>().having(
                (exception) => exception.message,
                'message',
                'The URL carries the tokens of an implicit flow, which a '
                    'client using the pkce flow does not accept.',
              ),
            ),
          );
          await pumpEventQueue();

          expect(httpClient.requests, isEmpty);
          expect(pkceClient.currentSession, isNull);
          expect(events, [AuthChangeEvent.initialSession]);
        });
      }
    });

    test('reports a PKCE password recovery like an implicit one', () async {
      final httpClient = MockSupabaseHttpClient()
        ..stub({}, path: '/recover')
        ..stubSignIn();
      final pkceClient = AuthClient(
        url: 'https://example.supabase.co/auth/v1',
        httpClient: httpClient,
        asyncStorage: TestAsyncStorage(),
        autoRefreshToken: false,
      );
      addTearDown(pkceClient.dispose);
      await pkceClient.resetPasswordForEmail('fake1@email.com');

      final pkce = await pkceClient.getSessionFromUrl(
        Uri.parse('http://localhost/callback?code=auth-code'),
      );
      final implicit = await client.getSessionFromUrl(
        _callbackUrl('3600', type: 'recovery'),
      );

      expect(pkce.redirectType, AuthRedirectType.passwordRecovery);
      expect(pkce.redirectType, implicit.redirectType);
    });

    for (final (redirectType, startFlow) in [
      (
        AuthRedirectType.signIn,
        (AuthClient auth) =>
            auth.getOAuthSignInUrl(provider: OAuthProvider.google),
      ),
      (
        AuthRedirectType.passwordRecovery,
        (AuthClient auth) => auth.resetPasswordForEmail('fake1@email.com'),
      ),
    ]) {
      test(
        'returns a PKCE ${redirectType.name} session without storing it',
        () async {
          final httpClient = MockSupabaseHttpClient()
            ..stub({}, path: '/recover')
            ..stubSignIn();
          final pkceClient = AuthClient(
            url: 'https://example.supabase.co/auth/v1',
            httpClient: httpClient,
            asyncStorage: TestAsyncStorage(),
            autoRefreshToken: false,
          );
          addTearDown(pkceClient.dispose);
          final events = <AuthChangeEvent>[];
          final subscription = pkceClient.onAuthStateChange.listen(
            (state) => events.add(state.event),
          );
          addTearDown(subscription.cancel);
          await startFlow(pkceClient);
          final url = Uri.parse('http://localhost/callback?code=auth-code');

          final response = await pkceClient.getSessionFromUrl(
            url,
            storeSession: false,
          );
          await pumpEventQueue();

          expect(response.redirectType, redirectType);
          expect(response.session.user.id, testUserJson()['id']);
          expect(pkceClient.currentSession, isNull);
          expect(events, [AuthChangeEvent.initialSession]);
          await expectLater(
            pkceClient.getSessionFromUrl(url),
            throwsA(
              isA<AuthException>().having(
                (e) => e.message,
                'message',
                'Code verifier could not be found in local storage.',
              ),
            ),
          );
        },
      );
    }

    for (final url in [
      'http://localhost/callback?code=%FF',
      'http://localhost/callback#access_token=my_access_token&state=%FF',
    ]) {
      test('throws an AuthException for $url', () async {
        await expectLater(
          client.getSessionFromUrl(Uri.parse(url)),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              'The callback URL contains a parameter that is not valid '
                  'percent-encoded UTF-8.',
            ),
          ),
        );
      });
    }
  });
}

class _GatedStorage extends MemoryAuthAsyncStorage {
  Completer<void>? gate;

  @override
  Future<String?> getItem(String key) async {
    await gate?.future;
    return super.getItem(key);
  }
}
