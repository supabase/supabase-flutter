@Tags(['integration'])
library;

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:dotenv/dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'utils.dart';

void main() {
  final env = DotEnv()..load();
  final authUrl = getAuthUrl(env);
  final anonToken = getAnonToken(env);

  setUp(() async {
    final response = await http.post(
      Uri.parse(resetAuthDataUrl),
      headers: {
        'apikey': getServiceRoleToken(env),
        'Authorization': 'Bearer ${getServiceRoleToken(env)}',
      },
    );
    if (response.body.isNotEmpty) throw response.body;
  });

  /// Runs [body] with a client whose clock is ahead of the real one by what
  /// [body] sets the offset to, so a session can be about to expire on the
  /// device without waiting for the expiry the stack issues tokens with.
  Future<void> withShiftedClock(
    Future<void> Function(AuthClient client, void Function(Duration) shift)
    body,
  ) {
    var offset = Duration.zero;
    return withClock(Clock(() => DateTime.now().add(offset)), () async {
      final client = AuthClient(
        url: authUrl,
        headers: {'Authorization': 'Bearer $anonToken', 'apikey': anonToken},
        asyncStorage: TestAsyncStorage(),
      );
      try {
        await body(client, (value) => offset = value);
      } finally {
        await client.dispose();
      }
    });
  }

  Future<AuthState> nextEvent(AuthClient client, AuthChangeEvent event) =>
      client.onAuthStateChange
          .firstWhere((state) => state.event == event)
          .timeout(const Duration(seconds: 10));

  test('refreshes a session that is about to expire', () async {
    await withShiftedClock((client, shift) async {
      final session = await client.signInWithPassword(
        email: email1,
        password: password,
      );

      shift(Duration(seconds: session.expiresIn! - 20));
      final refreshed = nextEvent(client, AuthChangeEvent.tokenRefreshed);
      client.startAutoRefresh();

      final newSession = (await refreshed).session!;
      expect(newSession.refreshToken, isNot(session.refreshToken));
      expect(client.currentSession?.refreshToken, newSession.refreshToken);
      expect((await client.getUser()).user?.id, userId1);
    });
  });

  test('signs out when the session was revoked on the server', () async {
    await withShiftedClock((client, shift) async {
      final session = await client.signInWithPassword(
        email: email1,
        password: password,
      );

      final otherDevice = AuthClient(
        url: authUrl,
        headers: {'Authorization': 'Bearer $anonToken', 'apikey': anonToken},
        asyncStorage: TestAsyncStorage(),
        autoRefreshToken: false,
      );
      addTearDown(otherDevice.dispose);
      await otherDevice.setSession(session.refreshToken!);
      await otherDevice.signOut(scope: SignOutScope.global);

      shift(Duration(seconds: session.expiresIn! - 20));
      final signedOut = nextEvent(client, AuthChangeEvent.signedOut);
      client.startAutoRefresh();

      await signedOut;
      expect(client.currentSession, isNull);
    });
  });
}
