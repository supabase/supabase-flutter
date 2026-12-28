import 'dart:async';
import 'dart:convert';

import 'package:supabase_auth/supabase_auth.dart';
import 'package:http/http.dart';
import 'package:test/test.dart';

import 'custom_http_client.dart' show testJwtSecret;
import 'utils.dart';

/// HTTP client that simulates server-side refresh token consumption.
///
/// - First use of a refresh token succeeds and returns new tokens
/// - Second use of the SAME refresh token returns 400
///   "refresh_token_already_used"
///
/// This simulates real GoTrue server behavior where refresh tokens are
/// single-use.
class RefreshTokenTrackingHttpClient extends BaseClient {
  RefreshTokenTrackingHttpClient({this.responseDelay, this.holdFirstRequest});
  final Set<String> _usedRefreshTokens = {};
  final List<String> requestLog = [];
  int requestCount = 0;

  /// Optional delay before responding (to simulate network latency)
  final Duration? responseDelay;

  /// Completer to control when the first request completes
  final Completer<void>? holdFirstRequest;

  /// Manually mark a token as used (to simulate race condition where
  /// another request already consumed the token)
  void markTokenAsUsed(String token) {
    _usedRefreshTokens.add(token);
  }

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    requestCount++;
    final requestNumber = requestCount;

    String? refreshToken;
    if (request is Request) {
      try {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        refreshToken = body['refresh_token'] as String?;
      } catch (_) {}
    }

    requestLog.add(
      'Request #$requestNumber: refresh_token=${refreshToken ?? "unknown"}',
    );

    if (responseDelay != null) {
      await Future.delayed(responseDelay!);
    }

    if (requestNumber == 1 && holdFirstRequest != null) {
      await holdFirstRequest!.future;
    }

    if (refreshToken != null && _usedRefreshTokens.contains(refreshToken)) {
      return StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'code': 'refresh_token_already_used',
              'msg': 'Invalid Refresh Token: Already Used',
            }),
          ),
        ),
        400,
        request: request,
        headers: {'x-sb-api-version': '2024-01-01'},
      );
    }

    if (refreshToken != null) {
      _usedRefreshTokens.add(refreshToken);
    }

    final newRefreshToken =
        'new-refresh-token-${DateTime.now().millisecondsSinceEpoch}';
    final accessToken = signedTestJwt({
      'exp': (DateTime.now().millisecondsSinceEpoch / 1000).round() + 3600,
      'sub': userId1,
      'role': 'authenticated',
    }, secret: testJwtSecret);

    return StreamedResponse(
      Stream.value(
        utf8.encode(
          jsonEncode({
            'access_token': accessToken,
            'token_type': 'bearer',
            'expires_in': 3600,
            'refresh_token': newRefreshToken,
            'user': {
              'id': userId1,
              'aud': 'authenticated',
              'role': 'authenticated',
              'email': 'test@example.com',
              'email_confirmed_at': DateTime.now().toIso8601String(),
              'app_metadata': {
                'provider': 'email',
                'providers': ['email'],
              },
              'user_metadata': {},
              'identities': [],
              'created_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
            },
          }),
        ),
      ),
      200,
      request: request,
    );
  }
}

/// HTTP client that always rejects a refresh with a non-retryable
/// "invalid refresh token" error, simulating a revoked or expired token.
class InvalidRefreshTokenHttpClient extends BaseClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    return StreamedResponse(
      Stream.value(
        utf8.encode(
          jsonEncode({
            'code': 'refresh_token_not_found',
            'msg': 'Invalid Refresh Token: Refresh Token Not Found',
          }),
        ),
      ),
      400,
      request: request,
      headers: {'x-sb-api-version': '2024-01-01'},
    );
  }
}

/// Creates an expired session string for the test user (userId1)
String createExpiredSessionForUser1() => getSessionData(
  DateTime.now().subtract(Duration(hours: 1)),
  userId: userId1,
).sessionString;

