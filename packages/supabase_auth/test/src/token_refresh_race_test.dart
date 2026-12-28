import 'dart:async';
import 'dart:convert';

import 'package:supabase_auth/supabase_auth.dart';
import 'package:http/http.dart';
import 'package:test/test.dart';

import '../utils.dart';

Map<String, dynamic> get _mockUserJson => {
  'id': 'mock-user-id',
  'aud': 'authenticated',
  'role': 'authenticated',
  'email': 'mock@example.com',
  'app_metadata': {
    'provider': 'email',
    'providers': ['email'],
  },
  'user_metadata': {},
  'created_at': '2024-01-01T00:00:00.000Z',
  'updated_at': '2024-01-01T00:00:00.000Z',
};

String _freshAccessToken({String sub = 'mock-user-id'}) {
  final expiresAt = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
  final issuedAt = expiresAt - 3600;
  return unsignedTestJwt({'exp': expiresAt, 'iat': issuedAt, 'sub': sub});
}

String _tokenResponseJson({
  String refreshToken = 'new-refresh-token',
}) {
  final accessToken = _freshAccessToken();
  return jsonEncode({
    'access_token': accessToken,
    'token_type': 'bearer',
    'expires_in': 3600,
    'refresh_token': refreshToken,
    'user': _mockUserJson,
  });
}

class _DelayedTokenMockClient extends BaseClient {
  int tokenRequestCount = 0;

  /// Completer that controls when the /token response is released.
  /// When null, /token responds immediately.
  Completer<void>? tokenGate;

  /// If set, /token returns this status code instead of 200.
  int? tokenStatusOverride;

  /// The refresh token to include in the /token response.
  final String responseRefreshToken = 'new-refresh-token';

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final path = request.url.path;

    if (path.contains('/token')) {
      tokenRequestCount++;

      if (tokenGate != null) {
        await tokenGate!.future;
      }

      if (tokenStatusOverride != null) {
        return StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'code': 'refresh_token_not_found',
                'msg': 'Invalid Refresh Token: Refresh Token Not Found',
              }),
            ),
          ),
          tokenStatusOverride!,
        );
      }

      return StreamedResponse(
        Stream.value(
          utf8.encode(
            _tokenResponseJson(
              refreshToken: responseRefreshToken,
            ),
          ),
        ),
        200,
      );
    }

    if (path.endsWith('/user')) {
      return StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(_mockUserJson))),
        200,
      );
    }

    if (path.contains('/logout')) {
      return StreamedResponse(Stream.empty(), 204);
    }

    return StreamedResponse(Stream.empty(), 404);
  }
}

void main() {
  late _DelayedTokenMockClient mockClient;
  late AuthClient client;

  AuthClient makeClient() {
    return AuthClient(
      url: 'https://example.supabase.co',
      httpClient: mockClient,
      asyncStorage: TestAsyncStorage(),
      autoRefreshToken: false,
    );
  }

  setUp(() {
    mockClient = _DelayedTokenMockClient();
    client = makeClient();
  });

  group('Token refresh race conditions', () {
    test('signOut during in-flight refresh does not restore session', () async {
      mockClient.tokenGate = Completer<void>();

      final refreshFuture = client.setSession('old-refresh-token');

      await Future<void>.delayed(Duration.zero);

      await client.signOut();
      expect(client.currentSession, isNull);

      mockClient.tokenGate!.complete();

      await refreshFuture;

      expect(client.currentSession, isNull);
    });

    test('signIn during in-flight refresh preserves new session', () async {
      mockClient.tokenGate = Completer<void>();

      final refreshFuture = client.setSession('old-refresh-token');
      await Future<void>.delayed(Duration.zero);

      final freshAccessToken = _freshAccessToken();
      await client.setSession(
        'new-signin-refresh-token',
        accessToken: freshAccessToken,
      );
      expect(client.currentSession?.refreshToken, 'new-signin-refresh-token');

      mockClient.tokenGate!.complete();
      await refreshFuture;

      expect(
        client.currentSession?.refreshToken,
        'new-signin-refresh-token',
      );
    });

    test('concurrent refresh with same token deduplicates', () async {
      final results = await Future.wait([
        client.setSession('same-token'),
        client.setSession('same-token'),
      ]);

      expect(results[0].accessToken, results[1].accessToken);

      expect(mockClient.tokenRequestCount, 1);
    });

    test('concurrent refresh with different tokens '
        'both execute (version guard ensures correctness)', () async {
      final future1 = client.setSession('token-A');
      final future2 = client.setSession('token-B');

      await Future.wait([future1, future2]);

      expect(mockClient.tokenRequestCount, 2);
    });

    test('A-B-A pattern: repeated token request deduplicates '
        'even when another token is in-flight', () async {
      mockClient.tokenGate = Completer<void>();

      final futureA1 = client.setSession('token-A');
      await Future<void>.delayed(Duration.zero);

      final futureB = client.setSession('token-B');

      final futureA2 = client.setSession('token-A');

      mockClient.tokenGate!.complete();

      final results = await Future.wait([futureA1, futureB, futureA2]);

      expect(results[0].accessToken, results[2].accessToken);

      expect(mockClient.tokenRequestCount, 2);
    });

    test('dispose completes active refresh with error', () async {
      mockClient.tokenGate = Completer<void>();

      final refreshFuture = client.setSession('some-token');
      await Future<void>.delayed(Duration.zero);

      unawaited(client.dispose());

      await expectLater(
        refreshFuture,
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'Disposed',
          ),
        ),
      );
    });

    test('refresh failure does not sign out '
        'if session changed during refresh', () async {
      mockClient.tokenGate = Completer<void>();
      mockClient.tokenStatusOverride = 400;

      final refreshFuture = client.setSession('old-token');
      await Future<void>.delayed(Duration.zero);

      final freshAccessToken = _freshAccessToken();
      await client.setSession(
        'new-refresh-token',
        accessToken: freshAccessToken,
      );
      expect(client.currentSession, isNotNull);
      expect(client.currentSession?.refreshToken, 'new-refresh-token');

      mockClient.tokenGate!.complete();

      await expectLater(refreshFuture, throwsA(isA<AuthException>()));

      expect(client.currentSession, isNotNull);
      expect(client.currentSession?.refreshToken, 'new-refresh-token');
    });

    test(
      'signOut event is emitted when refresh fails and session is unchanged',
      () async {
        final events = <AuthChangeEvent>[];
        client.onAuthStateChange.listen((state) {
          events.add(state.event);
        });

        final freshAccessToken = _freshAccessToken();
        await client.setSession('initial-token', accessToken: freshAccessToken);
        events.clear();

        mockClient.tokenStatusOverride = 400;

        try {
          await client.refreshSession('initial-token');
        } catch (_) {}

        expect(client.currentSession, isNull);
        expect(events, contains(AuthChangeEvent.signedOut));
      },
    );
  });
}
