import 'dart:async';
import 'dart:convert';

import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'utils.dart';

void main() {
  const authUrl = 'http://localhost:9999';
  const initialRefreshToken = 'tDoDnvj5MKLuZOQ65KyVfQ';
  final storageKey = defaultPersistSessionKey(authUrl);

  late _FailingStorage storage;
  late MockSupabaseHttpClient httpA;
  late MockSupabaseHttpClient httpB;
  late AuthClient a;
  late AuthClient b;
  late List<AuthChangeEvent> events;

  AuthClient createClient(MockSupabaseHttpClient httpClient) {
    final client = AuthClient(
      url: authUrl,
      httpClient: httpClient,
      asyncStorage: storage,
      persistSession: true,
      autoRefreshToken: false,
    );
    addTearDown(client.dispose);
    return client;
  }

  Map<String, dynamic> sessionJson(
    String refreshToken, {
    Duration lifetime = const Duration(hours: 1),
    String userId = testUserId,
    String? sessionId,
  }) {
    final expiresAt = DateTime.now().add(lifetime);
    return testSessionResponseJson(
      accessToken: unsignedTestJwt({
        'exp': expiresAt.millisecondsSinceEpoch ~/ 1000,
        'sub': userId,
        'session_id': ?sessionId,
      }),
      refreshToken: refreshToken,
      user: testUserJson(id: userId),
      expiresIn: lifetime.inSeconds,
    );
  }

  Future<void> rotateOnA(List<String> tokens) async {
    for (final token in tokens) {
      httpA.stub(
        sessionJson(token),
        method: HttpMethod.post,
        path: '/token',
        times: 1,
      );
      await a.refreshSession();
    }
    await pumpEventQueue();
  }

  List<String> sentRefreshTokens() => [
    for (final request in httpB.requestsTo('/token', method: HttpMethod.post))
      request.jsonBody['refresh_token'] as String,
  ];

  String sentRefreshToken() => sentRefreshTokens().single;

  setUp(() async {
    storage = _FailingStorage();
    httpA = MockSupabaseHttpClient();
    httpB = MockSupabaseHttpClient();
    a = createClient(httpA);
    await a.initialized;
    await signInTestUser(
      a,
      expiresAt: DateTime.now().add(const Duration(seconds: 20)),
    );
    await pumpEventQueue();

    b = createClient(httpB);
    await b.initialized;
    events = [];
    b.onAuthStateChange.listen(
      (state) => events.add(state.event),
      onError: (Object _) {},
    );
    await pumpEventQueue();
    events.clear();
  });

  test('refreshes with the token another client persisted', () async {
    await rotateOnA(['r1', 'r2']);
    httpB.stub(sessionJson('r3'), method: HttpMethod.post, path: '/token');

    final session = await b.getSession();
    await pumpEventQueue();

    expect(sentRefreshToken(), 'r2');
    expect(session?.refreshToken, 'r3');
    expect(b.currentSession?.refreshToken, 'r3');
    expect(events, [AuthChangeEvent.tokenRefreshed]);
    expect(await storage.getItem(storageKey), contains('"refresh_token":"r3"'));
  });

  test('a forced refresh sends the persisted token too', () async {
    await rotateOnA(['r1', 'r2']);
    httpB.stub(sessionJson('r3'), method: HttpMethod.post, path: '/token');

    await b.refreshSession();

    expect(sentRefreshToken(), 'r2');
  });

  test('concurrent refreshes share one request', () async {
    await rotateOnA(['r1', 'r2']);
    final response = Completer<void>();
    httpB.stubHandler(
      (_) async {
        await response.future;
        return jsonResponse(sessionJson('r3'));
      },
      method: HttpMethod.post,
      path: '/token',
    );

    final first = b.getSession();
    await pumpEventQueue();
    final second = b.refreshSession();
    response.complete();
    final sessions = await Future.wait([first, second]);

    expect(sentRefreshToken(), 'r2');
    expect(sessions.map((session) => session?.refreshToken), ['r3', 'r3']);
  });

  test('signs out when both tokens are rejected', () async {
    await rotateOnA(['r1', 'r2']);
    httpB.stub(
      {'code': 'refresh_token_not_found', 'message': 'Invalid Refresh Token'},
      statusCode: 400,
      method: HttpMethod.post,
      path: '/token',
    );

    await expectLater(b.refreshSession(), throwsA(isA<AuthApiException>()));
    await pumpEventQueue();

    expect(sentRefreshTokens(), ['r2', initialRefreshToken]);
    expect(b.currentSession, isNull);
    expect(events, [AuthChangeEvent.signedOut]);
  });

  test(
    'falls back to its own token when the persisted one is rejected',
    () async {
      await rotateOnA(['r1', 'r2']);
      httpB
        ..stub(sessionJson('r3'), method: HttpMethod.post, path: '/token')
        ..stub(
          {
            'code': 'refresh_token_not_found',
            'message': 'Invalid Refresh Token',
          },
          statusCode: 400,
          method: HttpMethod.post,
          path: '/token',
          times: 1,
        );

      final session = await b.refreshSession();
      await pumpEventQueue();

      expect(sentRefreshTokens(), ['r2', initialRefreshToken]);
      expect(session.refreshToken, 'r3');
      expect(events, [AuthChangeEvent.tokenRefreshed]);
    },
  );

  test('does not retry after a transient failure', () async {
    await rotateOnA(['r1', 'r2']);
    httpB.stub(
      {'code': 'unexpected_failure', 'message': 'Unexpected failure'},
      statusCode: 400,
      method: HttpMethod.post,
      path: '/token',
    );

    await expectLater(b.refreshSession(), throwsA(isA<AuthException>()));

    expect(sentRefreshTokens(), ['r2']);
    expect(b.currentSession?.refreshToken, initialRefreshToken);
  });

  test('uses the persisted token of the same server session', () async {
    await signInTestUser(b, claims: {'session_id': 's1'});
    await storage.setItem(
      storageKey,
      jsonEncode(sessionJson('same', sessionId: 's1')),
    );
    httpB.stub(sessionJson('r1'), method: HttpMethod.post, path: '/token');

    await b.refreshSession();

    expect(sentRefreshToken(), 'same');
  });

  test('keeps its own token for another session of the same user', () async {
    await signInTestUser(b, claims: {'session_id': 's1'});
    await storage.setItem(
      storageKey,
      jsonEncode(sessionJson('other', sessionId: 's2')),
    );
    httpB.stub(sessionJson('r1'), method: HttpMethod.post, path: '/token');

    await b.refreshSession();

    expect(sentRefreshToken(), initialRefreshToken);
  });

  test('keeps its own token when the storage does not answer', () async {
    await rotateOnA(['r1', 'r2']);
    storage.readGate = Completer<void>();
    httpB.stub(sessionJson('r3'), method: HttpMethod.post, path: '/token');

    await b.getSession();

    expect(sentRefreshToken(), initialRefreshToken);
  });

  test('keeps its own token when disposed during the read', () async {
    await rotateOnA(['r1', 'r2']);
    final readGate = storage.readGate = Completer<void>();
    httpB.stub(sessionJson('r3'), method: HttpMethod.post, path: '/token');

    final refresh = b.refreshSession();
    await pumpEventQueue();
    b.dispose();
    readGate.complete();
    await expectLater(refresh, throwsA(isA<AuthException>()));
    await pumpEventQueue();

    expect(sentRefreshToken(), initialRefreshToken);
  });

  test('uses a persisted session that expires at the same time', () async {
    final current = b.currentSession!;
    await storage.setItem(
      storageKey,
      jsonEncode(
        testSessionResponseJson(
          accessToken: current.accessToken,
          refreshToken: 'same-expiry',
        ),
      ),
    );
    httpB.stub(sessionJson('r1'), method: HttpMethod.post, path: '/token');

    await b.getSession();

    expect(sentRefreshToken(), 'same-expiry');
  });

  test('keeps its own token when another user is persisted', () async {
    await storage.setItem(
      storageKey,
      jsonEncode(
        sessionJson(
          'other',
          lifetime: const Duration(hours: 2),
          userId: '11111111-1111-1111-1111-111111111111',
        ),
      ),
    );
    httpB.stub(sessionJson('r1'), method: HttpMethod.post, path: '/token');

    await b.getSession();

    expect(sentRefreshToken(), initialRefreshToken);
  });

  test('keeps its own token when an older session is persisted', () async {
    await storage.setItem(
      storageKey,
      jsonEncode(sessionJson('older', lifetime: const Duration(seconds: 10))),
    );
    httpB.stub(sessionJson('r1'), method: HttpMethod.post, path: '/token');

    await b.getSession();

    expect(sentRefreshToken(), initialRefreshToken);
  });

  test('keeps its own token when nothing is persisted', () async {
    await storage.removeItem(storageKey);
    httpB.stub(sessionJson('r1'), method: HttpMethod.post, path: '/token');

    await b.getSession();

    expect(sentRefreshToken(), initialRefreshToken);
  });

  test('keeps its own token when the storage cannot be read', () async {
    await rotateOnA(['r1', 'r2']);
    storage.failReads = true;
    httpB.stub(sessionJson('r3'), method: HttpMethod.post, path: '/token');

    await b.getSession();

    expect(sentRefreshToken(), initialRefreshToken);
  });

  test('sends a token the client never stored unchanged', () async {
    await rotateOnA(['r1', 'r2']);
    httpB.stub(sessionJson('r3'), method: HttpMethod.post, path: '/token');

    await b.refreshSession('given');

    expect(sentRefreshToken(), 'given');
  });
}

class _FailingStorage extends TestAsyncStorage {
  bool failReads = false;

  /// Holds back every read until it completes.
  Completer<void>? readGate;

  @override
  Future<String?> getItem(String key) async {
    if (failReads) throw StateError('Storage is unavailable');
    final value = await super.getItem(key);
    await readGate?.future;
    return value;
  }
}
