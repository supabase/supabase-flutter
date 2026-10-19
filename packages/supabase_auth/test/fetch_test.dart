import 'dart:async';

import 'package:supabase_auth/supabase_auth.dart';
import 'package:supabase_auth/src/auth_constants.dart';
import 'package:supabase_auth/src/fetch.dart';
import 'package:supabase_auth/src/types/fetch_options.dart';
import 'package:http/http.dart';
import 'package:supabase_common/supabase_common.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

const String _mockUrl = 'http://localhost';
void main() {
  group('AuthFetch', () {
    test('reads the error code without an API version header', () async {
      final client = MockSupabaseHttpClient()
        ..stub(
          {
            'code': 'weak_password',
            'message': 'error_message',
            'weak_password': {
              'reasons': ['characters'],
            },
          },
          statusCode: 400,
        );
      await _testFetchRequest(client);
    });

    test('ignores the legacy error_code field', () async {
      final client = MockSupabaseHttpClient()
        ..stub(
          {
            'code': 400,
            'msg': 'error_message',
            'error_code': 'weak_password',
          },
          statusCode: 400,
        );
      await _expectUncodedApiException(client);
    });

    test('ignores a weak_password payload without an error code', () async {
      final client = MockSupabaseHttpClient()
        ..stub(
          {
            'msg': 'error_message',
            'weak_password': {
              'reasons': ['characters'],
            },
          },
          statusCode: 400,
        );
      await _expectUncodedApiException(client);
    });

    test('with API version 2024-01-01 and error code', () async {
      final client = MockSupabaseHttpClient()
        ..stub(
          {
            'code': 'weak_password',
            'message': 'error_message',
            'weak_password': {
              'reasons': ['characters'],
            },
          },
          headers: {
            AuthConstants.apiVersionHeaderName: '2024-01-01',
          },
          statusCode: 400,
        );
      await _testFetchRequest(client);
    });
  });

  group('AuthFetch request timeout', () {
    test('cancels a request that makes no progress', () async {
      final client = MockSupabaseHttpClient()..stubStall();

      await expectLater(
        AuthFetch(
          client,
          const Duration(milliseconds: 50),
        ).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthRetryableFetchException>().having(
            (error) => error.cause,
            'cause',
            isA<TimeoutException>(),
          ),
        ),
      );
    });

    test('reaches every request of the auth client', () async {
      final client = MockSupabaseHttpClient()..stubStall();
      final auth = AuthClient(
        url: _mockUrl,
        httpClient: client,
        autoRefreshToken: false,
        asyncStorage: MemoryAuthAsyncStorage(),
        requestTimeout: const Duration(milliseconds: 50),
      );
      addTearDown(auth.dispose);

      await expectLater(
        auth.signInWithPassword(email: 'a@b.c', password: 'secret'),
        throwsA(isA<AuthRetryableFetchException>()),
      );
      await expectLater(
        auth.admin.listUsers(),
        throwsA(isA<AuthRetryableFetchException>()),
      );
    });
  });

  group('AuthFetch transport failure', () {
    test('keeps the request query out of its text', () async {
      final client = MockSupabaseHttpClient()
        ..stubHandler(
          (request) => throw ClientException('Connection refused', request.url),
        );
      final withoutQuery = allOf(
        contains('$_mockUrl/admin/users'),
        isNot(contains('alice')),
      );

      await expectLater(
        AuthFetch(client).request(
          '$_mockUrl/admin/users',
          HttpMethod.get,
          options: AuthRequestOptions(
            headers: const {},
            query: const {'email': 'alice@example.com'},
          ),
        ),
        throwsA(
          isA<AuthRetryableFetchException>()
              .having((error) => error.message, 'message', withoutQuery)
              .having((error) => '$error', 'toString', withoutQuery),
        ),
      );
    });
  });

  group('AuthFetch API version header', () {
    test('sends the supported API version', () async {
      final client = MockSupabaseHttpClient()..stub({});

      await AuthFetch(client).request(_mockUrl, HttpMethod.get);

      expect(
        client.requests.last.headers[AuthConstants.apiVersionHeaderName],
        AuthConstants.apiVersion,
      );
    });

    test('overrides a caller supplied API version', () async {
      final client = MockSupabaseHttpClient()..stub({});

      await AuthFetch(client).request(
        _mockUrl,
        HttpMethod.get,
        options: AuthRequestOptions(
          headers: {AuthConstants.apiVersionHeaderName: '2023-01-01'},
        ),
      );

      expect(
        client.requests.last.headers[AuthConstants.apiVersionHeaderName],
        AuthConstants.apiVersion,
      );
    });
  });

  group('AuthFetch server errors', () {
    test('preserves the server sent message on a JSON 5xx body', () async {
      final client = MockSupabaseHttpClient()
        ..stub(
          {
            'code': 'unexpected_failure',
            'message': 'Error sending confirmation email',
          },
          headers: {
            AuthConstants.apiVersionHeaderName: '2024-01-01',
          },
          statusCode: 500,
        );

      await _expectRetryableFetch(
        client,
        message: 'Error sending confirmation email',
        statusCode: 500,
      );
    });

    test(
      'preserves the server sent message on a JSON 5xx body without an API '
      'version',
      () async {
        final client = MockSupabaseHttpClient()
          ..stub(
            {
              'code': 500,
              'error_code': 'unexpected_failure',
              'msg': 'Error sending confirmation email',
            },
            statusCode: 500,
          );

        await _expectRetryableFetch(
          client,
          message: 'Error sending confirmation email',
          statusCode: 500,
        );
      },
    );

    test('falls back to the reason phrase on a non-JSON 5xx body', () async {
      final client = MockSupabaseHttpClient()
        ..stubText(
          '<html><body><h1>502 Bad Gateway</h1></body></html>',
          statusCode: 502,
          reasonPhrase: 'Bad Gateway',
        );

      await _expectRetryableFetch(
        client,
        message: 'Bad Gateway',
        statusCode: 502,
      );
    });

    test(
      'falls back to the status code when there is no reason phrase',
      () async {
        final client = MockSupabaseHttpClient()
          ..stubText(
            '<html><body><h1>502 Bad Gateway</h1></body></html>',
            statusCode: 502,
          );

        await _expectRetryableFetch(
          client,
          message: 'HTTP 502',
          statusCode: 502,
        );
      },
    );

    test(
      'falls back to the status code when the reason phrase is empty',
      () async {
        final client = MockSupabaseHttpClient()
          ..stubText(
            '<html><body><h1>502 Bad Gateway</h1></body></html>',
            statusCode: 502,
            reasonPhrase: '',
          );

        await _expectRetryableFetch(
          client,
          message: 'HTTP 502',
          statusCode: 502,
        );
      },
    );

    test('falls back to the reason phrase on an empty 5xx body', () async {
      final client = MockSupabaseHttpClient()
        ..stubText(
          '',
          statusCode: 503,
          reasonPhrase: 'Service Unavailable',
        );

      await _expectRetryableFetch(
        client,
        message: 'Service Unavailable',
        statusCode: 503,
      );
    });

    test(
      'falls back to the status code on an empty 5xx body without a reason '
      'phrase',
      () async {
        final client = MockSupabaseHttpClient()..stubText('', statusCode: 503);

        await _expectRetryableFetch(
          client,
          message: 'HTTP 503',
          statusCode: 503,
        );
      },
    );

    test('throws an unknown exception on a non-JSON 4xx body', () async {
      final client = MockSupabaseHttpClient()
        ..stubText(
          '<html><body><h1>400 Bad Request</h1></body></html>',
          statusCode: 400,
          reasonPhrase: 'Bad Request',
        );

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(isA<AuthUnknownException>()),
      );
    });
  });

  group('AuthFetch trace id', () {
    const traceId = '4bf92f3577b34da6a3ce929d0e0e4736';
    final options = AuthRequestOptions(
      headers: {'traceparent': '00-$traceId-00f067aa0ba902b7-00'},
    );

    test('is carried on an api exception', () async {
      final client = MockSupabaseHttpClient()
        ..stub(
          {'code': 'bad_json', 'message': 'error_message'},
          statusCode: 400,
        );

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get, options: options),
        throwsA(
          isA<AuthApiException>()
              .having((exception) => exception.traceId, 'traceId', traceId)
              .having(
                (exception) => exception.toString(),
                'toString()',
                contains('traceId: $traceId'),
              ),
        ),
      );
    });

    test('is carried on a request that gets no response', () async {
      final client = MockSupabaseHttpClient()
        ..stubError(ClientException('Offline'));

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get, options: options),
        throwsA(
          isA<AuthRetryableFetchException>().having(
            (exception) => exception.traceId,
            'traceId',
            traceId,
          ),
        ),
      );
    });

    test('is null when the request carried no traceparent', () async {
      final client = MockSupabaseHttpClient()
        ..stub(
          {'code': 'bad_json', 'message': 'error_message'},
          statusCode: 400,
        );

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthApiException>().having(
            (exception) => exception.traceId,
            'traceId',
            isNull,
          ),
        ),
      );
    });
  });

  group('AuthFetch request id', () {
    const requestIdHeaders = {'sb-request-id': 'request-1'};

    test('is carried on an api exception', () async {
      final client = MockSupabaseHttpClient()
        ..stub(
          {'code': 'bad_json', 'message': 'error_message'},
          statusCode: 400,
          headers: requestIdHeaders,
        );

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthApiException>()
              .having((e) => e.requestId, 'requestId', 'request-1')
              .having(
                (e) => e.toString(),
                'toString()',
                contains('requestId: request-1'),
              ),
        ),
      );
    });

    test('is carried on a weak password exception', () async {
      final client = MockSupabaseHttpClient()
        ..stub(
          {
            'code': 'weak_password',
            'message': 'error_message',
            'weak_password': {
              'reasons': ['characters'],
            },
          },
          statusCode: 400,
          headers: requestIdHeaders,
        );

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthWeakPasswordException>().having(
            (e) => e.requestId,
            'requestId',
            'request-1',
          ),
        ),
      );
    });

    test('is carried on a retryable api exception', () async {
      final client = MockSupabaseHttpClient()
        ..stubText(
          '',
          statusCode: 503,
          reasonPhrase: 'Service Unavailable',
          headers: requestIdHeaders,
        );

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthRetryableApiException>().having(
            (e) => e.requestId,
            'requestId',
            'request-1',
          ),
        ),
      );
    });

    test(
      'a Retry-After header is carried on a retryable api exception',
      () async {
        final client = MockSupabaseHttpClient()
          ..stub(
            {'msg': 'unavailable'},
            statusCode: 503,
            headers: {'retry-after': '7'},
          );

        await expectLater(
          AuthFetch(client).request(_mockUrl, HttpMethod.get),
          throwsA(
            isA<AuthRetryableApiException>().having(
              (e) => e.retryAfter,
              'retryAfter',
              const Duration(seconds: 7),
            ),
          ),
        );
      },
    );

    test('is carried on an unknown exception', () async {
      final client = MockSupabaseHttpClient()
        ..stubText(
          '<html><body><h1>400 Bad Request</h1></body></html>',
          statusCode: 400,
          reasonPhrase: 'Bad Request',
          headers: requestIdHeaders,
        );

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthUnknownException>().having(
            (e) => e.requestId,
            'requestId',
            'request-1',
          ),
        ),
      );
    });

    test('is carried alongside the response headers and body', () async {
      final client = MockSupabaseHttpClient()
        ..stub(
          {'code': 'bad_json', 'message': 'error_message'},
          statusCode: 400,
          headers: requestIdHeaders,
        );

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthApiException>()
              .having((error) => error.requestId, 'requestId', 'request-1')
              .having(
                (error) => error.headers['sb-request-id'],
                'request id header',
                'request-1',
              )
              .having(
                (error) => error.body,
                'body',
                '{"code":"bad_json","message":"error_message"}',
              ),
        ),
      );
    });

    test('a retryable response keeps its headers and body', () async {
      final client = MockSupabaseHttpClient()
        ..stubText(
          '<html>502 Bad Gateway</html>',
          statusCode: 502,
          headers: requestIdHeaders,
        );

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthRetryableApiException>()
              .having((error) => error.statusCode, 'statusCode', 502)
              .having(
                (error) => error.body,
                'body',
                '<html>502 Bad Gateway</html>',
              )
              .having(
                (error) => error.headers['sb-request-id'],
                'request id header',
                'request-1',
              ),
        ),
      );
    });

    test('a request that gets no response carries its cause', () async {
      final client = MockSupabaseHttpClient()
        ..stubError(ClientException('Offline'));

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthRetryableFetchException>()
              .having((error) => error.cause, 'cause', isA<ClientException>())
              .having(
                (error) => error,
                'type',
                isA<SupabaseTransportException>(),
              )
              .having(
                (error) => error,
                'type',
                isNot(isA<SupabaseApiException>()),
              ),
        ),
      );
    });

    test('is carried when a success body fails to decode', () async {
      final client = MockSupabaseHttpClient()
        ..stubText(
          '<html>maintenance</html>',
          statusCode: 200,
          headers: requestIdHeaders,
        );

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthRetryableFetchException>()
              .having((e) => e.message, 'message', contains('FormatException'))
              .having((error) => error.cause, 'cause', isA<FormatException>())
              .having((e) => e.requestId, 'requestId', 'request-1'),
        ),
      );
    });

    test('is null when the response carries none', () async {
      final client = MockSupabaseHttpClient()
        ..stub({
          'code': 'bad_json',
          'message': 'error_message',
        }, statusCode: 400);

      await expectLater(
        AuthFetch(client).request(_mockUrl, HttpMethod.get),
        throwsA(
          isA<AuthApiException>().having(
            (e) => e.requestId,
            'requestId',
            isNull,
          ),
        ),
      );
    });
  });
}

Future<void> _expectRetryableFetch(
  Client client, {
  required String message,
  required int statusCode,
}) async {
  await expectLater(
    AuthFetch(client).request(_mockUrl, HttpMethod.get),
    throwsA(
      isA<AuthRetryableApiException>()
          .having((e) => e.message, 'message', message)
          .having((e) => e.statusCode, 'statusCode', statusCode),
    ),
  );
}

Future<void> _expectUncodedApiException(Client client) async {
  await expectLater(
    AuthFetch(client).request(_mockUrl, HttpMethod.get),
    throwsA(
      isA<AuthApiException>()
          .having((e) => e.errorCode, 'errorCode', isNull)
          .having((e) => e.message, 'message', 'error_message'),
    ),
  );
}

Future<void> _testFetchRequest(Client client) async {
  final AuthFetch fetch = AuthFetch(client);
  await expectLater(
    fetch.request(_mockUrl, HttpMethod.get),
    throwsA(
      isA<AuthWeakPasswordException>()
          .having((e) => e.errorCode, 'errorCode', 'weak_password')
          .having((e) => e.message, 'message', 'error_message')
          .having((e) => e.reasons, 'reasons', ['characters']),
    ),
  );
}
