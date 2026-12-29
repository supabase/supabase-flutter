import 'dart:async';

import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import '../utils.dart';

Uri _callbackUrl(
  String expiresIn, {
  String? type,
  String accessToken = 'my_access_token',
}) => Uri.parse(
  'http://localhost/callback#access_token=$accessToken'
  '&expires_in=$expiresIn'
  '&refresh_token=my_refresh_token'
  '&token_type=bearer'
  '${type == null ? '' : '&type=$type'}',
);

extension on AuthClient {
  Future<AuthSessionUrlResponse> sessionFromUrl(
    Uri url, {
    bool storeSession = true,
  }) async =>
      await getSessionFromUrl(url, storeSession: storeSession)
          as AuthSessionUrlResponse;
}

void main() {
  late AuthClient client;

  setUp(() {
    client = AuthClient(
      url: 'https://example.supabase.co',
      httpClient: MockSupabaseHttpClient()..stubUser(),
      asyncStorage: TestAsyncStorage(),
      flowType: AuthFlowType.implicit,
      acceptImplicitTokens: true,
    );
  });

  group('getSessionFromUrl', () {
    test('reads the session when expires_in is a whole number', () async {
      final response = await client.sessionFromUrl(_callbackUrl('3600'));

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
        final response = await client.sessionFromUrl(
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
            acceptImplicitTokens: true,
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

          final response = await implicitClient.sessionFromUrl(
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

    group('while the session is restored', () {
      late _GatedStorage storage;
      late Completer<void> gate;
      late List<AuthChangeEvent> events;

      Future<AuthClient> restoringClient(
        MockSupabaseHttpClient httpClient, {
        AuthFlowType flowType = AuthFlowType.implicit,
        Future<void> Function(AuthClient)? beforeRestore,
      }) async {
        storage = _GatedStorage();
        final signedIn = AuthClient(
          url: 'https://example.supabase.co',
          httpClient: httpClient,
          asyncStorage: storage,
          persistSession: true,
          autoRefreshToken: false,
        );
        await signInTestUser(signedIn);
        await beforeRestore?.call(signedIn);
        await signedIn.dispose();
        gate = Completer<void>();
        storage.gate = gate;
        final restoring = AuthClient(
          url: 'https://example.supabase.co',
          httpClient: httpClient,
          asyncStorage: storage,
          persistSession: true,
          autoRefreshToken: false,
          flowType: flowType,
          acceptImplicitTokens: true,
        );
        addTearDown(restoring.dispose);
        events = [];
        final subscription = restoring.onAuthStateChange.listen(
          (state) => events.add(state.event),
          onError: (_) {},
        );
        addTearDown(subscription.cancel);
        return restoring;
      }

      test(
        'decides the email_change event against the restored session',
        () async {
          final restoring = await restoringClient(
            MockSupabaseHttpClient()
              ..stubUser(user: testUserJson(email: 'new@email.com')),
          );

          final response = restoring.getSessionFromUrl(
            _callbackUrl('3600', type: 'email_change'),
          );
          await pumpEventQueue();
          gate.complete();
          await response;
          await pumpEventQueue();

          expect(restoring.currentUser?.email, 'new@email.com');
          expect(events, [
            AuthChangeEvent.initialSession,
            AuthChangeEvent.userUpdated,
          ]);
        },
      );

      test('stores a sign-in link without waiting for the restore', () async {
        final restoring = await restoringClient(
          MockSupabaseHttpClient()..stubUser(),
        );

        final response = await restoring.sessionFromUrl(
          _callbackUrl('3600', accessToken: 'link_token'),
        );

        expect(gate.isCompleted, isFalse);
        expect(
          restoring.currentSession?.accessToken,
          response.session.accessToken,
        );
        gate.complete();
        await restoring.initialized;
        expect(restoring.currentSession?.accessToken, 'link_token');
      });

      test(
        'throws and does not store an email_change session after a sign-out '
        'during the restore',
        () async {
          final restoring = await restoringClient(
            MockSupabaseHttpClient()
              ..stubUser()
              ..stubSignOut(),
          );

          final response = restoring.getSessionFromUrl(
            _callbackUrl('3600', type: 'email_change'),
          );
          await pumpEventQueue();
          final rejected = expectLater(response, throwsA(isA<AuthException>()));
          final signedOut = restoring.signOut();
          gate.complete();
          await signedOut;

          await rejected;
          expect(restoring.currentSession, isNull);
          expect(events, isNot(contains(AuthChangeEvent.userUpdated)));
        },
      );

      test(
        'stores every email_change link handled during the restore',
        () async {
          final restoring = await restoringClient(
            MockSupabaseHttpClient()..stubUser(),
          );

          final first = restoring.getSessionFromUrl(
            _callbackUrl('3600', type: 'email_change', accessToken: 'a1'),
          );
          final second = restoring.getSessionFromUrl(
            _callbackUrl('3600', type: 'email_change', accessToken: 'a2'),
          );
          await pumpEventQueue();
          gate.complete();
          await first;
          await second;
          await pumpEventQueue();

          expect(restoring.currentSession?.accessToken, 'a2');
          expect(events, [
            AuthChangeEvent.initialSession,
            AuthChangeEvent.userUpdated,
            AuthChangeEvent.userUpdated,
          ]);
        },
      );

      test(
        'decides a PKCE email change event against the restored session',
        () async {
          final httpClient = MockSupabaseHttpClient()
            ..stubUser()
            ..stubSignIn();
          final restoring = await restoringClient(
            httpClient,
            flowType: AuthFlowType.pkce,
            beforeRestore: (signedIn) =>
                signedIn.updateUser(UserAttributes(email: 'new@email.com')),
          );

          final response = restoring.exchangeCodeForSession('code');
          await pumpEventQueue();
          gate.complete();

          expect((await response).redirectType, AuthRedirectType.emailChange);
          await pumpEventQueue();
          expect(events, [
            AuthChangeEvent.initialSession,
            AuthChangeEvent.userUpdated,
          ]);
        },
      );

      test(
        'decides a PKCE identity link event against the restored session',
        () async {
          final httpClient = MockSupabaseHttpClient()
            ..stub({
              'url': 'https://provider.example.com',
            }, path: '/user/identities/authorize')
            ..stubSignIn();
          late String? flowId;
          final restoring = await restoringClient(
            httpClient,
            flowType: AuthFlowType.pkce,
            beforeRestore: (signedIn) async {
              flowId = (await signedIn.getLinkIdentityUrl(
                OAuthProvider.github,
              )).flowId;
            },
          );

          final response = restoring.exchangeCodeForSession(
            'code',
            flowId: flowId,
          );
          await pumpEventQueue();
          gate.complete();

          expect((await response).redirectType, AuthRedirectType.linkIdentity);
          await pumpEventQueue();
          expect(events, [
            AuthChangeEvent.initialSession,
            AuthChangeEvent.userUpdated,
          ]);
        },
      );

      test(
        'throws when the restoring is disposed during the restore',
        () async {
          final restoring = await restoringClient(
            MockSupabaseHttpClient()..stubUser(),
          );

          final response = restoring.getSessionFromUrl(
            _callbackUrl('3600', type: 'email_change'),
          );
          await pumpEventQueue();
          await restoring.dispose();
          gate.complete();

          await expectLater(response, throwsA(isA<AuthException>()));
          expect(restoring.currentSession, isNull);
        },
      );
    });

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

    for (final (heldUserId, expected) in [
      (testUserId, AuthChangeEvent.userUpdated),
      ('another-user-id', AuthChangeEvent.signedIn),
      (null, AuthChangeEvent.signedIn),
    ]) {
      test('emits ${expected.name} for a PKCE identity link code with a held '
          'session of ${heldUserId ?? 'no user'}', () async {
        final storage = TestAsyncStorage();
        final httpClient = MockSupabaseHttpClient()
          ..stub({
            'url': 'https://provider.example.com',
          }, path: '/user/identities/authorize')
          ..stubSignIn();
        final requester = AuthClient(
          url: 'https://example.supabase.co/auth/v1',
          httpClient: httpClient,
          asyncStorage: storage,
          autoRefreshToken: false,
        );
        addTearDown(requester.dispose);
        await signInTestUser(requester);
        final link = await requester.getLinkIdentityUrl(OAuthProvider.github);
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

        final response = await pkceClient.sessionFromUrl(
          Uri.parse(
            'http://localhost/callback?code=c&sb_flow_id=${link.flowId}',
          ),
        );
        await pumpEventQueue();

        expect(response.redirectType, AuthRedirectType.linkIdentity);
        expect(events, [AuthChangeEvent.initialSession, expected]);
      });
    }

    test('reads the event name an earlier version stored with a verifier, '
        'as the purpose of the flow', () async {
      final storage = TestAsyncStorage();
      final pkceClient = AuthClient(
        url: 'https://example.supabase.co/auth/v1',
        httpClient: MockSupabaseHttpClient()..stubSignIn(),
        asyncStorage: storage,
        autoRefreshToken: false,
      );
      addTearDown(pkceClient.dispose);
      await storage.setItem(
        '${pkceClient.storageKey}-code-verifier',
        'raw-code-verifier/userUpdated',
      );

      final response = await pkceClient.exchangeCodeForSession('code');

      expect(response.redirectType, AuthRedirectType.emailChange);
    });

    group('without acceptImplicitTokens', () {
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
              isA<AuthException>().having(
                (exception) => exception.message,
                'message',
                'The URL carries the tokens of an implicit flow, which a '
                    'client without acceptImplicitTokens does not accept.',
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

    for (final flowType in AuthFlowType.values) {
      test('rejects implicit tokens with the ${flowType.name} flow when '
          'acceptImplicitTokens is off', () async {
        final httpClient = MockSupabaseHttpClient()..stubUser();
        final strictClient = AuthClient(
          url: 'https://example.supabase.co',
          httpClient: httpClient,
          asyncStorage: TestAsyncStorage(),
          flowType: flowType,
        );
        addTearDown(strictClient.dispose);

        await expectLater(
          strictClient.getSessionFromUrl(_callbackUrl('3600')),
          throwsA(isA<AuthException>()),
        );
        expect(httpClient.requests, isEmpty);
      });
    }

    test('stores implicit tokens with the pkce flow when acceptImplicitTokens '
        'is on', () async {
      final pkceClient = AuthClient(
        url: 'https://example.supabase.co',
        httpClient: MockSupabaseHttpClient()..stubUser(),
        asyncStorage: TestAsyncStorage(),
        acceptImplicitTokens: true,
      );
      addTearDown(pkceClient.dispose);

      final response = await pkceClient.sessionFromUrl(
        _callbackUrl('3600', type: 'invite'),
      );

      expect(response.redirectType, AuthRedirectType.signIn);
      expect(pkceClient.currentSession?.accessToken, 'my_access_token');
    });

    test('rejects incomplete implicit tokens without a request', () async {
      final httpClient = MockSupabaseHttpClient()..stubUser();
      final implicitClient = AuthClient(
        url: 'https://example.supabase.co',
        httpClient: httpClient,
        asyncStorage: TestAsyncStorage(),
        acceptImplicitTokens: true,
      );
      addTearDown(implicitClient.dispose);

      await expectLater(
        implicitClient.getSessionFromUrl(
          Uri.parse('http://localhost/callback#access_token=a&expires_in=3600'),
        ),
        throwsA(isA<AuthException>()),
      );
      expect(httpClient.requests, isEmpty);
    });

    group('without a session in the URL', () {
      late MockSupabaseHttpClient httpClient;
      late AuthClient pkceClient;
      late List<AuthChangeEvent> events;

      setUp(() async {
        httpClient = MockSupabaseHttpClient();
        pkceClient = AuthClient(
          url: 'https://example.supabase.co',
          httpClient: httpClient,
          asyncStorage: TestAsyncStorage(),
        );
        addTearDown(pkceClient.dispose);
        events = [];
        final subscription = pkceClient.onAuthStateChange.listen(
          (state) => events.add(state.event),
          onError: (_) {},
        );
        addTearDown(subscription.cancel);
        await pkceClient.initialized;
      });

      test('returns the message of a pending email change', () async {
        const message =
            'Confirmation link accepted. Please proceed to confirm link sent '
            'to the other email';

        final result = await pkceClient.getSessionFromUrl(
          Uri.parse(
            'http://localhost/callback?code=ignored'
            '#message=${Uri.encodeQueryComponent(message)}&sb',
          ),
        );
        await pumpEventQueue();

        expect(
          result,
          isA<AuthSessionUrlEmailChangePending>().having(
            (pending) => pending.message,
            'message',
            message,
          ),
        );
        expect(httpClient.requests, isEmpty);
        expect(events, [AuthChangeEvent.initialSession]);
      });

      test('exchanges a code next to a message in the query', () async {
        httpClient.stubSignIn();
        await pkceClient.getOAuthSignInUrl(provider: OAuthProvider.google);

        final result = await pkceClient.getSessionFromUrl(
          Uri.parse('myapp://callback?message=welcome&code=c'),
        );

        expect(result, isA<AuthSessionUrlResponse>());
        expect(httpClient.requestsTo('/token'), hasLength(1));
      });

      test(
        'returns no auth redirect for a message only in the query',
        () async {
          final result = await pkceClient.getSessionFromUrl(
            Uri.parse('myapp://callback?message=welcome'),
          );

          expect(result, isA<AuthSessionUrlNotAuthRedirect>());
        },
      );

      test('reports an error before a message or a code', () async {
        await expectLater(
          pkceClient.getSessionFromUrl(
            Uri.parse(
              'http://localhost/callback?code=c&message=m'
              '#error_code=otp_expired&error_description=Link+expired',
            ),
          ),
          throwsA(
            isA<AuthException>()
                .having((e) => e.errorCode, 'errorCode', 'otp_expired')
                .having((e) => e.message, 'message', 'Link expired'),
          ),
        );
        expect(httpClient.requests, isEmpty);
      });

      test('throws for the sb marker without a result', () async {
        await expectLater(
          pkceClient.getSessionFromUrl(Uri.parse('http://localhost/cb#sb')),
          throwsA(isA<AuthException>()),
        );
      });

      for (final url in [
        'http://localhost/callback',
        'myapp://invite?token=abc#section',
        'http://localhost/callback?expires_in=3600&refresh_token=r',
      ]) {
        test('reports $url as no auth redirect', () async {
          expect(
            await pkceClient.getSessionFromUrl(Uri.parse(url)),
            isA<AuthSessionUrlNotAuthRedirect>(),
          );
          expect(httpClient.requests, isEmpty);
          expect(events, [AuthChangeEvent.initialSession]);
        });
      }
    });

    test('takes a parameter from the fragment over the query', () async {
      final response = await client.sessionFromUrl(
        Uri.parse(
          'http://localhost/callback?access_token=stale&expires_in=1'
          '#access_token=my_access_token&expires_in=3600'
          '&refresh_token=my_refresh_token&token_type=bearer',
        ),
      );

      expect(response.session.accessToken, 'my_access_token');
      expect(response.session.expiresIn, 3600);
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

      final pkce = await pkceClient.sessionFromUrl(
        Uri.parse('http://localhost/callback?code=auth-code'),
      );
      final implicit = await client.sessionFromUrl(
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

          final response = await pkceClient.sessionFromUrl(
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

/// Holds back the next read until [gate] completes.
class _GatedStorage extends MemoryAuthAsyncStorage {
  Completer<void>? gate;

  @override
  Future<String?> getItem(String key) async {
    final pending = gate;
    gate = null;
    await pending?.future;
    return super.getItem(key);
  }
}
