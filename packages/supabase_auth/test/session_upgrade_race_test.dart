import 'dart:async';

import 'package:http/http.dart' show Response;
import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'utils.dart';

void main() {
  const otherUserId = 'a1b2c3d4-e5f6-4a7b-8c9d-0e1f2a3b4c5d';
  const upgradedRefreshToken = 'upgraded-refresh-token';
  const rotatedRefreshToken = 'rotated-refresh-token';

  late MockSupabaseHttpClient httpClient;
  late AuthClient client;
  late Completer<void> releaseResponse;
  late List<AuthChangeEvent> events;
  late Map<String, dynamic> sessionClaims;

  String accessToken(Map<String, dynamic> claims) => unsignedTestJwt({
    'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600,
    'sub': testUserId,
    'role': 'authenticated',
    ...sessionClaims,
    ...claims,
  });

  Future<Response> upgradedSession(Object _) async {
    await releaseResponse.future;
    return jsonResponse(
      testSessionResponseJson(
        accessToken: accessToken({'aal': 'aal2'}),
        refreshToken: upgradedRefreshToken,
        user: testUserJson(),
      ),
    );
  }

  setUp(() {
    releaseResponse = Completer<void>();
    sessionClaims = {'session_id': 'session-1'};
    httpClient = MockSupabaseHttpClient()
      ..stub(null, method: HttpMethod.post, path: '/logout', statusCode: 204)
      ..stubHandler(
        (_) => jsonResponse(
          testSessionResponseJson(
            accessToken: accessToken({'aal': 'aal1'}),
            refreshToken: rotatedRefreshToken,
            user: testUserJson(),
          ),
        ),
        method: HttpMethod.post,
        path: '/token',
        query: {'grant_type': 'refresh_token'},
      )
      ..stubHandler(
        upgradedSession,
        method: HttpMethod.post,
        path: '/factors/factor-id/verify',
      )
      ..stubHandler(
        upgradedSession,
        method: HttpMethod.post,
        path: '/factors/recovery-codes/verify',
      )
      ..stubHandler(
        upgradedSession,
        method: HttpMethod.post,
        path: '/token',
        query: {'grant_type': 'id_token'},
      );
    client = AuthClient(
      url: 'http://localhost:9999',
      httpClient: httpClient,
      autoRefreshToken: false,
      asyncStorage: TestAsyncStorage(),
    );
    events = [];
    client.onAuthStateChange.listen(
      (state) => events.add(state.event),
      onError: (_) {},
    );
  });

  tearDown(() => client.dispose());

  final calls = {
    'mfa.verify': (
      () => client.mfa.verify(
        factorId: 'factor-id',
        challengeId: 'challenge-id',
        code: '123456',
      ),
      AuthChangeEvent.mfaChallengeVerified,
    ),
    'mfa.recoveryCodes.verify': (
      () => client.mfa.recoveryCodes.verify('code'),
      AuthChangeEvent.mfaChallengeVerified,
    ),
    'linkIdentityWithIdToken': (
      () => client.linkIdentityWithIdToken(
        provider: OAuthProvider.google,
        idToken: 'id-token',
      ),
      AuthChangeEvent.userUpdated,
    ),
  };

  for (final MapEntry(key: name, value: (call, event)) in calls.entries) {
    group(name, () {
      test('does not sign the user back in after a sign-out', () async {
        await signInTestUser(client, claims: {'session_id': 'session-1'});
        final pending = expectLater(
          call(),
          throwsA(isA<AuthSessionMissingException>()),
        );
        await pumpEventQueue();

        await client.signOut(scope: SignOutScope.local);
        events.clear();
        releaseResponse.complete();
        await pending;
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(events, isEmpty);
      });

      test('leaves the session of a user who signed in meanwhile', () async {
        await signInTestUser(client, claims: {'session_id': 'session-1'});
        final pending = expectLater(
          call(),
          throwsA(isA<AuthSessionMissingException>()),
        );
        await pumpEventQueue();

        final otherSession = await signInTestUser(
          client,
          userId: otherUserId,
          email: 'other@email.com',
          claims: {'session_id': 'session-2'},
        );
        events.clear();
        releaseResponse.complete();
        await pending;
        await pumpEventQueue();

        expect(client.currentSession?.accessToken, otherSession.accessToken);
        expect(client.currentUser?.id, otherUserId);
        expect(events, isEmpty);
      });

      test('stores the session over a refresh of the same session', () async {
        await signInTestUser(client, claims: {'session_id': 'session-1'});
        final pending = call();
        await pumpEventQueue();

        await client.refreshSession();
        expect(client.currentSession?.refreshToken, rotatedRefreshToken);
        events.clear();
        releaseResponse.complete();
        final session = await pending;
        await pumpEventQueue();

        expect(session.refreshToken, upgradedRefreshToken);
        expect(client.currentSession?.refreshToken, upgradedRefreshToken);
        expect(events, [event]);
      });

      test('stores the session over a refresh when no token has a '
          'session_id', () async {
        sessionClaims = {};
        await signInTestUser(client);
        final pending = call();
        await pumpEventQueue();

        await client.refreshSession();
        expect(client.currentSession?.refreshToken, rotatedRefreshToken);
        events.clear();
        releaseResponse.complete();
        final session = await pending;
        await pumpEventQueue();

        expect(session.refreshToken, upgradedRefreshToken);
        expect(client.currentSession?.refreshToken, upgradedRefreshToken);
        expect(events, [event]);
      });
    });
  }
}
