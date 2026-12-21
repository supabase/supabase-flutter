import 'package:supabase_realtime/src/transformers.dart';
import 'package:test/test.dart';

void main() {
  test('toDouble', () {
    expect(toDouble(1.23), 1.23);
    expect(toDouble(5), isA<double>().having((value) => value, 'value', 5));
    expect(toDouble('NaN'), isNaN);
    expect(toDouble('Infinity'), double.infinity);
    expect(toDouble('-Infinity'), double.negativeInfinity);
    expect(
      toDouble([
        1,
        [2.5, null],
      ]),
      [
        1.0,
        [2.5, null],
      ],
    );
    expect(toDouble(null), isNull);
  });

  group('convertChangeData', () {
    test('passes values through as the server sent them', () {
      final record = {
        'id': 253,
        'name': 'Singapore',
        'active': true,
        'tags': ['a', 'b'],
        'price': 5,
        'document': '12',
        'created_at': '2022-09-21T04:15:13',
        'continent': null,
      };
      expect(
        convertChangeData([
          {'name': 'id', 'type': 'int8'},
          {'name': 'name', 'type': 'text'},
          {'name': 'active', 'type': 'bool'},
          {'name': 'tags', 'type': '_text'},
          {'name': 'price', 'type': 'numeric'},
          {'name': 'document', 'type': 'jsonb'},
          {'name': 'created_at', 'type': 'timestamp'},
          {'name': 'continent', 'type': 'continents'},
        ], record),
        record,
      );
    });

    test('makes float4 and float8 values doubles', () {
      final converted = convertChangeData(
        [
          {'name': 'real', 'type': 'float4'},
          {'name': 'double', 'type': 'float8'},
          {'name': 'doubles', 'type': '_float8'},
          {'name': 'missing', 'type': 'float8'},
          {'name': 'count', 'type': 'int4'},
        ],
        {
          'real': 5,
          'double': 1.5,
          'doubles': [1, 2.5],
          'missing': null,
          'count': 3,
        },
      );
      expect(converted, {
        'real': 5.0,
        'double': 1.5,
        'doubles': [1.0, 2.5],
        'missing': null,
        'count': 3,
      });
      expect(converted['real'], isA<double>());
      expect((converted['doubles'] as List).first, isA<double>());
      expect(converted['count'], isA<int>());
    });

    test('throws a FormatException naming a column type of the wrong type', () {
      expect(
        () => convertChangeData(
          [
            {'name': 'id', 'type': 1},
          ],
          {'id': 1},
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('"type"'),
          ),
        ),
      );
    });
  });

  group('enrich payload', () {
    test('can enrich single tenant realtime payload', () {
      final enrichedPayload = getEnrichedPayload({
        "columns": [
          {"name": "id", "type": "int8"},
          {"name": "created_at", "type": "timestamptz"},
          {"name": "content", "type": "text"},
        ],
        "commit_timestamp": "2022-09-21T04:15:16.267254+00:00",
        "errors": null,
        "record": {
          "content": "some content",
          "created_at": "2022-09-21T04:15:13+00:00",
          "id": 4,
        },
        "schema": "public",
        "table": "random",
        "type": "INSERT",
      });

      final expectedMap = {
        'schema': 'public',
        'table': 'random',
        'commit_timestamp': '2022-09-21T04:15:16.267254+00:00',
        'eventType': 'INSERT',
        'new': {
          "content": "some content",
          "created_at": "2022-09-21T04:15:13+00:00",
          "id": 4,
        },
        'old': {},
        'errors': null,
      };
      expect(enrichedPayload, expectedMap);
    });

    test('can enrich multi tenant realtime payload', () {
      final enrichedPayload = getEnrichedPayload({
        "data": {
          "columns": [
            {"name": "id", "type": "int8"},
            {"name": "created_at", "type": "timestamptz"},
            {"name": "content", "type": "text"},
          ],
          "commit_timestamp": "2022-09-21T04:59:30Z",
          "errors": null,
          "record": {
            "content": "some content",
            "created_at": "2022-09-21T04:15:13+00:00",
            "id": 4,
          },
          "schema": "public",
          "table": "random",
          "type": "INSERT",
        },
        "ids": [48673474, 25993878, 77086988],
      });

      final expectedMap = {
        'schema': 'public',
        'table': 'random',
        'commit_timestamp': '2022-09-21T04:59:30Z',
        'eventType': 'INSERT',
        'new': {
          "content": "some content",
          "created_at": "2022-09-21T04:15:13+00:00",
          "id": 4,
        },
        'old': {},
        'errors': null,
      };
      expect(enrichedPayload, expectedMap);
    });
  });

  group('getPayloadRecords with a malformed payload', () {
    Matcher throwsFormatExceptionNaming(String key) => throwsA(
      isA<FormatException>().having(
        (error) => error.message,
        'message',
        contains('"$key"'),
      ),
    );

    test('throws when the columns are missing', () {
      expect(
        () => getPayloadRecords({
          'type': 'INSERT',
          'record': {'id': '1'},
        }),
        throwsFormatExceptionNaming('columns'),
      );
    });

    test('throws when a column is not a map', () {
      expect(
        () => getPayloadRecords({
          'type': 'INSERT',
          'columns': ['id'],
          'record': {'id': '1'},
        }),
        throwsFormatExceptionNaming('columns'),
      );
    });

    test('throws when the old record is not a map', () {
      expect(
        () => getPayloadRecords({
          'type': 'DELETE',
          'columns': <Object?>[],
          'old_record': 'gone',
        }),
        throwsFormatExceptionNaming('old_record'),
      );
    });

    test('throws when the data is not a map', () {
      expect(
        () => getEnrichedPayload({'data': 'INSERT'}),
        throwsFormatExceptionNaming('data'),
      );
    });
  });

  group('httpEndpointUrl', () {
    test('Converts a hosted Supabase WS URL', () {
      expect(
        httpEndpointUrl('wss://example.supabase.co/realtime/v1'),
        equals('https://example.supabase.co/realtime/v1'),
      );
    });
    test('Converts a custom domain WS URL', () {
      expect(
        httpEndpointUrl('wss://custom-domain.com/realtime/v1'),
        equals('https://custom-domain.com/realtime/v1'),
      );
    });
    test('Keeps a relative endpoint relative', () {
      expect(
        httpEndpointUrl('/realtime/v1/websocket?log_level=info'),
        equals('/realtime/v1'),
      );
      expect(httpEndpointUrl('/socket/websocket'), equals(''));
    });
    test('Removes the socket path and keeps the port', () {
      expect(
        httpEndpointUrl('ws://localhost:4000/socket/websocket/'),
        equals('http://localhost:4000'),
      );
    });
    test('Removes the query after the socket path', () {
      expect(
        httpEndpointUrl(
          'wss://example.com/socket/websocket?region=eu&log_level=info',
        ),
        equals('https://example.com'),
      );
    });
    test('Drops the fragment and keeps the port of the socket URL', () {
      expect(
        httpEndpointUrl('ws://localhost:4000/socket/websocket/#fragment'),
        equals('http://localhost:4000'),
      );
    });
  });
}
