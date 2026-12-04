import 'dart:convert';

import 'package:http/http.dart'
    show ClientException, RequestAbortedException, StreamedResponse;
import 'package:http/testing.dart';
import 'package:postgrest/postgrest.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

const _requestIdHeaders = {'sb-request-id': 'request-1'};
const _traceId = '4bf92f3577b34da6a3ce929d0e0e4736';
const _traceHeaders = {'traceparent': '00-$_traceId-00f067aa0ba902b7-00'};

final _withoutQuery = allOf(
  contains('http://localhost:3000/users'),
  isNot(contains('alice')),
);

PostgrestClient _buildClient(MockSupabaseHttpClient httpClient) =>
    PostgrestClient('http://localhost:3000', httpClient: httpClient);

void main() {
  group('PostgrestApiException', () {
    test('toString and toJson list every field', () {
      const exception = PostgrestApiException(
        message: 'boom',
        statusCode: 400,
        errorCode: 'PGRST100',
        requestId: 'request-1',
        traceId: _traceId,
        details: 'unexpected token',
        hint: 'check the filter',
      );

      expect(
        exception.toString(),
        'PostgrestApiException(message: boom, statusCode: 400, '
        'errorCode: PGRST100, requestId: request-1, traceId: $_traceId, '
        'details: unexpected token, hint: check the filter)',
      );
      expect(exception.toJson(), {
        'message': 'boom',
        'code': 'PGRST100',
        'details': 'unexpected token',
        'hint': 'check the filter',
        'statusCode': 400,
        'requestId': 'request-1',
        'traceId': _traceId,
        'headers': {},
        'body': null,
      });
    });

    test('toJson round-trips through fromJson', () {
      const exception = PostgrestApiException(
        message: 'duplicate key value violates unique constraint',
        statusCode: 409,
        errorCode: '23505',
        requestId: 'request-1',
        traceId: _traceId,
        headers: {'content-type': 'application/json'},
        body: '{"code":"23505"}',
        details: {'key': 'id'},
        hint: 'use upsert',
      );
      final json =
          jsonDecode(jsonEncode(exception.toJson())) as Map<String, dynamic>;

      final copy = PostgrestApiException.fromJson(
        json,
        statusCode: json['statusCode'] as int,
        requestId: json['requestId'] as String?,
        traceId: json['traceId'] as String?,
        headers: (json['headers'] as Map).cast(),
        body: json['body'] as String?,
      );

      expect(copy.toJson(), exception.toJson());
    });

    test('toJson writes details that are not JSON as loggable text', () {
      final exception = PostgrestApiException(
        message: 'Failed to read the response',
        statusCode: 500,
        details: const FormatException('read https://user:pass@example.com'),
      );

      final json = exception.toJson();

      expect(() => jsonEncode(json), returnsNormally);
      expect(json['details'], isA<String>());
      expect(json['details'], isNot(contains('pass')));
    });

    test('toJson writes nested details that are not JSON as text', () {
      final exception = PostgrestApiException(
        message: 'boom',
        statusCode: 500,
        details: {
          'causes': [const FormatException('bad')],
        },
      );

      expect(exception.toJson()['details'], {
        'causes': ['FormatException: bad'],
      });
    });

    test('toJson redacts credential headers', () {
      const exception = PostgrestApiException(
        message: 'boom',
        statusCode: 401,
        headers: {'set-cookie': 'session=secret', 'content-type': 'text/plain'},
      );

      expect(exception.toJson()['headers'], {
        'set-cookie': '<redacted>',
        'content-type': 'text/plain',
      });
    });

    test('toString keeps a URL in the details PostgREST reported', () {
      const exception = PostgrestApiException(
        message: 'boom',
        statusCode: 500,
        details: 'request to https://example.com/hook?id=5 failed',
      );

      expect(exception.toString(), contains('https://example.com/hook?id=5'));
    });

    test('fromJson keeps the request id alongside the body fields', () {
      final exception = PostgrestApiException.fromJson(
        {'message': 'boom', 'code': 'PGRST100'},
        statusCode: 400,
        requestId: 'request-1',
      );

      expect(exception.errorCode, 'PGRST100');
      expect(exception.requestId, 'request-1');
    });
  });

  group('response context', () {
    test('an error response carries its headers and body', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()..stub(
          {'message': 'boom', 'code': 'PGRST100'},
          statusCode: 400,
          headers: _requestIdHeaders,
        ),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestApiException>()
              .having(
                (error) => error.headers['sb-request-id'],
                'request id header',
                'request-1',
              )
              .having(
                (error) => error.body,
                'body',
                '{"message":"boom","code":"PGRST100"}',
              ),
        ),
      );
    });

    test('a non-JSON error response keeps the raw body', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()
          ..stubText('<html>502 Bad Gateway</html>', statusCode: 502),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestApiException>().having(
            (error) => error.body,
            'body',
            '<html>502 Bad Gateway</html>',
          ),
        ),
      );
    });

    test('an exception built by hand has no headers or body', () {
      const exception = PostgrestApiException(message: 'boom', statusCode: 400);

      expect(exception.headers, isEmpty);
      expect(exception.body, isNull);
    });
  });

  group('PostgrestTransportException', () {
    test('wraps a request that got no response', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()..stubError(ClientException('Offline')),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestTransportException>()
              .having((error) => error.cause, 'cause', isA<ClientException>())
              .having((error) => error.message, 'message', contains('Offline')),
        ),
      );
    });

    test('keeps the request query out of its text', () async {
      final client = PostgrestClient(
        'http://localhost:3000',
        httpClient: MockSupabaseHttpClient()
          ..stubHandler(
            (request) =>
                throw ClientException('Connection refused', request.url),
          ),
        retryOptions: const SupabaseRetryOptions(enabled: false),
      );

      await expectLater(
        () => client.from('users').select().eq('email', 'alice@example.com'),
        throwsA(
          isA<PostgrestTransportException>()
              .having((error) => error.message, 'message', _withoutQuery)
              .having((error) => '$error', 'toString', _withoutQuery),
        ),
      );
    });

    test('passes an exception the HTTP client classified through', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()
          ..stubError(const PostgrestException('session expired')),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          allOf(
            isA<PostgrestException>().having(
              (error) => error.message,
              'message',
              'session expired',
            ),
            isNot(isA<PostgrestTransportException>()),
          ),
        ),
      );
    });

    test('is a PostgrestException and a SupabaseTransportException', () {
      const SupabaseException exception = PostgrestTransportException(
        'offline',
      );

      expect(exception, isA<PostgrestException>());
      expect(exception, isA<SupabaseTransportException>());
      expect(exception, isNot(isA<SupabaseApiException>()));
      expect(
        exception.toString(),
        'PostgrestTransportException(message: offline, errorCode: null, '
        'requestId: null, traceId: null, cause: null)',
      );
    });

    test('a body that fails to arrive on a success status is wrapped', () {
      final client = PostgrestClient(
        'http://localhost:3000',
        httpClient: MockClient.streaming(
          (request, bodyStream) async => StreamedResponse(
            Stream.error(ClientException('Connection reset', request.url)),
            200,
            request: request,
          ),
        ),
        retryOptions: const SupabaseRetryOptions(enabled: false),
      );

      return expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestTransportException>().having(
            (error) => error.cause,
            'cause',
            isA<ClientException>(),
          ),
        ),
      );
    });

    test('a body that fails to arrive on an error status keeps it', () {
      final client = PostgrestClient(
        'http://localhost:3000',
        httpClient: MockClient.streaming(
          (request, bodyStream) async => StreamedResponse(
            Stream.error(ClientException('Connection reset', request.url)),
            401,
            request: request,
            headers: {'sb-request-id': 'request-1'},
          ),
        ),
        retryOptions: const SupabaseRetryOptions(enabled: false),
      );

      return expectLater(
        () => client.from('users').select().eq('email', 'alice@example.com'),
        throwsA(
          isA<PostgrestApiException>()
              .having((error) => error.statusCode, 'statusCode', 401)
              .having((error) => error.requestId, 'requestId', 'request-1')
              .having((error) => error.body, 'body', isNull)
              .having(
                (error) => error.details,
                'details',
                isA<ClientException>(),
              )
              .having((error) => error.message, 'message', _withoutQuery)
              .having((error) => '$error', 'toString', _withoutQuery),
        ),
      );
    });

    test('an abort is not wrapped', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()..stubError(RequestAbortedException()),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(isA<RequestAbortedException>()),
      );
    });
  });

  group('request id', () {
    test('is read from the response of a JSON error body', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()..stub(
          {'message': 'boom', 'code': 'PGRST100'},
          statusCode: 400,
          headers: _requestIdHeaders,
        ),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestApiException>()
              .having((e) => e.errorCode, 'errorCode', 'PGRST100')
              .having((e) => e.requestId, 'requestId', 'request-1'),
        ),
      );
    });

    test('is read from the response of a non-JSON error body', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()..stubText(
          '<html>502 Bad Gateway</html>',
          statusCode: 502,
          headers: _requestIdHeaders,
        ),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestApiException>()
              .having((e) => e.statusCode, 'statusCode', 502)
              .having((e) => e.requestId, 'requestId', 'request-1'),
        ),
      );
    });

    test('is read from the response of a HEAD error', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()
          ..stub(null, statusCode: 400, headers: _requestIdHeaders),
      );

      await expectLater(
        () => client.from('users').count(),
        throwsA(
          isA<PostgrestApiException>()
              .having((e) => e.requestId, 'requestId', 'request-1')
              .having(
                (e) => e.details,
                'details',
                'Error in Postgrest response for method HEAD',
              ),
        ),
      );
    });

    test('is read from a success response that is not JSON', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()..stubText(
          '<html>maintenance</html>',
          statusCode: 200,
          headers: _requestIdHeaders,
        ),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestApiException>()
              .having((e) => e.statusCode, 'statusCode', 200)
              .having((e) => e.requestId, 'requestId', 'request-1'),
        ),
      );
    });

    test('is read from the response maybeSingle rejects', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()..stub(
          [
            {'id': 1},
            {'id': 2},
          ],
          headers: _requestIdHeaders,
        ),
      );

      await expectLater(
        () => client.from('users').select().maybeSingle(),
        throwsA(
          isA<PostgrestApiException>()
              .having((e) => e.errorCode, 'errorCode', 'PGRST116')
              .having((e) => e.requestId, 'requestId', 'request-1'),
        ),
      );
    });

    test('is null when the response carries none', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()
          ..stub({'message': 'boom', 'code': 'PGRST100'}, statusCode: 400),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestApiException>().having(
            (e) => e.requestId,
            'requestId',
            isNull,
          ),
        ),
      );
    });
  });

  group('trace id', () {
    test('is read from the request of an error response', () async {
      final client = PostgrestClient(
        'http://localhost:3000',
        headers: _traceHeaders,
        httpClient: MockSupabaseHttpClient()
          ..stub({'message': 'boom'}, statusCode: 400),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestApiException>().having(
            (error) => error.traceId,
            'traceId',
            _traceId,
          ),
        ),
      );
    });

    test('is read from the request that got no response', () async {
      final client = PostgrestClient(
        'http://localhost:3000',
        headers: _traceHeaders,
        httpClient: MockSupabaseHttpClient()
          ..stubError(ClientException('Offline')),
        retryOptions: const SupabaseRetryOptions(enabled: false),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestTransportException>().having(
            (error) => error.traceId,
            'traceId',
            _traceId,
          ),
        ),
      );
    });

    test('is null when the request carried no traceparent', () async {
      final client = _buildClient(
        MockSupabaseHttpClient()..stub({'message': 'boom'}, statusCode: 400),
      );

      await expectLater(
        () => client.from('users').select(),
        throwsA(
          isA<PostgrestApiException>().having(
            (error) => error.traceId,
            'traceId',
            isNull,
          ),
        ),
      );
    });
  });
}
