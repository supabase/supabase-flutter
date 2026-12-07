import 'dart:async';

import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';
import 'package:test/test.dart';

void main() {
  late int requestCount;
  late SupabaseClient client;

  SupabaseClient clientWith(
    PostgrestClientOptions options, {
    Client? httpClient,
  }) {
    return SupabaseClient(
      'https://project.supabase.co',
      'publishable-key',
      httpClient:
          httpClient ??
          MockClient((request) async {
            requestCount++;
            return Response(
              '{"message":"unavailable"}',
              503,
              request: request,
            );
          }),
      postgrestOptions: options,
    );
  }

  setUp(() => requestCount = 0);

  tearDown(() => client.dispose());

  group('retryEnabled: false', () {
    setUp(() {
      client = clientWith(const PostgrestClientOptions(retryEnabled: false));
    });

    test('sends a table query once', () async {
      await expectLater(
        () => client.from('items').select(),
        throwsA(isA<PostgrestException>()),
      );
      expect(requestCount, 1);
    });

    test('sends a table query on another schema once', () async {
      await expectLater(
        () => client.schema('other').from('items').select(),
        throwsA(isA<PostgrestException>()),
      );
      expect(requestCount, 1);
    });
  });

  test('retryCount limits the attempts of a table query', () async {
    client = clientWith(PostgrestClientOptions(retryCount: 0));
    await expectLater(
      () => client.from('items').select(),
      throwsA(isA<PostgrestException>()),
    );
    expect(requestCount, 1);
  });

  test('retryableStatusCodes decides whether a table query retries', () async {
    client = clientWith(
      PostgrestClientOptions(retryableStatusCodes: const {}),
    );
    await expectLater(
      () => client.from('items').select(),
      throwsA(isA<PostgrestException>()),
    );
    expect(requestCount, 1);
  });

  test('requestTimeout bounds a table query', () async {
    client = clientWith(
      const PostgrestClientOptions(
        retryEnabled: false,
        requestTimeout: Duration(milliseconds: 50),
      ),
      httpClient: _StalledClient(),
    );
    await expectLater(
      () => client.from('items').select(),
      throwsA(isA<TimeoutException>()),
    );
  });
}

class _StalledClient extends BaseClient {
  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    if (request case Abortable(:final abortTrigger?)) {
      await abortTrigger;
    }
    throw RequestAbortedException(request.url);
  }
}
