import 'dart:async';

import 'package:supabase/supabase.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  const supabaseKey = 'supabaseKey';
  late MockSupabaseHttpClient httpClient;
  late SupabaseClient supabase;

  void initializeWith({bool autoRetry = true, Duration? requestTimeout}) {
    supabase = SupabaseClient(
      'http://localhost:9999',
      supabaseKey,
      httpClient: httpClient,
      authOptions: AuthClientOptions(
        asyncStorage: MemoryAuthAsyncStorage(),
      ),
      postgrestOptions: PostgrestClientOptions(
        autoRetry: autoRetry,
        requestTimeout: requestTimeout,
      ),
    );
  }

  /// A client whose retries are off, so a request that fails on the first
  /// response proves that the options reached the PostgREST client.
  void initializeWithoutRetries() {
    httpClient.stubStatuses([503, 200], body: []);
    initializeWith(autoRetry: false);
  }

  void initializeStalled() {
    httpClient.stubStall();
    initializeWith(
      autoRetry: false,
      requestTimeout: const Duration(milliseconds: 50),
    );
  }

  setUp(() {
    httpClient = MockSupabaseHttpClient();
  });

  tearDown(() async {
    await supabase.dispose();
  });

  final requests = <String, Future<Object?> Function(SupabaseClient)>{
    'from()': (client) => client.from('todos').select(),
    'schema().from()': (client) =>
        client.schema('personal').from('todos').select(),
    'rpc()': (client) => client.rpc('get_todos', params: {}, get: true),
  };

  for (final MapEntry(key: name, value: send) in requests.entries) {
    test('$name honors disabled retries', () async {
      initializeWithoutRetries();

      await expectLater(
        () => send(supabase),
        throwsA(isA<PostgrestApiException>()),
      );

      expect(httpClient.requests, hasLength(1));
    });
  }

  test('from() times out with the configured request timeout', () async {
    initializeStalled();

    await expectLater(
      () => supabase.from('todos').select(),
      throwsA(
        isA<PostgrestTransportException>().having(
          (error) => error.cause,
          'cause',
          isA<TimeoutException>(),
        ),
      ),
    );

    expect(httpClient.requests, hasLength(1));
  });

  test('schema().from() times out with the configured timeout', () async {
    initializeStalled();

    await expectLater(
      () => supabase.schema('personal').from('todos').select(),
      throwsA(
        isA<PostgrestTransportException>().having(
          (error) => error.cause,
          'cause',
          isA<TimeoutException>(),
        ),
      ),
    );

    expect(httpClient.requests, hasLength(1));
  });
}
