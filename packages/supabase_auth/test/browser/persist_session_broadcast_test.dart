@TestOn('browser')
library;

import 'package:supabase_auth/src/broadcast_web.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  const url = 'https://project.supabase.co/auth/v1';

  // The tabs of a browser share their storage.
  late MemoryAuthAsyncStorage storage;

  setUp(() => storage = MemoryAuthAsyncStorage());

  AuthClient createClient({required bool persistSession}) {
    final client = AuthClient(
      url: url,
      autoRefreshToken: false,
      httpClient: MockSupabaseHttpClient()
        ..stub(null, path: '/auth/v1/logout', statusCode: 204),
      asyncStorage: storage,
      persistSession: persistSession,
    );
    addTearDown(client.dispose);
    return client;
  }

  /// Runs [act] while listening for broadcasts on [auth], then gives a
  /// message that [act] may have caused time to arrive.
  Future<List<AuthState>> collectBroadcasts(
    AuthClient auth,
    Future<void> Function() act,
  ) async {
    final broadcasts = <AuthState>[];
    final subscription = auth.onAuthStateChange
        .where((state) => state.fromBroadcast)
        .listen(broadcasts.add);
    await act();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await subscription.cancel();
    return broadcasts;
  }

  test('a persisted session reaches the other persisting clients', () async {
    final sender = createClient(persistSession: true);
    final receiver = createClient(persistSession: true);

    final received = receiver.onAuthStateChange
        .firstWhere((state) => state.fromBroadcast)
        .timeout(const Duration(seconds: 5));
    final session = await signInTestUser(sender);

    final state = await received;
    expect(state.event, AuthChangeEvent.signedIn);
    expect(state.session?.accessToken, session.accessToken);
    expect(receiver.currentSession?.accessToken, session.accessToken);
  });

  test('a sign-out reaches the other persisting clients', () async {
    final sender = createClient(persistSession: true);
    final receiver = createClient(persistSession: true);
    await signInTestUser(sender);
    await receiver.onAuthStateChange
        .firstWhere((state) => state.fromBroadcast)
        .timeout(const Duration(seconds: 5));

    final broadcasts = await collectBroadcasts(receiver, sender.signOut);

    expect(broadcasts.map((state) => state.event), [
      AuthChangeEvent.signedOut,
    ]);
    expect(receiver.currentSession, isNull);
  });

  test('switching accounts reaches the other persisting clients', () async {
    final sender = createClient(persistSession: true);
    final receiver = createClient(persistSession: true);
    await signInTestUser(sender);
    await receiver.onAuthStateChange
        .firstWhere((state) => state.fromBroadcast)
        .timeout(const Duration(seconds: 5));

    late Session session;
    final broadcasts = await collectBroadcasts(receiver, () async {
      await sender.signOut();
      session = await signInTestUser(sender, userId: 'other-user');
    });

    expect(broadcasts.map((state) => state.event), [
      AuthChangeEvent.signedOut,
      AuthChangeEvent.signedIn,
    ]);
    expect(receiver.currentSession?.accessToken, session.accessToken);
  });

  test('a client without a persisted session is left alone', () async {
    final sender = createClient(persistSession: true);
    final bystander = createClient(persistSession: false);

    final broadcasts = await collectBroadcasts(
      bystander,
      () => signInTestUser(sender),
    );

    expect(broadcasts, isEmpty);
    expect(bystander.currentSession, isNull);
  });

  test('a client without a persisted session does not broadcast', () async {
    final sender = createClient(persistSession: false);
    final receiver = createClient(persistSession: true);

    final broadcasts = await collectBroadcasts(
      receiver,
      () => signInTestUser(sender),
    );

    expect(broadcasts, isEmpty);
    expect(receiver.currentSession, isNull);
  });

  group('a message posted by another script on the origin', () {
    void post(AuthClient receiver, Map<String, dynamic> message) {
      final channel = getBroadcastChannel(receiver.storageKey);
      addTearDown(channel.close);
      channel.postMessage(message);
    }

    Map<String, dynamic> forgedSessionJson() => testSessionResponseJson(
      accessToken: unsignedTestJwt({
        'exp':
            DateTime.now()
                .add(const Duration(hours: 1))
                .millisecondsSinceEpoch ~/
            1000,
        'sub': 'forged-user',
      }),
      refreshToken: 'forged-refresh-token',
    );

    test('is ignored when its session is not the persisted one', () async {
      final receiver = createClient(persistSession: true);
      await receiver.initialized;

      final broadcasts = await collectBroadcasts(receiver, () async {
        post(receiver, {
          'event': AuthChangeEvent.signedIn.value,
          'session': forgedSessionJson(),
        });
      });

      expect(broadcasts, isEmpty);
      expect(receiver.currentSession, isNull);
    });

    test('replacing the persisted session is ignored', () async {
      final receiver = createClient(persistSession: true);
      final session = await signInTestUser(receiver);

      final broadcasts = await collectBroadcasts(receiver, () async {
        post(receiver, {
          'event': AuthChangeEvent.tokenRefreshed.value,
          'session': forgedSessionJson(),
        });
      });

      expect(broadcasts, isEmpty);
      expect(receiver.currentSession?.accessToken, session.accessToken);
    });

    test('signing out while a session is persisted is ignored', () async {
      final receiver = createClient(persistSession: true);
      final session = await signInTestUser(receiver);

      final broadcasts = await collectBroadcasts(receiver, () async {
        post(receiver, {
          'event': AuthChangeEvent.signedOut.value,
          'session': null,
        });
      });

      expect(broadcasts, isEmpty);
      expect(receiver.currentSession?.accessToken, session.accessToken);
    });
  });
}
