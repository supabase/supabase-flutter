@Tags(['integration'])
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:supabase/supabase.dart';
import 'package:test/test.dart';

import 'utils.dart';

const _bucket = 'client-wiring';
const _timeout = Duration(seconds: 10);

late SupabaseClient _admin;
late SupabaseClient _supabase;

/// Asserts that the access token of the signed in user reaches PostgREST,
/// storage and realtime once it is refreshed, and that signing out falls back
/// to the API key.
///
/// The migrations let a user upload only to `<user id>/<iat>` and join only
/// the private topic `client-wiring:<user id>:<iat>`, where `iat` is the issue
/// time of the token the service received.
void main() {
  late String userId;
  late String originalToken;
  late String refreshedToken;

  setUpAll(() async {
    final admin = _createClient(localStackServiceRoleKey);
    await _deleteBucket(admin);
    await admin.storage.createBucket(_bucket);
    await admin.dispose();
  });

  tearDownAll(() async {
    final admin = _createClient(localStackServiceRoleKey);
    await _deleteBucket(admin);
    await admin.dispose();
  });

  setUp(() async {
    _admin = _createClient(localStackServiceRoleKey);
    _supabase = _createClient(localStackAnonKey);
    final session = await _supabase.auth.signInAnonymously();
    userId = session.user.id;
    originalToken = session.accessToken;
    // The issue time has a resolution of seconds, so the refreshed token
    // only differs from the original one in a later second.
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    refreshedToken = (await _supabase.auth.refreshSession()).accessToken;
  });

  tearDown(() async {
    await _supabase.removeAllChannels();
    await _supabase.dispose();
    await _admin.auth.admin.deleteUser(userId);
    await _admin.dispose();
  });

  String issuedAt(String token) => '${decodeTestJwtClaims(token)['iat']}';

  test('the refreshed token is a new one', () {
    expect(refreshedToken, isNot(originalToken));
    expect(issuedAt(refreshedToken), isNot(issuedAt(originalToken)));
  });

  group('a refreshed token', () {
    test('reaches PostgREST', () async {
      final headers = await _requestHeaders(_supabase);
      final claims = await _requestClaims(_supabase);

      expect(headers['authorization'], 'Bearer $refreshedToken');
      expect(claims['sub'], userId);
      expect(claims['role'], 'authenticated');
    });

    test('reaches storage', () async {
      final files = _supabase.storage.from(_bucket);

      await files.uploadBinary(
        '$userId/${issuedAt(refreshedToken)}',
        Uint8List.fromList([1]),
      );
      await expectLater(
        files.uploadBinary(
          '$userId/${issuedAt(originalToken)}',
          Uint8List.fromList([1]),
        ),
        throwsA(isA<StorageApiException>()),
      );
    });

    test('reaches realtime', () async {
      expect(
        await _join('client-wiring:$userId:${issuedAt(refreshedToken)}'),
        RealtimeSubscribeStatus.subscribed,
      );
      expect(
        await _join('client-wiring:$userId:${issuedAt(originalToken)}'),
        RealtimeSubscribeStatus.channelError,
      );
    });
  });

  group('signing out falls back to the API key', () {
    setUp(() async {
      await _supabase.auth.signOut();
    });

    test('on PostgREST', () async {
      final headers = await _requestHeaders(_supabase);
      final claims = await _requestClaims(_supabase);

      expect(headers['authorization'], 'Bearer $localStackAnonKey');
      expect(claims['role'], 'anon');
    });

    test('on storage', () async {
      await expectLater(
        _supabase.storage
            .from(_bucket)
            .uploadBinary(
              '$userId/${issuedAt(refreshedToken)}',
              Uint8List.fromList([1]),
            ),
        throwsA(isA<StorageApiException>()),
      );
    });

    test('on realtime', () async {
      expect(
        await _join('client-wiring:$userId:${issuedAt(refreshedToken)}'),
        RealtimeSubscribeStatus.channelError,
      );
      expect(
        await _join('client-wiring:public', private: false),
        RealtimeSubscribeStatus.subscribed,
      );
    });
  });
}

SupabaseClient _createClient(String key) => SupabaseClient(
  localStackUrl,
  key,
  authOptions: AuthClientOptions(asyncStorage: TestAsyncStorage()),
);

Future<Map<String, dynamic>> _requestHeaders(SupabaseClient client) async =>
    await client.rpc('request_headers') as Map<String, dynamic>;

Future<Map<String, dynamic>> _requestClaims(SupabaseClient client) async =>
    await client.rpc('request_claims') as Map<String, dynamic>;

/// Joins [topic] and returns whether the server let the client subscribe.
Future<RealtimeSubscribeStatus> _join(
  String topic, {
  bool private = true,
}) {
  final channel = _supabase.channel(
    topic,
    options: RealtimeChannelConfig(private: private),
  );
  final outcome = channel.onStatusChange
      .map((change) => change.status)
      .firstWhere(
        (status) =>
            status == RealtimeSubscribeStatus.subscribed ||
            status == RealtimeSubscribeStatus.channelError,
      )
      .timeout(_timeout);
  channel.subscribe();
  return outcome;
}

Future<void> _deleteBucket(SupabaseClient admin) async {
  try {
    await admin.storage.emptyBucket(_bucket);
    await admin.storage.deleteBucket(_bucket);
  } on StorageApiException catch (error) {
    if (error.statusCode != 404) {
      rethrow;
    }
  }
}