void main() {
  const authUrl = 'http://localhost:9999';

  group('Refresh token race condition fix tests', () {
    test(
      'concurrent recoverSession calls are bundled (protected by completer)',
      () async {
        final httpClient = RefreshTokenTrackingHttpClient();
        final client = AuthClient(
          url: authUrl,
          asyncStorage: TestAsyncStorage(),
          httpClient: httpClient,
        );

        final expiredSession = createExpiredSessionForUser1();

        final results = await Future.wait([
          client.recoverSession(expiredSession),
          client.recoverSession(expiredSession),
        ]);

        expect(results[0].accessToken, results[1].accessToken);

        expect(
          httpClient.requestCount,
          1,
          reason: 'Concurrent calls should be bundled into one request',
        );
      },
    );

    test(
      'FIXED: sequential recoverSession calls with same user return current '
      'session',
      () async {
        final httpClient = RefreshTokenTrackingHttpClient();
        final client = AuthClient(
          url: authUrl,
          asyncStorage: TestAsyncStorage(),
          httpClient: httpClient,
        );

        final expiredSession = createExpiredSessionForUser1();

        await client.recoverSession(expiredSession);
        expect(httpClient.requestCount, 1);

        final newRefreshToken = client.currentSession?.refreshToken;
        expect(newRefreshToken, isNot('-yeS4omysFs9tpUYBws9Rg'));

        final result2 = await client.recoverSession(expiredSession);

        expect(result2.refreshToken, newRefreshToken);
        expect(
          httpClient.requestCount,
          1,
          reason:
              'Should not make request if session already refreshed for same '
              'user',
        );
      },
    );

    test(
      'FIXED: recoverSession races with autoRefreshTokenTick safely',
      () async {
        final holdFirstRequest = Completer<void>();
        final httpClient = RefreshTokenTrackingHttpClient(
          holdFirstRequest: holdFirstRequest,
        );

        final client = AuthClient(
          url: authUrl,
          asyncStorage: TestAsyncStorage(),
          httpClient: httpClient,
          autoRefreshToken: true,
        );

        final expiredSession = createExpiredSessionForUser1();

        final recoverFuture = client.recoverSession(expiredSession);

        await Future.delayed(Duration(milliseconds: 10));

        client.startAutoRefresh();

        holdFirstRequest.complete();

        await recoverFuture;

        client.stopAutoRefresh();

        expect(httpClient.requestCount, lessThanOrEqualTo(2));
      },
    );

    test(
      'FIXED: restoring an expired session followed by concurrent refresh '
      'attempts',
      () async {
        final httpClient = RefreshTokenTrackingHttpClient(
          responseDelay: Duration(milliseconds: 50),
        );

        final client = AuthClient(
          url: authUrl,
          asyncStorage: TestAsyncStorage(),
          httpClient: httpClient,
          autoRefreshToken: true,
        );

        final expiredSession = createExpiredSessionForUser1();

        client.signInWithSession(Session.fromJson(jsonDecode(expiredSession)));
        expect(client.currentSession?.isExpired, isTrue);

        client.startAutoRefresh();

        final recoverFuture = client.recoverSession(expiredSession);

        await Future.delayed(Duration(milliseconds: 100));

        await recoverFuture;

        client.stopAutoRefresh();

        expect(httpClient.requestCount, lessThanOrEqualTo(2));
      },
    );

    test(
      'FIXED: "refresh_token_already_used" error is handled gracefully when '
      'session is valid',
      () async {
        final httpClient = RefreshTokenTrackingHttpClient();

        final client = AuthClient(
          url: authUrl,
          asyncStorage: TestAsyncStorage(),
          httpClient: httpClient,
          autoRefreshToken: true,
        );

        final expiredSession = createExpiredSessionForUser1();

        client.signInWithSession(Session.fromJson(jsonDecode(expiredSession)));
        expect(client.currentSession?.isExpired, isTrue);
        expect(httpClient.requestCount, 0);

        await client.refreshSession();
        expect(httpClient.requestCount, 1);

        final newToken = client.currentSession?.refreshToken;
        expect(newToken, isNot('-yeS4omysFs9tpUYBws9Rg'));
        expect(client.currentSession?.isExpired, isFalse);

        httpClient.markTokenAsUsed(newToken!);

        await client.refreshSession();

        expect(client.currentSession, isNotNull);
        expect(client.currentSession?.isExpired, isFalse);
      },
    );

    test(
      'FIXED: signedOut event is NOT emitted when session is still valid',
      () async {
        final httpClient = RefreshTokenTrackingHttpClient();
        final client = AuthClient(
          url: authUrl,
          asyncStorage: TestAsyncStorage(),
          httpClient: httpClient,
        );

        final expiredSession = createExpiredSessionForUser1();
        await client.recoverSession(expiredSession);

        final validSession = client.currentSession;
        expect(validSession, isNotNull);
        expect(validSession!.isExpired, isFalse);

        final authEvents = <AuthChangeEvent>[];
        final subscription = client.onAuthStateChange.listen(
          (state) {
            authEvents.add(state.event);
          },
          onError: (_) {},
        );

        await client.recoverSession(expiredSession);

        await Future.delayed(Duration(milliseconds: 50));

        expect(
          authEvents,
          isNot(contains(AuthChangeEvent.signedOut)),
          reason: 'Should not sign out user when session is still valid',
        );

        expect(client.currentSession?.accessToken, validSession.accessToken);

        await subscription.cancel();
      },
    );

    test(
      'FIXED: concurrent recoverSession and autoRefreshTick both succeed with '
      'same result',
      () async {
        final httpClient = RefreshTokenTrackingHttpClient(
          responseDelay: Duration(milliseconds: 50),
        );

        final client = AuthClient(
          url: authUrl,
          asyncStorage: TestAsyncStorage(),
          httpClient: httpClient,
          autoRefreshToken: true,
        );

        final expiredSession = createExpiredSessionForUser1();
        client.signInWithSession(Session.fromJson(jsonDecode(expiredSession)));

        client.startAutoRefresh();

        final recoverFuture = client.recoverSession(expiredSession);

        await Future.delayed(Duration(milliseconds: 10));

        await recoverFuture;

        client.stopAutoRefresh();

        expect(
          httpClient.requestCount,
          lessThanOrEqualTo(2),
          reason: 'Refresh attempts should be handled without errors',
        );

        expect(client.currentSession?.isExpired, isFalse);
      },
    );

    test(
      'FIXED: recoverSession returns current session for same user when '
      'already valid',
      () async {
        final httpClient = RefreshTokenTrackingHttpClient();
        final client = AuthClient(
          url: authUrl,
          asyncStorage: TestAsyncStorage(),
          httpClient: httpClient,
        );

        final expiredSession = createExpiredSessionForUser1();
        await client.recoverSession(expiredSession);
        expect(httpClient.requestCount, 1);

        final currentToken = client.currentSession?.refreshToken;

        final result2 = await client.recoverSession(expiredSession);

        expect(result2.refreshToken, currentToken);
        expect(
          httpClient.requestCount,
          1,
          reason:
              'Should not attempt refresh when current session is valid for '
              'same user',
        );
      },
    );

    test('signedOut event carries the sign-out reason on an invalid refresh '
        'token', () async {
      final client = AuthClient(
        url: authUrl,
        asyncStorage: TestAsyncStorage(),
        httpClient: InvalidRefreshTokenHttpClient(),
      );

      AuthState? signedOutState;
      final subscription = client.onAuthStateChange.listen(
        (state) {
          if (state.event == AuthChangeEvent.signedOut) {
            signedOutState = state;
          }
        },
        onError: (_) {},
      );

      final expiredSession = createExpiredSessionForUser1();
      await expectLater(
        client.recoverSession(expiredSession),
        throwsA(isA<AuthException>()),
      );

      await pumpEventQueue();

      expect(
        signedOutState,
        isNotNull,
        reason: 'An invalid refresh token should sign the user out',
      );
      expect(
        signedOutState,
        isA<AuthSignedOut>().having(
          (state) => state.reason,
          'reason',
          SignOutReason.sessionExpired,
        ),
        reason: 'The signedOut event should report why the session ended',
      );
      expect(signedOutState!.session, isNull);
      expect(client.currentSession, isNull);

      await subscription.cancel();
    });

    test('signedOut event reports a userInitiated reason on an explicit '
        'signOut', () async {
      final httpClient = RefreshTokenTrackingHttpClient();
      final client = AuthClient(
        url: authUrl,
        asyncStorage: TestAsyncStorage(),
        httpClient: httpClient,
      );

      await client.recoverSession(createExpiredSessionForUser1());
      expect(client.currentSession, isNotNull);

      AuthState? signedOutState;
      final subscription = client.onAuthStateChange.listen(
        (state) {
          if (state.event == AuthChangeEvent.signedOut) {
            signedOutState = state;
          }
        },
        onError: (_) {},
      );

      await client.signOut();
      await pumpEventQueue();

      expect(signedOutState, isNotNull);
      expect(
        signedOutState,
        isA<AuthSignedOut>().having(
          (state) => state.reason,
          'reason',
          SignOutReason.userInitiated,
        ),
        reason: 'An explicit signOut should report a userInitiated reason',
      );

      await subscription.cancel();
    });

    test(
      'recoverSession stays in the stack trace when the refresh fails',
      () async {
        final httpClient = RefreshTokenTrackingHttpClient();
        httpClient.markTokenAsUsed('-yeS4omysFs9tpUYBws9Rg');
        final client = AuthClient(
          url: authUrl,
          asyncStorage: TestAsyncStorage(),
          httpClient: httpClient,
        );

        Object? caught;
        StackTrace? trace;
        try {
          await client.recoverSession(createExpiredSessionForUser1());
        } catch (error, stackTrace) {
          caught = error;
          trace = stackTrace;
        }

        expect(caught, isA<AuthException>());
        expect(trace, isNotNull);
        expect(trace!.toString(), contains('recoverSession'));
      },
    );

    test(
      'recoverSession emits a single error for an expired session without '
      'a refresh token',
      () async {
        final client = AuthClient(
          url: authUrl,
          asyncStorage: TestAsyncStorage(),
          autoRefreshToken: false,
          httpClient: RefreshTokenTrackingHttpClient(),
        );
        final expired = jsonDecode(createExpiredSessionForUser1()) as Map
          ..remove('refresh_token');

        var errorCount = 0;
        final subscription = client.onAuthStateChange.listen(
          (_) {},
          onError: (_) => errorCount++,
        );

        await expectLater(
          client.recoverSession(jsonEncode(expired)),
          throwsA(isA<AuthException>()),
        );
        await pumpEventQueue();

        expect(errorCount, 1);

        await subscription.cancel();
      },
    );
  });
}
