import 'dart:async';

import 'package:http/http.dart' show Abortable;
import 'package:postgrest/postgrest.dart';
import 'package:supabase_common/supabase_common.dart' show runWithRetryJitter;
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

extension type const User(Map<String, dynamic> _json) implements Object {}

const _users = PostgrestTable<User, Never, Never>(
  'users',
  User.new,
  primaryKey: [_id],
);

const _id = PostgrestColumn<User, int>('id');

const _limit = Duration(milliseconds: 50);

/// Long enough for a retry that the timeout did not cancel to be sent.
const _afterRetry = Duration(milliseconds: 400);

void main() {
  late MockSupabaseHttpClient httpClient;

  PostgrestClient client() => PostgrestClient(
    'https://example.com',
    httpClient: httpClient,
  );

  setUp(() {
    httpClient = MockSupabaseHttpClient();
  });

  final builders = <String, Future<Object?> Function(PostgrestClient)>{
    'untyped': (postgrest) => postgrest.from('users').select().timeout(_limit),
    'typed': (postgrest) => postgrest.table(_users).select().timeout(_limit),
  };

  for (final MapEntry(key: name, value: select) in builders.entries) {
    group('$name timeout()', () {
      test('sends no retry after the time limit passes', () async {
        httpClient.stubStatuses([503], body: {'message': 'unavailable'});

        await expectLater(
          runWithRetryJitter(0.15, () => select(client())),
          throwsA(isA<TimeoutException>()),
        );
        await Future<void>.delayed(_afterRetry);

        expect(httpClient.requests, hasLength(1));
      });

      test('cancels the attempt in flight', () async {
        httpClient.stubStall(path: '/users');

        await expectLater(select(client()), throwsA(isA<TimeoutException>()));
        final request = httpClient.requests.single.request as Abortable;
        await request.abortTrigger!.timeout(_afterRetry);

        expect(httpClient.requests, hasLength(1));
      });
    });
  }

  test('timeout() completes with the value of onTimeout', () async {
    httpClient.stubStall(path: '/users');

    final rows = await client()
        .from('users')
        .select()
        .timeout(_limit, onTimeout: () => [<String, dynamic>{}]);

    expect(rows, [<String, dynamic>{}]);
  });

  test('timeout() completes with the result when it arrives in time', () async {
    httpClient.stub([
      {'id': 1},
    ], path: '/users');

    final rows = await client()
        .from('users')
        .select()
        .timeout(const Duration(seconds: 5));

    expect(rows, [
      {'id': 1},
    ]);
  });

  test('timeout() keeps an abort signal of the caller', () async {
    httpClient.stubStall(path: '/users');

    await expectLater(
      client()
          .from('users')
          .select()
          .abortSignal(Future.value())
          .timeout(const Duration(seconds: 5)),
      throwsA(isA<RequestAbortedException>()),
    );
  });
}
