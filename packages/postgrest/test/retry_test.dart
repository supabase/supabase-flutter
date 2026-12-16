import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart';
import 'package:postgrest/postgrest.dart';
import 'package:supabase_common/supabase_common.dart' show runWithRetryJitter;
import 'package:supabase_test/internal.dart';
import 'package:test/test.dart';

typedef _ResponseFactory = Future<StreamedResponse> Function(BaseRequest);

_ResponseFactory _ok() =>
    (request) => Future.value(
      StreamedResponse(
        Stream.value(Uint8List.fromList('[]'.codeUnits)),
        200,
        request: request,
        headers: {'content-type': 'application/json'},
      ),
    );

_ResponseFactory _status(int code, {Map<String, String> headers = const {}}) =>
    (request) => Future.value(
      StreamedResponse(
        Stream.value(
          Uint8List.fromList('{"message":"err","code":"$code"}'.codeUnits),
        ),
        code,
        request: request,
        headers: {'content-type': 'application/json', ...headers},
      ),
    );

_ResponseFactory _unreadable(
  int code, {
  Map<String, String> headers = const {},
}) =>
    (request) => Future.value(
      StreamedResponse(
        Stream.error(ClientException('Connection reset', request.url)),
        code,
        request: request,
        headers: headers,
      ),
    );

_ResponseFactory _networkError() =>
    (_) => Future.error(
      const SocketException('Connection refused'),
      StackTrace.current,
    );

class _MockRetryClient extends BaseClient {
  _MockRetryClient(
    this._responses, {
    Duration Function(int index)? responseLatency,
  }) : _responseLatency =
           responseLatency ?? ((_) => const Duration(milliseconds: 200));
  final List<_ResponseFactory> _responses;
  final Duration Function(int index) _responseLatency;
  final List<BaseRequest> requests = [];

  int get callCount => requests.length;

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    final index = requests.length;
    requests.add(request);
    if (index >= _responses.length) {
      throw StateError(
        'Unexpected call #${index + 1}, only ${_responses.length} configured',
      );
    }

    return await Future.any([
      stallUntilAborted(request),
      Future.delayed(
        _responseLatency(index),
      ).then((_) => _responses[index](request)),
    ]);
  }
}

PostgrestClient _buildClient(_MockRetryClient mock, {bool autoRetry = true}) {
  return PostgrestClient(
    'http://localhost:3000',
    httpClient: mock,
    autoRetry: autoRetry,
  );
}

/// Runs [body] with retries that wait no backoff.
Future<void> _withoutBackoff(Future<void> Function() body) =>
    runWithRetryJitter(0, body);

