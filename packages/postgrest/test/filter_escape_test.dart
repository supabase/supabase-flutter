import 'dart:typed_data';

import 'package:postgrest/postgrest.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late MockSupabaseHttpClient httpClient;
  late PostgrestClient client;

  setUp(() {
    httpClient = MockSupabaseHttpClient()..stub([], path: '/t');
    client = PostgrestClient('http://localhost:3000', httpClient: httpClient);
  });

  test('escapes double quotes and backslashes in list filter values', () async {
    await client.from('t').select().inFilter('name', [r'a"b\c']);

    // The `"` and `\` are backslash-escaped so the element stays a single,
    // well-formed quoted value rather than `in.("a"b\c")`.
    expect(
      httpClient.requests.last.queryParameters['name'],
      r'in.("a\"b\\c")',
    );
  });

  test(
    'escapes double quotes and backslashes in negated list filter values',
    () async {
      await client.from('t').select().notInFilter('name', [r'a"b\c']);

      expect(
        httpClient.requests.last.queryParameters['name'],
        r'not.in.("a\"b\\c")',
      );
    },
  );

  test('does not quote numeric negated list filter values', () async {
    await client.from('t').select().notInFilter('id', [1, 2, 3]);

    expect(httpClient.requests.last.queryParameters['id'], 'not.in.(1,2,3)');
  });

  test('escapes a comma in a likeAllOf pattern', () async {
    await client.from('t').select().likeAllOf('name', ['a,b']);

    // Unquoted, the comma would split the array literal into the two patterns
    // `a` and `b`, which no row matches under `all`.
    expect(
      httpClient.requests.last.queryParameters['name'],
      'like(all).{"a,b"}',
    );
  });

  test('escapes a backslash in a likeAnyOf pattern', () async {
    await client.from('t').select().likeAnyOf('name', [r'50\%']);

    // The array literal consumes the backslash, so unescaped this reaches LIKE
    // as `50%` and the pattern matches any string starting with 50 rather than
    // the literal `50%`.
    expect(
      httpClient.requests.last.queryParameters['name'],
      r'like(any).{"50\\%"}',
    );
  });

  test('escapes a double quote in an ilikeAllOf pattern', () async {
    await client.from('t').select().ilikeAllOf('name', [r'a"b']);

    expect(
      httpClient.requests.last.queryParameters['name'],
      r'ilike(all).{"a\"b"}',
    );
  });

  test('escapes a closing brace in an ilikeAnyOf pattern', () async {
    await client.from('t').select().ilikeAnyOf('name', ['a}b']);

    expect(
      httpClient.requests.last.queryParameters['name'],
      'ilike(any).{"a}b"}',
    );
  });

  test(
    'matches the array literal the not() spelling already produces',
    () async {
      await client.from('t').select().likeAllOf('name', ['a,b']);
      final direct = httpClient.requests.last.queryParameters['name'];

      await client.from('t').select().not('name', 'like(all)', ['a,b']);
      final negated = httpClient.requests.last.queryParameters['name'];

      expect(negated, 'not.$direct');
    },
  );

  group('list values as array literals', () {
    String sent(String column) =>
        httpClient.requests.last.queryParameters[column]!;

    test('sends a null element as NULL', () async {
      await client.from('t').select().eq('tags', ['a', null]);
      expect(sent('tags'), 'eq.{a,NULL}');

      await client.from('t').select().neq('tags', ['a', null]);
      expect(sent('tags'), 'neq.{a,NULL}');

      await client.from('t').select().contains('tags', ['a', null]);
      expect(sent('tags'), 'cs.{a,NULL}');

      await client.from('t').select().containedBy('tags', ['a', null]);
      expect(sent('tags'), 'cd.{a,NULL}');

      await client.from('t').select().overlaps('tags', ['a', null]);
      expect(sent('tags'), 'ov.{a,NULL}');

      await client.from('t').select().not('tags', 'cs', ['a', null]);
      expect(sent('tags'), 'not.cs.{a,NULL}');

      await client.from('t').select().filter('tags', 'cs', ['a', null]);
      expect(sent('tags'), 'cs.{a,NULL}');
    });

    test('sends a nested list as a nested array literal', () async {
      await client.from('t').select().eq('matrix', [
        [1, 2],
        [3, 4],
      ]);
      expect(sent('matrix'), 'eq.{{1,2},{3,4}}');
    });

    test('sends a Uint8List value as bytea, not as an array', () async {
      await client.from('t').select().eq('payload', Uint8List.fromList([1, 2]));
      expect(sent('payload'), r'eq.\x0102');
    });

    test('sends a Uint8List element as one bytea element', () async {
      await client.from('t').select().eq('payloads', [
        Uint8List.fromList([1, 2]),
      ]);
      expect(sent('payloads'), r'eq.{"\\x0102"}');

      await client.from('t').select().match({
        'payloads': [
          Uint8List.fromList([1, 2]),
        ],
      });
      expect(sent('payloads'), r'eq.{"\\x0102"}');
    });

    test('quotes the text NULL and reserved characters', () async {
      await client.from('t').select().contains('tags', ['NULL', 'a,b', 'c']);
      expect(sent('tags'), 'cs.{"NULL","a,b",c}');
    });

    test('renders the same literal as match()', () async {
      await client.from('t').select().match({
        'tags': ['a', null],
      });
      final matched = sent('tags');

      await client.from('t').select().eq('tags', ['a', null]);
      expect(sent('tags'), matched);
    });
  });

  group('rpc with get', () {
    setUp(() => httpClient.stub(null, path: '/rpc/f'));

    // PostgREST drops a bare `q`, so the function would never get the argument
    test('sends an empty string argument as key=', () async {
      await client.rpc<void>('f', params: {'q': ''}, get: true).limit(1);

      expect(httpClient.requests.last.url.query, 'q=&limit=1');
    });

    // A list or map argument makes rpc(get: true) a POST, while head() still
    // sends it as a query parameter.
    test('encodes array elements as a Postgres array literal', () async {
      await client
          .rpc<void>(
            'f',
            params: {
              'tags': [
                'Paris, France',
                'Oslo',
                'NULL',
                '',
                'a"b',
                null,
                ['x', 'y'],
              ],
            },
            get: true,
          )
          .head();

      expect(
        httpClient.requests.last.queryParameters['tags'],
        r'{"Paris, France",Oslo,"NULL","","a\"b",NULL,{x,y}}',
      );
    });

    test('encodes a map as JSON', () async {
      await client
          .rpc<void>(
            'f',
            params: {
              'object': {'a': 1},
            },
            get: true,
          )
          .head();

      expect(httpClient.requests.last.queryParameters['object'], '{"a":1}');
    });

    test('sends numeric arrays unquoted', () async {
      await client
          .rpc<void>(
            'f',
            params: {
              'numbers': [37, 420, 64],
            },
            get: true,
          )
          .head();

      expect(
        httpClient.requests.last.queryParameters['numbers'],
        '{37,420,64}',
      );
    });
  });
}
