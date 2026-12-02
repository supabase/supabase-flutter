import 'package:supabase_realtime/src/transformers.dart';
import 'package:test/test.dart';

void main() {
  test('transformers toTimestampString', () {
    expect(
      toTimestampString('2020-10-30 12:34:56'),
      equals('2020-10-30T12:34:56'),
    );
  });

  test('transformers toBoolean', () {
    expect(toBoolean('t'), isTrue);
    expect(toBoolean('true'), isTrue);
    expect(toBoolean('f'), isFalse);
    expect(toBoolean('false'), isFalse);
    expect(toBoolean(true), isTrue);
    expect(toBoolean(false), isFalse);
    expect(toBoolean('some other string'), isNull);
    expect(toBoolean(null), isNull);
  });

  test('transformers toInt', () {
    expect(toInt(10), equals(10));
    expect(toInt('10'), equals(10));
    expect(toInt(10.0), equals(10));
    expect(toInt('10.0'), equals(10));
    expect(toInt('-3.000'), equals(-3));
    // Above 2^53, where a round trip through double would lose precision.
    expect(toInt('9007199254740993.0'), equals(9007199254740993));
    // Outside the 64-bit integer range.
    expect(toInt('9223372036854775808.0'), isNull);
    expect(toInt(1e19), isNull);
    expect(toInt(-1e19), isNull);
    expect(toInt('1e3'), isNull);
    expect(toInt(10.5), isNull);
    expect(toInt('10.5'), isNull);
    expect(toInt(double.nan), isNull);
    expect(toInt(double.infinity), isNull);
    expect(toInt(double.negativeInfinity), isNull);
    expect(toInt('NaN'), isNull);
    expect(toInt(null), isNull);
    expect(toInt(''), isNull);
    expect(toInt('not a number'), isNull);
  });

  test('transformers toDouble', () {
    expect(toDouble(1.23), equals(1.23));
    expect(toDouble('1.23'), equals(1.23));
    expect(toDouble(1), equals(1.0));
    expect(toDouble(null), isNull);
    expect(toDouble(''), isNull);
    expect(toDouble('not a number'), isNull);
  });

  test('transformers noop', () {
    expect(noop(null), equals(null));
    expect(noop(''), equals(''));
    expect(noop('abc'), equals('abc'));
  });

  group('transformers convertChangeData', () {
    test('throws a FormatException naming a column name of the wrong type', () {
      expect(
        () => convertChangeData(
          [
            {'name': 1, 'type': 'int4'},
          ],
          {'id': '1'},
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('"name"'),
          ),
        ),
      );
    });

    test('with basic usecase', () {
      final columns = [
        {
          'flags': ['key'],
          'name': 'id',
          'type': 'int8',
          'type_modifier': 4294967295,
        },
        {
          'flags': [],
          'name': 'name',
          'type': 'text',
          'type_modifier': 4294967295,
        },
        {
          'flags': [],
          'name': 'continent',
          'type': 'continents',
          'type_modifier': 4294967295,
        },
      ];
      final records = {'id': '253', 'name': 'Singapore', 'continent': null};
      expect(
        convertChangeData(columns, records),
        equals({'id': 253, 'name': 'Singapore', 'continent': null}),
      );
    });

    test('with int in record value', () {
      final columns = [
        {
          'name': 'first_name',
          'type': 'text',
        },
        {
          'name': 'age',
          'type': 'int4',
        },
      ];
      final records = {'first_name': 'Mark', 'age': 23};
      expect(
        convertChangeData(columns, records),
        {'first_name': 'Mark', 'age': 23},
      );
    });

    test('with null in record value', () {
      final columns = [
        {
          'name': 'first_name',
          'type': 'text',
        },
        {
          'name': 'age',
          'type': 'int4',
        },
      ];
      final records = {'first_name': 'Paul', 'age': null};
      expect(
        convertChangeData(columns, records),
        {'first_name': 'Paul', 'age': null},
      );
    });
  });

  group('convertCell', () {
    test('bool', () {
      expect(convertCell('bool', 't'), isTrue);
      expect(convertCell('bool', true), isTrue);
    });

    test('int8', () {
      expect(convertCell('int8', '10'), 10);
      expect(convertCell('int8', 10), 10);
      expect(convertCell('int8', 10.25), null);
      expect(convertCell('int8', null), null);
      expect(convertCell('int8', ''), null);
    });

    test('numeric', () {
      expect(convertCell('numeric', '12345.12345'), 12345.12345);
      expect(convertCell('numeric', 12345.12345), 12345.12345);
    });

    test('int4range', () {
      expect(convertCell('int4range', '[1,10)'), '[1,10)');
    });

    test('float8', () {
      expect(convertCell('float8', '1.23'), 1.23);
      expect(convertCell('float8', 1.23), 1.23);
      expect(convertCell('float8', 250000), 250000.0);
      expect(convertCell('float8', 1), 1.0);
      expect(convertCell('float8', null), null);
      expect(convertCell('float8', ''), null);
    });

    test('json', () {
      expect(convertCell('json', '"[1,2,3]"'), equals('[1,2,3]'));
      expect(convertCell('json', '[1,2,3]'), equals([1, 2, 3]));
    });

    test('_int4', () {
      expect(convertCell('_int4', '{}'), equals([]));
      expect(convertCell('_int4', '{1}'), equals([1]));
      expect(convertCell('_int4', '{1,2,3}'), equals([1, 2, 3]));
      expect(convertCell('_int4', [1, 2, 3]), equals([1, 2, 3]));
    });

    test('_varchar', () {
      expect(convertCell('_varchar', '{}'), equals([]));
      expect(convertCell('_varchar', '{foo}'), equals(['foo']));
      expect(convertCell('_varchar', '{foo,bar}'), equals(['foo', 'bar']));
    });
  });

  test('transformers toArray', () {
    expect(toArray('{}', 'int4'), equals([]));
    expect(toArray('{1}', 'int4'), equals([1]));
    expect(toArray('{1,2,3}', 'int4'), equals([1, 2, 3]));
    expect(
      toArray(
        '{"[2021-01-01,2021-12-31)","(2021-01-01,2021-12-32]"}',
        'daterange',
      ),
      equals(['[2021-01-01,2021-12-31)', '(2021-01-01,2021-12-32]']),
    );
    expect(
      toArray([99, 999, 9999, 99999], 'int8'),
      equals([99, 999, 9999, 99999]),
    );
  });

  group('transformers toArray with quoting', () {
    test('keeps commas inside a quoted element', () {
      expect(toArray('{"a,b",c}', 'text'), equals(['a,b', 'c']));
    });

    test('unquoted NULL is the null element, quoted NULL is the string', () {
      expect(toArray('{NULL,a}', 'text'), equals([null, 'a']));
      expect(toArray('{null,1}', 'int4'), equals([null, 1]));
      expect(toArray('{"NULL",a}', 'text'), equals(['NULL', 'a']));
    });

    test('reads an empty string element', () {
      expect(toArray('{"",a}', 'text'), equals(['', 'a']));
    });

    test('keeps the shape of a multidimensional array', () {
      expect(
        toArray('{{1,2},{3,4}}', 'int4'),
        equals([
          [1, 2],
          [3, 4],
        ]),
      );
    });

    test('unescapes quotes and backslashes inside a quoted element', () {
      expect(toArray(r'{"a\"b","c\\d"}', 'text'), equals(['a"b', r'c\d']));
    });

    test('keeps braces that are part of a quoted element', () {
      expect(
        toArray(r'{"{not an array}"}', 'text'),
        equals(['{not an array}']),
      );
    });

    test('drops whitespace around unquoted elements but not inside them', () {
      expect(toArray('{a , b}', 'text'), equals(['a', 'b']));
      expect(
        toArray('{hello world,foo}', 'text'),
        equals(['hello world', 'foo']),
      );
      expect(
        toArray('{"hello world"," foo "}', 'text'),
        equals(['hello world', ' foo ']),
      );
    });

    test('strips explicit dimension decorations', () {
      expect(toArray('[0:1]={1,2}', 'int4'), equals([1, 2]));
      expect(
        toArray('[1:2][11:12]={{1,2},{3,4}}', 'int4'),
        equals([
          [1, 2],
          [3, 4],
        ]),
      );
    });

    test('splits box elements on the semicolon delimiter', () {
      expect(
        toArray('{(1,1),(0,0);(10,10),(0,0)}', 'box'),
        equals(['(1,1),(0,0)', '(10,10),(0,0)']),
      );
    });

    test('drops whitespace around the literal itself', () {
      expect(toArray(' {1,2} ', 'int4'), equals([1, 2]));
    });

    test('returns the raw value when the literal is malformed', () {
      expect(toArray('{"unterminated}', 'text'), equals('{"unterminated}'));
      expect(toArray('{a}{b}', 'text'), equals('{a}{b}'));
      expect(toArray('not an array', 'text'), equals('not an array'));
    });

    test('returns the raw value for an empty unquoted element', () {
      expect(toArray('{1,,2}', 'int4'), equals('{1,,2}'));
      expect(toArray('{1,}', 'int4'), equals('{1,}'));
      expect(toArray('{,1}', 'int4'), equals('{,1}'));
    });

    test('returns the raw value for a backslash outside quotes', () {
      expect(toArray(r'{a\,b}', 'text'), equals(r'{a\,b}'));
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
