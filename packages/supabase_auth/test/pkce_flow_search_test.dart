import 'package:http/http.dart';
import 'package:supabase_auth/src/pkce_verifier_store.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'utils.dart';

void main() {
  const badCodeVerifier = {
    'code': 'bad_code_verifier',
    'message': 'code challenge does not match previously saved code verifier',
  };
  const flowStateExpired = {
    'code': 'flow_state_expired',
    'message': 'invalid flow state, flow state has expired',
  };

  late MockSupabaseHttpClient httpClient;
  late TestAsyncStorage storage;
  late AuthClient client;
  late PKCEVerifierStore store;

  setUp(() {
    httpClient = MockSupabaseHttpClient();
    storage = TestAsyncStorage();
    client = AuthClient(
      url: 'http://localhost:9999/auth/v1',
      httpClient: httpClient,
      autoRefreshToken: false,
      asyncStorage: storage,
    );
    store = PKCEVerifierStore(storage, storageKey: client.storageKey);
  });

  tearDown(() => client.dispose());

  List<String> submittedVerifiers() => [
    for (final request in httpClient.requestsTo(
      '/auth/v1/token',
      method: HttpMethod.post,
    ))
      request.jsonBody['code_verifier'] as String,
  ];

  /// Answers the code exchange with a session only for [verifier], and with
  /// `bad_code_verifier` for any other.
  void acceptOnly(String verifier) {
    httpClient.stubHandler((request) {
      if (request.jsonBody['code_verifier'] == verifier) {
        return jsonResponse(
          testSessionResponseJson(
            accessToken: unsignedTestJwt({'sub': testUserId}),
          ),
        );
      }
      return jsonResponse(badCodeVerifier, statusCode: 400);
    }, path: '/auth/v1/token');
  }

  group('exchanging a code without a flow id', () {
    test('completes an older flow the newer ones do not match', () async {
      httpClient.stub({}, path: '/auth/v1/recover');
      await client.resetPasswordForEmail('fake1@email.com');
      final recovery = (await store.pending()).single;
      final oauth = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      final oauthVerifier = await store.verifierOf(oauth.flowId);
      acceptOnly(recovery.verifier);

      final events = <AuthChangeEvent>[];
      final subscription = client.onAuthStateChange.listen(
        (state) => events.add(state.event),
      );
      final response = await client.exchangeCodeForSession('auth-code');
      await pumpEventQueue();
      await subscription.cancel();

      expect(submittedVerifiers(), [oauthVerifier, recovery.verifier]);
      expect(response.redirectType, AuthRedirectType.passwordRecovery);
      expect(events, contains(AuthChangeEvent.passwordRecovery));
      expect((await store.pending()).map((flow) => flow.verifier), [
        oauthVerifier,
      ]);
    });

    test('fails with the last rejection and keeps every flow', () async {
      await client.getOAuthSignInUrl(provider: OAuthProvider.google);
      await client.getOAuthSignInUrl(provider: OAuthProvider.github);
      acceptOnly('no-pending-verifier');

      await expectLater(
        client.exchangeCodeForSession('auth-code'),
        throwsA(
          isA<AuthApiException>().having(
            (error) => error.errorCode,
            'errorCode',
            ErrorCode.badCodeVerifier.code,
          ),
        ),
      );

      expect(submittedVerifiers(), hasLength(2));
      expect(await store.pending(), hasLength(2));
    });

    test('stops at an error other than a verifier mismatch', () async {
      await client.getOAuthSignInUrl(provider: OAuthProvider.google);
      await client.getOAuthSignInUrl(provider: OAuthProvider.github);
      httpClient.stub(
        flowStateExpired,
        path: '/auth/v1/token',
        statusCode: 400,
      );

      await expectLater(
        client.exchangeCodeForSession('auth-code'),
        throwsA(isA<AuthApiException>()),
      );

      expect(submittedVerifiers(), hasLength(1));
      expect(await store.pending(), hasLength(2));
    });

    test('stops when a sign out removes the pending flows', () async {
      await client.getOAuthSignInUrl(provider: OAuthProvider.google);
      await client.getOAuthSignInUrl(provider: OAuthProvider.github);
      httpClient.stubHandler((request) async {
        await client.signOut();
        return jsonResponse(badCodeVerifier, statusCode: 400);
      }, path: '/auth/v1/token');

      await expectLater(
        client.exchangeCodeForSession('auth-code'),
        throwsA(isA<AuthApiException>()),
      );

      expect(submittedVerifiers(), hasLength(1));
      expect(client.currentSession, isNull);
    });

    test('stores no session and revokes it when a sign out ends the '
        'search', () async {
      final older = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      await client.getOAuthSignInUrl(provider: OAuthProvider.github);
      final olderVerifier = await store.verifierOf(older.flowId);
      httpClient.stubHandler((request) async {
        if (request.jsonBody['code_verifier'] != olderVerifier) {
          return jsonResponse(badCodeVerifier, statusCode: 400);
        }
        await client.signOut();
        return jsonResponse(
          testSessionResponseJson(
            accessToken: unsignedTestJwt({'sub': testUserId}),
          ),
        );
      }, path: '/auth/v1/token');
      httpClient.stubSignOut();

      await expectLater(
        client.exchangeCodeForSession('auth-code'),
        throwsA(
          isA<AuthException>().having(
            (exception) => exception.message,
            'message',
            startsWith('The user signed out after the link was opened'),
          ),
        ),
      );
      await pumpEventQueue();

      expect(submittedVerifiers(), hasLength(2));
      expect(client.currentSession, isNull);
      expect(httpClient.requestsTo('/auth/v1/logout'), hasLength(1));
    });

    test('fails before any request when no flow is pending', () async {
      await expectLater(
        client.exchangeCodeForSession('auth-code'),
        throwsA(isA<AuthException>()),
      );

      expect(submittedVerifiers(), isEmpty);
    });
  });

  group('exchanging a code with a flow id', () {
    test('removes the flow when the server rejects the exchange', () async {
      final oauth = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      httpClient.stub(
        flowStateExpired,
        path: '/auth/v1/token',
        statusCode: 400,
      );

      await expectLater(
        client.exchangeCodeForSession('auth-code', flowId: oauth.flowId),
        throwsA(isA<AuthApiException>()),
      );

      expect(await store.retrieve(oauth.flowId!), isNull);
    });

    test('keeps the flow when no response arrived', () async {
      final oauth = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      httpClient.stubError(ClientException('Offline'), path: '/auth/v1/token');

      await expectLater(
        client.exchangeCodeForSession('auth-code', flowId: oauth.flowId),
        throwsA(isA<AuthRetryableFetchException>()),
      );

      expect(await store.retrieve(oauth.flowId!), isNotNull);
    });

    test('does not try another flow', () async {
      final older = await client.getOAuthSignInUrl(
        provider: OAuthProvider.google,
      );
      final newer = await client.getOAuthSignInUrl(
        provider: OAuthProvider.github,
      );
      acceptOnly((await store.verifierOf(older.flowId))!);

      await expectLater(
        client.exchangeCodeForSession('auth-code', flowId: newer.flowId),
        throwsA(isA<AuthApiException>()),
      );

      expect(submittedVerifiers(), hasLength(1));
      expect(await store.retrieve(older.flowId!), isNotNull);
    });
  });

  test('an identity link reports a user update', () async {
    await signInTestUser(client);
    httpClient
      ..stub({
        'url': 'https://accounts.google.com/o/oauth2/auth',
      }, path: '/auth/v1/user/identities/authorize')
      ..stubSignIn();
    await client.getLinkIdentityUrl(OAuthProvider.google);

    final events = <AuthChangeEvent>[];
    final subscription = client.onAuthStateChange.listen(
      (state) => events.add(state.event),
    );
    final response = await client.exchangeCodeForSession('auth-code');
    await pumpEventQueue();
    await subscription.cancel();

    expect(response.redirectType, AuthRedirectType.linkIdentity);
    expect(events.last, AuthChangeEvent.userUpdated);
  });
}
