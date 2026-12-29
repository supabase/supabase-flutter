import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart';
import 'package:supabase_functions/supabase_functions.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late MockSupabaseHttpClient httpClient;
  late FunctionsClient functions;

  setUp(() {
    httpClient = MockSupabaseHttpClient();
    functions = FunctionsClient(
      'http://localhost/functions/v1',
      {},
      httpClient: httpClient,
    );
    addTearDown(functions.dispose);
  });

  group('response headers', () {
    test('are exposed on a successful response', () async {
      httpClient.stub(
        {'ok': true},
        path: '/functions/v1/hello',
        headers: {'x-total-count': '42'},
      );

      final response = await functions.invoke('hello');

      expect(response.headers, containsPair('x-total-count', '42'));
      expect(response.headers['content-type'], contains('application/json'));
    });

    test('are exposed on a streamed response', () async {
      httpClient.stubText(
        'data: hello\n\n',
        path: '/functions/v1/events',
        contentType: 'text/event-stream',
        headers: {'x-stream-id': 'stream-1'},
      );

      final response = await functions.invoke('events');

      expect(response.data, isA<ByteStream>());
      expect(response.headers, containsPair('x-stream-id', 'stream-1'));
      await (response.data as ByteStream).drain<void>();
    });
  });

  group('FunctionsRegion', () {
    test('a custom region is sent as given', () async {
      httpClient.stubEdgeFunction('hello');

      await functions.invoke(
        'hello',
        region: const FunctionsRegion.custom('me-central-1'),
      );

      final request = httpClient.requests.single;
      expect(request.headers['x-region'], 'me-central-1');
      expect(request.queryParameters['forceFunctionRegion'], 'me-central-1');
    });

    test('a custom region equal to a constant is that constant', () {
      expect(
        const FunctionsRegion.custom('eu-west-1'),
        FunctionsRegion.euWest1,
      );
      expect(FunctionsRegion.usEast1.value, 'us-east-1');
    });

    test('values lists every constant once', () {
      expect(FunctionsRegion.values, contains(FunctionsRegion.any));
      expect(FunctionsRegion.values, contains(FunctionsRegion.saEast1));
      expect(
        FunctionsRegion.values.toSet(),
        hasLength(FunctionsRegion.values.length),
      );
    });

    test('any overrides the client region and sends no region', () async {
      httpClient.stubEdgeFunction('hello');
      final client = FunctionsClient(
        'http://localhost/functions/v1',
        {},
        httpClient: httpClient,
        region: FunctionsRegion.euWest1,
      );
      addTearDown(client.dispose);

      await client.invoke('hello', region: FunctionsRegion.any);

      final request = httpClient.requests.single;
      expect(request.headers.containsKey('x-region'), isFalse);
      expect(request.queryParameters, isEmpty);
    });
  });

  group('query parameters', () {
    test('non-string values are sent as strings', () async {
      httpClient.stubEdgeFunction('search');

      await functions.invoke(
        'search',
        queryParameters: {
          'page': 2,
          'ratio': 0.5,
          'active': true,
          'tags': ['a', 1],
          'missing': null,
        },
      );

      final url = httpClient.requests.single.url;
      expect(url.queryParametersAll, {
        'page': ['2'],
        'ratio': ['0.5'],
        'active': ['true'],
        'tags': ['a', '1'],
      });
    });

    test('a DateTime is sent in ISO 8601', () async {
      httpClient.stubEdgeFunction('search');

      await functions.invoke(
        'search',
        queryParameters: {'since': DateTime.utc(2026, 10, 22, 10)},
      );

      expect(httpClient.requests.single.queryParameters, {
        'since': '2026-10-22T10:00:00.000Z',
      });
    });

    test('a local DateTime is sent as the same instant in UTC', () async {
      httpClient.stubEdgeFunction('search');
      final since = DateTime(2026, 10, 22, 10);

      await functions.invoke('search', queryParameters: {'since': since});

      expect(httpClient.requests.single.queryParameters, {
        'since': since.toUtc().toIso8601String(),
      });
    });

    test('a local DateTime in a list is sent in UTC', () async {
      httpClient.stubEdgeFunction('search');
      final days = [DateTime(2026, 10, 22), DateTime(2026, 10, 23)];

      await functions.invoke('search', queryParameters: {'day': days});

      expect(httpClient.requests.single.url.queryParametersAll['day'], [
        for (final day in days) day.toUtc().toIso8601String(),
      ]);
    });

    test('a map typed Map<String, dynamic> is accepted', () async {
      httpClient.stubEdgeFunction('search');
      final Map<String, dynamic> parameters = {'page': 3};

      await functions.invoke('search', queryParameters: parameters);

      expect(httpClient.requests.single.queryParameters, {'page': '3'});
    });

    test('a query string in the function name is kept', () async {
      httpClient.stubEdgeFunction('search');

      await functions.invoke(
        'search?q=dart&tag=a&tag=b',
        queryParameters: {'page': 2, 'q': 'flutter'},
        region: FunctionsRegion.euWest1,
      );

      expect(httpClient.requests.single.url.queryParametersAll, {
        'q': ['flutter'],
        'tag': ['a', 'b'],
        'page': ['2'],
        'forceFunctionRegion': ['eu-west-1'],
      });
    });

    test(
      'a query string in the function name is kept with a client region',
      () async {
        httpClient.stubEdgeFunction('search');
        final client = FunctionsClient(
          'http://localhost/functions/v1',
          {},
          httpClient: httpClient,
          region: FunctionsRegion.usEast1,
        );
        addTearDown(client.dispose);

        await client.invoke('search?q=dart');

        expect(httpClient.requests.single.queryParameters, {
          'q': 'dart',
          'forceFunctionRegion': 'us-east-1',
        });
      },
    );
  });

  group('JSON request bodies', () {
    test('a DateTime is sent in ISO 8601', () async {
      httpClient.stubEdgeFunction('echo');

      await functions.invoke(
        'echo',
        body: {'at': DateTime.utc(2026, 10, 22, 8, 30)},
      );

      expect(httpClient.requests.single.jsonBody, {
        'at': '2026-10-22T08:30:00.000Z',
      });
    });

    test('a local DateTime in a nested list is sent in UTC', () async {
      httpClient.stubEdgeFunction('echo');
      final days = [DateTime(2026, 10, 22), DateTime(2026, 10, 23)];

      await functions.invoke(
        'echo',
        body: [
          {'days': days, 'name': 'trip'},
        ],
      );

      expect(httpClient.requests.single.jsonBody, [
        {
          'days': [for (final day in days) day.toUtc().toIso8601String()],
          'name': 'trip',
        },
      ]);
    });

    test('a container in the body twice is sent twice', () async {
      httpClient.stubEdgeFunction('echo');
      final at = {'at': DateTime.utc(2026, 10, 22, 8, 30)};

      await functions.invoke('echo', body: {'first': at, 'second': at});

      expect(httpClient.requests.single.jsonBody, {
        'first': {'at': '2026-10-22T08:30:00.000Z'},
        'second': {'at': '2026-10-22T08:30:00.000Z'},
      });
    });

    test('every element of a long list is sent in UTC', () async {
      httpClient.stubEdgeFunction('echo');
      final days = [
        for (var day = 0; day < 20000; day++)
          {'day': DateTime.utc(2026).add(Duration(days: day))},
      ];

      await functions.invoke('echo', body: days);

      expect(httpClient.requests.single.jsonBody, [
        for (final day in days) {'day': day['day']!.toIso8601String()},
      ]);
    });
  });

  group('function name', () {
    test('a subpath and a query string are kept', () async {
      httpClient.stub({}, path: '/functions/v1/api/users/1');

      await functions.invoke('api/users/1?expand=posts');

      final url = httpClient.requests.single.url;
      expect(url.pathSegments, ['functions', 'v1', 'api', 'users', '1']);
      expect(url.queryParameters, {'expand': 'posts'});
    });

    for (final name in [
      '',
      '?q=dart',
      '.',
      '..',
      '/../auth',
      '../../auth/v1/logout?scope=global',
      'hello/../other',
      'hello/./world',
      r'hello\..\..\auth',
      '%2e%2e/auth',
      '.%2E/auth',
      'hello/%2E',
      '..%2fadmin',
      'hello/..%2F..%2Fauth',
      '%2e%2e%5Cadmin',
    ]) {
      test('"$name" throws an ArgumentError', () async {
        await expectLater(functions.invoke(name), throwsArgumentError);

        expect(httpClient.requests, isEmpty);
      });
    }

    for (final name in ['hello..', '..hello', 'v1.2/hello', 'a/...']) {
      test('"$name" is sent as it is', () async {
        httpClient.stub({});

        await functions.invoke(name);

        expect(
          httpClient.requests.single.url.path,
          '/functions/v1/$name',
        );
      });
    }
  });

  group('JSON responses', () {
    for (final contentType in [
      'application/problem+json',
      'application/vnd.api+json; charset=utf-8',
    ]) {
      test('$contentType is decoded', () async {
        httpClient.stubText(
          '{"key":"value"}',
          path: '/functions/v1/hello',
          contentType: contentType,
        );

        final response = await functions.invoke('hello');

        expect(response.data, {'key': 'value'});
      });
    }

    test('an empty JSON body is null', () async {
      httpClient.stubText(
        '',
        path: '/functions/v1/hello',
        contentType: 'application/json',
      );

      final response = await functions.invoke('hello');

      expect(response.data, isNull);
    });

    test('a +json error body is decoded into details', () async {
      httpClient.stubText(
        '{"title":"Not allowed"}',
        path: '/functions/v1/hello',
        statusCode: 403,
        contentType: 'application/problem+json',
      );

      await expectLater(
        functions.invoke('hello'),
        throwsA(
          isA<FunctionsApiException>().having(
            (exception) => exception.details,
            'details',
            {'title': 'Not allowed'},
          ),
        ),
      );
    });
  });

  group('binary responses', () {
    final pngHeader = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]);

    for (final contentType in [
      'image/png',
      'application/pdf',
      'audio/mpeg',
      'application/octet-stream',
    ]) {
      test('$contentType is returned as bytes', () async {
        httpClient.stub(
          pngHeader,
          path: '/functions/v1/hello',
          headers: {'content-type': contentType},
        );

        final response = await functions.invoke('hello');

        expect(response.data, isA<Uint8List>());
        expect(response.data, pngHeader);
      });
    }

    for (final contentType in [
      'text/html; charset=utf-8',
      'application/xml',
      'image/svg+xml',
      'application/javascript',
      'application/x-ndjson; charset=utf-8',
      '',
    ]) {
      test('"$contentType" is decoded as a String', () async {
        httpClient.stubText(
          '<p>Hello</p>',
          path: '/functions/v1/hello',
          contentType: contentType,
        );

        final response = await functions.invoke('hello');

        expect(response.data, '<p>Hello</p>');
      });
    }

    test('no Content-Type is decoded as a String', () async {
      httpClient.stubHandler(
        (request) => Response('Hello', 200),
        path: '/functions/v1/hello',
      );

      final response = await functions.invoke('hello');

      expect(response.data, 'Hello');
    });

    test('text is decoded with the charset it declares', () async {
      httpClient.stub(
        latin1.encode('café'),
        path: '/functions/v1/hello',
        headers: {'content-type': 'text/csv; charset=iso-8859-1'},
      );

      final response = await functions.invoke('hello');

      expect(response.data, 'café');
    });

    for (final contentType in ['image/png', 'application/octet-stream']) {
      test('an error body of $contentType is bytes in details', () async {
        httpClient.stub(
          pngHeader,
          path: '/functions/v1/hello',
          statusCode: 500,
          headers: {'content-type': contentType},
        );

        await expectLater(
          functions.invoke('hello'),
          throwsA(
            isA<FunctionsApiException>().having(
              (exception) => exception.details,
              'details',
              pngHeader,
            ),
          ),
        );
      });
    }
  });

  group('errors stay FunctionsExceptions', () {
    test('a success body labeled +json that does not parse', () async {
      httpClient.stubText(
        '{"truncated":',
        path: '/functions/v1/hello',
        contentType: 'application/problem+json',
      );

      await expectLater(
        functions.invoke('hello'),
        throwsA(
          isA<FunctionsFetchException>().having(
            (exception) => exception.cause,
            'cause',
            isA<FormatException>(),
          ),
        ),
      );
    });

    test('a JSON body that cannot be encoded', () async {
      await expectLater(
        functions.invoke('hello', body: {'value': Object()}),
        throwsA(
          isA<FunctionsFetchException>().having(
            (exception) => exception.cause,
            'cause',
            isA<JsonUnsupportedObjectError>(),
          ),
        ),
      );
      expect(httpClient.requests, isEmpty);
    });

    test('a JSON body that contains itself', () async {
      final body = <Object?>[DateTime.utc(2026)];
      body.add({'self': body});

      await expectLater(
        functions.invoke('hello', body: body),
        throwsA(
          isA<FunctionsFetchException>().having(
            (exception) => exception.cause,
            'cause',
            isA<JsonCyclicError>(),
          ),
        ),
      );
      expect(httpClient.requests, isEmpty);
    });

    test('a multipart body that is not a map', () async {
      await expectLater(
        functions.invoke(
          'upload',
          body: ['not', 'a', 'map'],
          files: [MultipartFile.fromString('file', 'content')],
        ),
        throwsA(isA<FunctionsFetchException>()),
      );
      expect(httpClient.requests, isEmpty);
    });

    test('a multipart body with a non-string value', () async {
      await expectLater(
        functions.invoke(
          'upload',
          body: {'count': 1},
          files: [MultipartFile.fromString('file', 'content')],
        ),
        throwsA(isA<FunctionsFetchException>()),
      );
      expect(httpClient.requests, isEmpty);
    });

    test(
      'a multipart body typed Map<String, dynamic> holding strings',
      () async {
        httpClient.stubEdgeFunction('upload');
        final Map<String, dynamic> fields = {'name': 'avatar'};

        await functions.invoke(
          'upload',
          body: fields,
          files: [MultipartFile.fromString('file', 'content')],
        );

        final request = httpClient.requests.single.request as MultipartRequest;
        expect(request.fields, {'name': 'avatar'});
      },
    );
  });

  group('error messages', () {
    test('come from the message and code of a JSON body', () async {
      httpClient.stubEdgeFunction(
        'hello',
        body: {'message': 'Quota exceeded', 'code': 'quota_exceeded'},
        statusCode: 429,
      );

      await expectLater(
        functions.invoke('hello'),
        throwsA(
          isA<FunctionsApiException>()
              .having(
                (exception) => exception.message,
                'message',
                'Quota exceeded',
              )
              .having(
                (exception) => exception.errorCode,
                'errorCode',
                'quota_exceeded',
              ),
        ),
      );
    });

    test('fall back to the error and error_code of a JSON body', () async {
      httpClient.stubEdgeFunction(
        'hello',
        body: {'error': 'Name is required', 'error_code': 'validation_failed'},
        statusCode: 400,
      );

      await expectLater(
        functions.invoke('hello'),
        throwsA(
          isA<FunctionsApiException>()
              .having(
                (exception) => exception.message,
                'message',
                'Name is required',
              )
              .having(
                (exception) => exception.errorCode,
                'errorCode',
                'validation_failed',
              ),
        ),
      );
    });

    test('are used for a relay error too', () async {
      httpClient.stub(
        {'message': 'Function not found', 'code': 'NOT_FOUND'},
        path: '/functions/v1/hello',
        statusCode: 404,
        headers: {'x-relay-error': 'true'},
      );

      await expectLater(
        functions.invoke('hello'),
        throwsA(
          isA<FunctionsRelayException>()
              .having(
                (exception) => exception.message,
                'message',
                'Function not found',
              )
              .having(
                (exception) => exception.errorCode,
                'errorCode',
                'NOT_FOUND',
              ),
        ),
      );
    });

    test('fall back to the reason phrase for a non-JSON body', () async {
      httpClient.stubText(
        'Bad gateway',
        path: '/functions/v1/hello',
        statusCode: 502,
        reasonPhrase: 'Bad Gateway',
      );

      await expectLater(
        functions.invoke('hello'),
        throwsA(
          isA<FunctionsApiException>()
              .having(
                (exception) => exception.message,
                'message',
                'Bad Gateway',
              )
              .having((exception) => exception.errorCode, 'errorCode', isNull),
        ),
      );
    });

    test('fall back to the default with an empty reason phrase', () async {
      httpClient.stubText(
        'Bad gateway',
        path: '/functions/v1/hello',
        statusCode: 502,
        reasonPhrase: '',
      );

      await expectLater(
        functions.invoke('hello'),
        throwsA(
          isA<FunctionsApiException>().having(
            (exception) => exception.message,
            'message',
            'Edge Function returned a non-2xx status code',
          ),
        ),
      );
    });

    test('fall back to the default without a reason phrase', () async {
      httpClient.stubEdgeFunction(
        'hello',
        body: {'message': 42},
        statusCode: 500,
      );

      await expectLater(
        functions.invoke('hello'),
        throwsA(
          isA<FunctionsApiException>().having(
            (exception) => exception.message,
            'message',
            'Edge Function returned a non-2xx status code',
          ),
        ),
      );
    });
  });

  group('a standalone client', () {
    test('closes the HTTP client it created in dispose', () async {
      final client = FunctionsClient('http://localhost:1/functions/v1', {});
      await client.dispose();

      await expectLater(
        client.invoke('hello'),
        throwsA(
          isA<FunctionsFetchException>().having(
            (exception) => exception.cause,
            'cause',
            isA<ClientException>().having(
              (error) => error.message,
              'message',
              contains('closed'),
            ),
          ),
        ),
      );
    });
  });
}
