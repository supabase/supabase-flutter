import 'dart:async';

import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import '../utils.dart';

final _codeUrl = Uri.parse('http://localhost/callback?code=auth-code');

final _tokenUrl = Uri.parse(
  'http://localhost/callback#access_token=my_access_token&expires_in=3600'
  '&refresh_token=my_refresh_token&token_type=bearer',
);

void main() {
  late MockSupabaseHttpClient httpClient;
  late AuthClient client;
  late List<AuthChangeEvent> events;

  setUp(() async {
    httpClient = MockSupabaseHttpClient();
    client = AuthClient(
      url: 'https://example.supabase.co/auth/v1',
      httpClient: httpClient,
      asyncStorage: TestAsyncStorage(),
      autoRefreshToken: false,
      acceptImplicitTokens: true,
    );
    addTearDown(client.dispose);
    events = [];
    final subscription = client.onAuthStateChange.listen(
      (state) => events.add(state.event),
      onError: (_) {},
    );
    addTearDown(subscription.cancel);
    await client.initialized;
  });

  Future<void> startOAuthFlow() =>
      client.getOAuthSignInUrl(provider: OAuthProvider.google);

  group('a URL delivered twice', () {
    test('while the first delivery is in flight is exchanged once', () async {
      httpClient.stubSignIn();
      await startOAuthFlow();

      final first = client.getSessionFromUrl(_codeUrl);
      final second = client.getSessionFromUrl(_codeUrl);
      final results = await Future.wait([first, second]);
      await pumpEventQueue();

      expect(results.first, same(results.last));
      expect(httpClient.requestsTo('/token'), hasLength(1));
      expect(events, [
        AuthChangeEvent.initialSession,
        AuthChangeEvent.signedIn,
      ]);
    });

    test('after the first delivery returns its result again', () async {
      httpClient.stubUser();

      final first = await client.getSessionFromUrl(_tokenUrl);
      final second = await client.getSessionFromUrl(_tokenUrl);
      await pumpEventQueue();

      expect(second, same(first));
      expect(httpClient.requestsTo('/user'), hasLength(1));
      expect(events, [
        AuthChangeEvent.initialSession,
        AuthChangeEvent.signedIn,
      ]);
    });

    test('after a failure throws the same error again', () async {
      final first = client.getSessionFromUrl(_codeUrl);
      final error = await first.then<Object?>(
        (_) => null,
        onError: (Object failure) => failure,
      );

      await expectLater(
        client.getSessionFromUrl(_codeUrl),
        throwsA(same(error)),
      );
      expect(error, isA<AuthException>());
    });

    test('after a sign-out is handled again', () async {
      httpClient
        ..stubUser()
        ..stubSignOut();
      await client.getSessionFromUrl(_tokenUrl);
      await client.signOut();

      await client.getSessionFromUrl(_tokenUrl);

      expect(httpClient.requestsTo('/user'), hasLength(2));
      expect(client.currentSession?.accessToken, 'my_access_token');
    });

    test('keeps the outcomes of the 8 latest URLs', () async {
      httpClient.stubUser();
      Uri tokenUrl(int index) => _tokenUrl.replace(
        fragment: _tokenUrl.fragment.replaceFirst(
          'my_access_token',
          'token_$index',
        ),
      );

      for (var index = 0; index < 9; index++) {
        await client.getSessionFromUrl(tokenUrl(index));
      }
      await client.getSessionFromUrl(tokenUrl(1));
      expect(httpClient.requestsTo('/user'), hasLength(9));

      await client.getSessionFromUrl(tokenUrl(0));
      expect(httpClient.requestsTo('/user'), hasLength(10));
    });
  });

  group('a sign-out while a URL is in flight', () {
    late Completer<void> release;

    setUp(() {
      release = Completer<void>();
      httpClient
        ..stubHandler((_) async {
          await release.future;
          return jsonResponse(
            testSessionResponseJson(
              accessToken: unsignedTestJwt({'sub': testUserId}),
            ),
          );
        }, path: '/token')
        ..stubSignOut();
    });

    test('keeps the session of the URL from being stored and revokes '
        'it', () async {
      await startOAuthFlow();
      final result = client.getSessionFromUrl(_codeUrl);
      final rejected = expectLater(
        result,
        throwsA(
          isA<AuthException>().having(
            (exception) => exception.message,
            'message',
            'The user signed out after the link was opened, so the session '
                'of the link was not stored.',
          ),
        ),
      );
      await pumpEventQueue();

      await client.signOut();
      release.complete();
      await rejected;
      await pumpEventQueue();

      expect(client.currentSession, isNull);
      expect(events, [
        AuthChangeEvent.initialSession,
        AuthChangeEvent.signedOut,
      ]);
      expect(httpClient.requestsTo('/logout'), hasLength(1));
    });

    test('keeps the session a later delivery of the URL stored', () async {
      final releaseUser = Completer<void>();
      httpClient
        ..stubUser()
        ..stubHandler(
          (_) async {
            await releaseUser.future;
            return jsonResponse(testUserJson());
          },
          path: '/user',
          times: 1,
        );
      final first = client.getSessionFromUrl(_tokenUrl);
      final rejected = expectLater(first, throwsA(isA<AuthException>()));
      await pumpEventQueue();

      await client.signOut();
      await client.getSessionFromUrl(_tokenUrl);
      releaseUser.complete();
      await rejected;
      await pumpEventQueue();

      expect(client.currentSession?.accessToken, 'my_access_token');
      expect(httpClient.requestsTo('/logout'), isEmpty);
    });

    test('with the others scope and an expired session keeps the session of '
        'the URL from being stored', () async {
      final releaseUser = Completer<void>();
      httpClient.stubHandler(
        (_) async {
          await releaseUser.future;
          return jsonResponse(testUserJson());
        },
        path: '/user',
        times: 1,
      );
      final expiry = DateTime.now().subtract(const Duration(hours: 1));
      client.signInWithSession(
        Session.fromJson(
          testSessionResponseJson(
            accessToken: unsignedTestJwt({
              'sub': testUserId,
              'exp': expiry.millisecondsSinceEpoch ~/ 1000,
            }),
          )..remove('refresh_token'),
        ),
      );
      final result = client.getSessionFromUrl(_tokenUrl);
      final rejected = expectLater(
        result,
        throwsA(
          isA<AuthException>().having(
            (exception) => exception.message,
            'message',
            startsWith('The user signed out after the link was opened'),
          ),
        ),
      );
      await pumpEventQueue();

      await expectLater(
        client.signOut(scope: SignOutScope.others),
        throwsA(isA<AuthSessionsNotRevokedException>()),
      );
      releaseUser.complete();
      await rejected;

      expect(client.currentSession, isNull);
    });

    test('with the others scope stores the session of the URL', () async {
      await signInTestUser(client);
      await startOAuthFlow();
      final result = client.getSessionFromUrl(_codeUrl);
      await pumpEventQueue();

      await client.signOut(scope: SignOutScope.others);
      release.complete();

      expect(await result, isA<AuthSessionUrlResponse>());
      expect(events.last, AuthChangeEvent.signedIn);
    });
  });
}
