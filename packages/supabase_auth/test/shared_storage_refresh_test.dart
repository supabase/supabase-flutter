import 'dart:async';
import 'dart:convert';

import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'utils.dart';

/// Two clients that persist to the same storage, such as one in a background
/// isolate, share the refresh token. A client whose session another one has
/// refreshed since refreshes with the persisted refresh token, not its old
/// one, which the server treats as reuse once it is two rotations behind.
void main() {
  const authUrl = 'http://localhost:9999';
  const initialRefreshToken = 'tDoDnvj5MKLuZOQ65KyVfQ';

  late _GatedStorage storage;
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

  Map<String, dynamic> refreshed(
    String refreshToken, {
    Duration lifetime = const Duration(hours: 1),
  }) {
    final expiresAt = DateTime.now().add(lifetime);
    return testSessionResponseJson(
      accessToken: unsignedTestJwt({
        'exp': expiresAt.millisecondsSinceEpoch ~/ 1000,
        'sub': testUserId,
      }),
      refreshToken: refreshToken,
      expiresIn: lifetime.inSeconds,
    );
  }

  setUp(() async {
    storage = _GatedStorage();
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
    b.onAuthStateChange.listen((state) => events.add(state.event));
    await pumpEventQueue();
    events.clear();
  });

  test('refreshes with the token another client persisted', () async {
    for (final token in ['r1', 'r2']) {
      httpA.stub(
        refreshed(token),
        method: HttpMethod.post,
        path: '/token',
        times: 1,
      );
      await a.refreshSession();
    }
    await pumpEventQueue();
    httpB.stub(refreshed('r3'), method: HttpMethod.post, path: '/token');

    final session = await b.getSession();
    await pumpEventQueue();

    final requests = httpB.requestsTo('/token', method: HttpMethod.post);
    expect(requests.single.jsonBody, {'refresh_token': 'r2'});
    expect(session?.refreshToken, 'r3');
    expect(events, isNot(contains(AuthChangeEvent.signedOut)));
    expect(
      await storage.getItem(defaultPersistSessionKey(authUrl)),
      contains('"refresh_token":"r3"'),
    );
  });

  test('joins the refresh of the adopted token', () async {
    for (final token in ['r1', 'r2']) {
      httpA.stub(
        refreshed(token),
        method: HttpMethod.post,
        path: '/token',
        times: 1,
      );
      await a.refreshSession();
    }
    await pumpEventQueue();
    final response = Completer<void>();
    httpB.stubHandler(
      (_) async {
        await response.future;
        return jsonResponse(refreshed('r3'));
      },
      method: HttpMethod.post,
      path: '/token',
    );

    final first = b.getSession();
    await pumpEventQueue();
    final second = b.refreshSession();
    response.complete();
    await Future.wait([first, second]);

    final requests = httpB.requestsTo('/token', method: HttpMethod.post);
    expect(requests.single.jsonBody, {'refresh_token': 'r2'});
  });

  test('joins a refresh of the persisted token in flight', () async {
    for (final token in ['r1', 'r2']) {
      httpA.stub(
        refreshed(token),
        method: HttpMethod.post,
        path: '/token',
        times: 1,
      );
      await a.refreshSession();
    }
    await pumpEventQueue();
    final readGate = storage.readGate = Completer<void>();
    final response = Completer<void>();
    httpB.stubHandler(
      (_) async {
        await response.future;
        return jsonResponse(refreshed('r3'));
      },
      method: HttpMethod.post,
      path: '/token',
    );

    final stored = b.getSession();
    await pumpEventQueue();
    final explicit = b.refreshSession('r2');
    await pumpEventQueue();
    readGate.complete();
    await pumpEventQueue();
    response.complete();
    await Future.wait([stored, explicit]);

    final requests = httpB.requestsTo('/token', method: HttpMethod.post);
    expect(requests.single.jsonBody, {'refresh_token': 'r2'});
    expect(b.currentSession?.refreshToken, 'r3');
  });

  test('keeps its own token when another user is persisted', () async {
    await signInTestUser(a, userId: '11111111-1111-1111-1111-111111111111');
    await pumpEventQueue();
    httpB.stub(refreshed('r1'), method: HttpMethod.post, path: '/token');

    await b.getSession();

    final requests = httpB.requestsTo('/token', method: HttpMethod.post);
    expect(requests.single.jsonBody, {'refresh_token': initialRefreshToken});
  });

  test('keeps its own token when an older session is persisted', () async {
    // A write from another isolate can land after a newer one.
    await storage.setItem(
      defaultPersistSessionKey(authUrl),
      jsonEncode(refreshed('older', lifetime: const Duration(seconds: 10))),
    );
    httpB.stub(refreshed('r1'), method: HttpMethod.post, path: '/token');

    await b.getSession();

    final requests = httpB.requestsTo('/token', method: HttpMethod.post);
    expect(requests.single.jsonBody, {'refresh_token': initialRefreshToken});
  });

  test('keeps a sign-in made while the storage is read', () async {
    const otherUserId = '11111111-1111-1111-1111-111111111111';
    final readGate = storage.readGate = Completer<void>();
    httpB.stub(refreshed('r1'), method: HttpMethod.post, path: '/token');

    final refresh = b.getSession();
    await pumpEventQueue();
    await signInTestUser(b, userId: otherUserId);
    readGate.complete();
    await refresh;

    expect(b.currentSession?.user.id, otherUserId);
  });

  test('keeps a user update made while the storage is read', () async {
    await signInTestUser(b);
    httpA.stub(
      refreshed('r1', lifetime: const Duration(hours: 2)),
      method: HttpMethod.post,
      path: '/token',
    );
    await a.refreshSession();
    await pumpEventQueue();
    final readGate = storage.readGate = Completer<void>();
    httpB.stub(refreshed('r2'), method: HttpMethod.post, path: '/token');
    httpB.stub(
      {
        ...testUserJson(),
        'user_metadata': {'name': 'updated'},
      },
      method: HttpMethod.put,
      path: '/user',
    );

    final refresh = b.refreshSession();
    await pumpEventQueue();
    await b.updateUser(UserAttributes(data: {'name': 'updated'}));
    readGate.complete();
    await refresh;

    final requests = httpB.requestsTo('/token', method: HttpMethod.post);
    expect(requests.single.jsonBody, {'refresh_token': 'r1'});
    expect(b.currentSession?.user.userMetadata, {'name': 'updated'});
  });
}

/// Returns what it read only once [readGate] completes.
class _GatedStorage extends TestAsyncStorage {
  Completer<void>? readGate;

  @override
  Future<String?> getItem(String key) async {
    final value = await super.getItem(key);
    await readGate?.future;
    return value;
  }
}