void main() {
  group('retry logic', () {
    test(
      'GET retries on 520 then succeeds, X-Retry-Count increments',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_status(520), _status(520), _ok()]);
        final client = _buildClient(mock);

        final result = await client.from('users').select();

        expect(result, isEmpty);
        expect(mock.callCount, 3);
        // Initial attempt: no header
        expect(mock.requests[0].headers['x-retry-count'], isNull);
        // First retry: X-Retry-Count: 1
        expect(mock.requests[1].headers['x-retry-count'], '1');
        // Second retry: X-Retry-Count: 2
        expect(mock.requests[2].headers['x-retry-count'], '2');
      }),
    );

    test(
      'HEAD retries on 520 then succeeds',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([
          _status(520),
          (request) => Future.value(
            StreamedResponse(
              Stream.empty(),
              200,
              request: request,
              headers: {'content-range': '*/4'},
            ),
          ),
        ]);
        final client = _buildClient(mock);

        final count = await client.from('users').count();

        expect(count, 4);
        expect(mock.callCount, 2);
        expect(mock.requests[1].headers['x-retry-count'], '1');
      }),
    );

    test(
      'POST does not retry on 520',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_status(520)]);
        final client = _buildClient(mock);

        await expectLater(
          () => client.from('users').insert({'name': 'foo'}),
          throwsA(isA<PostgrestApiException>()),
        );
        expect(mock.callCount, 1);
      }),
    );

    test(
      'GET retries on 503 then succeeds',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_status(503), _ok()]);
        final client = _buildClient(mock);

        final result = await client.from('users').select();

        expect(result, isEmpty);
        expect(mock.callCount, 2);
        expect(mock.requests[0].headers['x-retry-count'], isNull);
        expect(mock.requests[1].headers['x-retry-count'], '1');
      }),
    );

    test(
      'GET does not retry on non-520 error (e.g., 400)',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_status(400)]);
        final client = _buildClient(mock);

        await expectLater(
          () => client.from('users').select(),
          throwsA(isA<PostgrestApiException>()),
        );
        expect(mock.callCount, 1);
      }),
    );

    test(
      'GET does not retry on 500',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_status(500)]);
        final client = _buildClient(mock);

        await expectLater(
          () => client.from('users').select(),
          throwsA(isA<PostgrestApiException>()),
        );
        expect(mock.callCount, 1);
      }),
    );

    test(
      'GET retries on network error (SocketException)',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_networkError(), _ok()]);
        final client = _buildClient(mock);

        final result = await client.from('users').select();

        expect(result, isEmpty);
        expect(mock.callCount, 2);
        expect(mock.requests[1].headers['x-retry-count'], '1');
      }),
    );

    test(
      'POST does not retry on network error',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_networkError()]);
        final client = _buildClient(mock);

        await expectLater(
          () => client.from('users').insert({'name': 'foo'}),
          throwsA(
            isA<PostgrestTransportException>().having(
              (error) => error.cause,
              'cause',
              isA<SocketException>(),
            ),
          ),
        );
        expect(mock.callCount, 1);
      }),
    );

    test(
      'exhausts all 3 retries (4 total calls) then throws on 520',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([
          _status(520),
          _status(520),
          _status(520),
          _status(520),
        ]);
        final client = _buildClient(mock);

        await expectLater(
          () => client.from('users').select(),
          throwsA(isA<PostgrestApiException>()),
        );
        expect(mock.callCount, 4);
      }),
    );

    test(
      'GET retries a 503 whose body fails to arrive',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient(
          [_unreadable(503), _ok()],
          responseLatency: (_) => Duration.zero,
        );
        final client = _buildClient(mock);

        final result = await client
            .from('users')
            .select()
            .timeout(const Duration(seconds: 5));

        expect(result, isEmpty);
        expect(mock.callCount, 2);
        expect(mock.requests[1].headers['x-retry-count'], '1');
      }),
    );

    test(
      'a 520 whose body fails to arrive on the last attempt keeps its '
      'status',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient(
          List.filled(4, _unreadable(520)),
          responseLatency: (_) => Duration.zero,
        );
        final client = _buildClient(mock);

        await expectLater(
          () => client.from('users').select(),
          throwsA(
            isA<PostgrestApiException>()
                .having((error) => error.statusCode, 'statusCode', 520)
                .having(
                  (error) => error.details,
                  'details',
                  isA<ClientException>(),
                ),
          ),
        );
        expect(mock.callCount, 4);
      }),
    );

    test(
      '.retry(enabled: false) disables retry per-request',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_status(520)]);
        final client = _buildClient(mock);

        await expectLater(
          () => client.from('users').select().retry(enabled: false),
          throwsA(isA<PostgrestApiException>()),
        );
        expect(mock.callCount, 1);
      }),
    );

    test(
      'autoRetry: false disables retry for the client',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_status(520)]);
        final client = _buildClient(mock, autoRetry: false);

        await expectLater(
          () => client.from('users').select(),
          throwsA(isA<PostgrestApiException>()),
        );
        expect(mock.callCount, 1);
      }),
    );

    test(
      '.retry(enabled: true) re-enables retry when client-level is false',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_status(520), _ok()]);
        final client = _buildClient(mock, autoRetry: false);

        final result = await client.from('users').select().retry(enabled: true);

        expect(result, isEmpty);
        expect(mock.callCount, 2);
      }),
    );

    test(
      'GET exhausts retries on repeated network errors then rethrows',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([
          _networkError(),
          _networkError(),
          _networkError(),
          _networkError(),
        ]);
        final client = _buildClient(mock);

        await expectLater(
          () => client.from('users').select(),
          throwsA(
            isA<PostgrestTransportException>().having(
              (error) => error.cause,
              'cause',
              isA<SocketException>(),
            ),
          ),
        );
        expect(mock.callCount, 4);
      }),
    );

    test(
      'GET retries on 520 but aborts before exhausting all retries',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_status(520), _status(520), _ok()]);
        final client = _buildClient(mock);

        final completer = Completer<void>();
        // Abort after the first retry
        Timer(Duration(milliseconds: 300), () => completer.complete());

        await expectLater(
          () => client
              .from('users')
              .select()
              .retry(enabled: true)
              .abortSignal(completer.future),
          throwsA(isA<RequestAbortedException>()),
        );

        // Verify that only 1 retry was made before abort
        // (not all 3 retries exhausted)
        expect(mock.callCount, 2);
      }),
    );
  });

  group('retry backoff', () {
    test('the n-th retry waits up to 1 s times 2^(n - 1)', () async {
      final mock = _MockRetryClient(
        [_status(520), _status(520), _ok()],
        responseLatency: (_) => Duration.zero,
      );
      final client = _buildClient(mock);

      final stopwatch = Stopwatch()..start();
      await runWithRetryJitter(0.1, () => client.from('users').select());
      stopwatch.stop();

      expect(mock.callCount, 3);
      // 10% of 1 s before the first retry and of 2 s before the second.
      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(300));
      expect(stopwatch.elapsedMilliseconds, lessThan(1000));
    });

    test(
      'a Retry-After header replaces the backoff',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient(
          [
            _status(503, headers: {'retry-after': '1'}),
            _ok(),
          ],
          responseLatency: (_) => Duration.zero,
        );
        final client = _buildClient(mock);

        final stopwatch = Stopwatch()..start();
        final result = await client.from('users').select();
        stopwatch.stop();

        expect(result, isEmpty);
        expect(mock.callCount, 2);
        expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(1000));
      }),
    );

    test(
      'a Retry-After over 30 seconds is not retried',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient(
          [
            _status(503, headers: {'retry-after': '31'}),
            _ok(),
          ],
          responseLatency: (_) => Duration.zero,
        );
        final client = _buildClient(mock);

        await expectLater(
          () => client.from('users').select(),
          throwsA(
            isA<PostgrestApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              503,
            ),
          ),
        );
        expect(mock.callCount, 1);
      }),
    );

    test('an abort during the backoff ends the request at once', () async {
      final mock = _MockRetryClient(
        [_status(520), _ok()],
        responseLatency: (_) => Duration.zero,
      );
      final client = _buildClient(mock);
      final abort = Completer<void>();
      Timer(const Duration(milliseconds: 50), abort.complete);

      await expectLater(
        () => runWithRetryJitter(
          1,
          () => client
              .from('users')
              .select()
              .abortSignal(abort.future)
              .timeout(const Duration(milliseconds: 500)),
        ),
        throwsA(isA<RequestAbortedException>()),
      );
      expect(mock.callCount, 1);
    });

    test('retries are on by default', () {
      expect(PostgrestClient('http://localhost:3000').autoRetry, isTrue);
    });

    test('the retried status codes are 503 and 520', () {
      expect(PostgrestClient.retryableStatusCodes, {503, 520});
    });
  });

  group('retry config propagation through builder chain', () {
    test(
      'count() keeps retrying the request',
      () => _withoutBackoff(() async {
        _ResponseFactory okWithCount() =>
            (req) => Future.value(
              StreamedResponse(
                Stream.value(Uint8List.fromList('[]'.codeUnits)),
                200,
                request: req,
                headers: {
                  'content-type': 'application/json',
                  'content-range': '0-0/0',
                },
              ),
            );
        final mock = _MockRetryClient([
          _status(520),
          _status(520),
          okWithCount(),
        ]);
        final client = _buildClient(mock);

        await client.from('users').select().count(CountOption.exact);

        expect(mock.callCount, 3);
      }),
    );
  });

  group('request timeout', () {
    test(
      'a timed-out attempt is retried, not hard-stopped',
      () => _withoutBackoff(() async {
        // Every attempt takes 200ms while the timeout is 50ms, so each attempt
        // times out and is retried until the retries are exhausted.
        final mock = _MockRetryClient(List.filled(4, _ok()));
        final client = PostgrestClient(
          'http://localhost:3000',
          httpClient: mock,
          requestTimeout: const Duration(milliseconds: 50),
        );

        await expectLater(
          () => client.from('users').select(),
          throwsA(
            isA<PostgrestTransportException>().having(
              (error) => error.cause,
              'cause',
              isA<TimeoutException>(),
            ),
          ),
        );
        // Initial attempt plus 3 retries, so the timeout did not stop retrying.
        expect(mock.callCount, 4);
      }),
    );

    test(
      'retries recover once an attempt completes within the timeout',
      () => _withoutBackoff(() async {
        // First attempt is slower than the timeout, the second is fast.
        final mock = _MockRetryClient(
          [_ok(), _ok()],
          responseLatency: (index) =>
              index == 0 ? const Duration(milliseconds: 300) : Duration.zero,
        );
        final client = PostgrestClient(
          'http://localhost:3000',
          httpClient: mock,
          requestTimeout: const Duration(milliseconds: 100),
        );

        final result = await client.from('users').select();

        expect(result, isEmpty);
        expect(mock.callCount, 2);
      }),
    );

    test(
      'does not time out a request that completes in time',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_ok()]);
        final client = PostgrestClient(
          'http://localhost:3000',
          httpClient: mock,
          requestTimeout: const Duration(seconds: 5),
        );

        final result = await client.from('users').select();

        expect(result, isEmpty);
        expect(mock.callCount, 1);
      }),
    );

    test(
      'does not cut short a response body that keeps arriving',
      () => _withoutBackoff(() async {
        // The body takes 400ms in total, far beyond the timeout, but a chunk
        // arrives every 40ms, so the attempt keeps making progress.
        Stream<List<int>> body() async* {
          yield '['.codeUnits;
          for (var index = 0; index < 10; index++) {
            await Future<void>.delayed(const Duration(milliseconds: 40));
            yield '${index == 0 ? '' : ','}{"id":$index}'.codeUnits;
          }
          yield ']'.codeUnits;
        }

        final mock = _MockRetryClient(
          [
            (request) => Future.value(
              StreamedResponse(
                body(),
                200,
                request: request,
                headers: {'content-type': 'application/json'},
              ),
            ),
          ],
          responseLatency: (_) => Duration.zero,
        );
        final client = PostgrestClient(
          'http://localhost:3000',
          httpClient: mock,
          requestTimeout: const Duration(milliseconds: 100),
        );

        final result = await client.from('users').select();

        expect(result, List.generate(10, (index) => {'id': index}));
        expect(mock.callCount, 1);
      }),
    );

    test(
      'times out a response body that stops arriving',
      () => _withoutBackoff(() async {
        final body = StreamController<List<int>>();
        addTearDown(body.close);
        final mock = _MockRetryClient(
          [
            (request) => Future.value(
              StreamedResponse(
                body.stream,
                200,
                request: request,
                headers: {'content-type': 'application/json'},
              ),
            ),
          ],
          responseLatency: (_) => Duration.zero,
        );
        final client = PostgrestClient(
          'http://localhost:3000',
          httpClient: mock,
          autoRetry: false,
          requestTimeout: const Duration(milliseconds: 50),
        );
        body.add('[1'.codeUnits);

        await expectLater(
          () => client.from('users').select(),
          throwsA(
            isA<PostgrestTransportException>().having(
              (error) => error.cause,
              'cause',
              isA<TimeoutException>(),
            ),
          ),
        );
      }),
    );

    test(
      'retries an error response whose body stops arriving',
      () => _withoutBackoff(() async {
        final body = StreamController<List<int>>();
        addTearDown(body.close);
        final mock = _MockRetryClient(
          [
            (request) => Future.value(
              StreamedResponse(
                body.stream,
                503,
                request: request,
                headers: {'content-type': 'application/json'},
              ),
            ),
            _ok(),
          ],
          responseLatency: (_) => Duration.zero,
        );
        final client = PostgrestClient(
          'http://localhost:3000',
          httpClient: mock,
          requestTimeout: const Duration(milliseconds: 50),
        );

        final result = await client.from('users').select();

        expect(result, isEmpty);
        expect(mock.callCount, 2);
      }),
    );

    test(
      '.requestTimeout() overrides the timeout per request',
      () => _withoutBackoff(() async {
        // The client has no timeout, but the per-request override adds one that
        // is shorter than every attempt, so each attempt times out and is
        // retried.
        final mock = _MockRetryClient(List.filled(4, _ok()));
        final client = PostgrestClient(
          'http://localhost:3000',
          httpClient: mock,
        );

        await expectLater(
          () => client
              .from('users')
              .select()
              .requestTimeout(const Duration(milliseconds: 50)),
          throwsA(
            isA<PostgrestTransportException>().having(
              (error) => error.cause,
              'cause',
              isA<TimeoutException>(),
            ),
          ),
        );
        // Initial attempt plus 3 retries.
        expect(mock.callCount, 4);
      }),
    );

    test(
      '.requestTimeout() before the table operation applies to it',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_ok()]);
        final client = PostgrestClient(
          'http://localhost:3000',
          httpClient: mock,
          autoRetry: false,
        );

        await expectLater(
          () => client
              .from('users')
              .requestTimeout(const Duration(milliseconds: 50))
              .select()
              .eq('username', 'supabot'),
          throwsA(
            isA<PostgrestTransportException>().having(
              (error) => error.cause,
              'cause',
              isA<TimeoutException>(),
            ),
          ),
        );
        expect(mock.callCount, 1);
      }),
    );

    test(
      '.requestTimeout() keeps its place in the filter chain',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_ok()]);
        final client = PostgrestClient(
          'http://localhost:3000',
          httpClient: mock,
          autoRetry: false,
        );

        await expectLater(
          () => client
              .from('users')
              .select()
              .requestTimeout(const Duration(milliseconds: 50))
              .eq('username', 'supabot')
              .limit(1),
          throwsA(
            isA<PostgrestTransportException>().having(
              (error) => error.cause,
              'cause',
              isA<TimeoutException>(),
            ),
          ),
        );
        expect(mock.callCount, 1);
      }),
    );

    test(
      'a manual abortSignal stops retrying immediately',
      () => _withoutBackoff(() async {
        final mock = _MockRetryClient([_status(520), _status(520), _ok()]);
        final client = PostgrestClient(
          'http://localhost:3000',
          httpClient: mock,
          requestTimeout: const Duration(seconds: 5),
        );

        final abort = Completer<void>();
        // Abort during the second attempt.
        Timer(const Duration(milliseconds: 300), abort.complete);

        await expectLater(
          () => client.from('users').select().abortSignal(abort.future),
          throwsA(isA<RequestAbortedException>()),
        );
        // Stopped mid-operation instead of exhausting all retries.
        expect(mock.callCount, 2);
      }),
    );
  });
}
