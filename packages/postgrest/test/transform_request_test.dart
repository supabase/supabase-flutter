import 'dart:typed_data';

import 'package:postgrest/postgrest.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

extension type const Book(Map<String, dynamic> _json) implements Object {
  String get title => _json['title'] as String;
}

extension type const BookInsert._(Map<String, dynamic> _json)
    implements Object {
  BookInsert({required String title}) : this._({'title': title});
}

extension type const BookUpdate._(Map<String, dynamic> _json)
    implements Object {
  factory BookUpdate({String? title}) = _BookUpdate;
}

extension type const _BookUpdate._(Map<String, dynamic> _json)
    implements BookUpdate {
  _BookUpdate({Object? title = const _Omitted()})
    : _json = {if (title is! _Omitted) 'title': title};
}

final class _Omitted {
  const _Omitted();
}

extension type const Review(Map<String, dynamic> _json) implements Object {}

class Books {
  static const table = PostgrestTable<Book, BookInsert, BookUpdate>(
    'books',
    Book.new,
    primaryKey: [id],
  );
  static const id = PostgrestColumn<Book, int>('id');
  static const title = PostgrestColumn<Book, String>('title');
  static const reviews = PostgrestToManyRelation<Book, Review>(
    'reviews',
    columns: [id],
    referencedTable: 'reviews',
    referencedColumns: [Reviews.bookId],
  );
}

class Reviews {
  static const bookId = PostgrestColumn<Review, int>('book_id');
}

const _objectMediaType = 'application/vnd.pgrst.object+json';

Map<String, Object?> _coerceError(int rows) => {
  'code': 'PGRST116',
  'details': 'The result contains $rows rows',
  'hint': null,
  'message': 'Cannot coerce the result to a single JSON object',
};

void main() {
  late MockSupabaseHttpClient httpClient;
  late PostgrestClient client;

  setUp(() {
    httpClient = MockSupabaseHttpClient()..stub([]);
    client = PostgrestClient(
      'http://localhost/rest/v1',
      httpClient: httpClient,
    );
  });

  tearDown(() async {
    await client.dispose();
  });

  Map<String, String> requestParameters() =>
      httpClient.requests.last.queryParameters;

  group('head()', () {
    test('throws after an untyped write instead of sending a HEAD', () {
      final users = client.from('users');
      final writes = <PostgrestTransformBuilder<Object?> Function()>[
        () => users.insert({'name': 'a'}),
        () => users.upsert({'name': 'a'}),
        () => users.update({'name': 'a'}).eq('id', 1),
        () => users.delete().eq('id', 1),
        () => users.insert({'name': 'a'}).select(),
        () => users.delete().eq('id', 1).select(),
      ];

      for (final write in writes) {
        expect(() => write().head(), throwsStateError);
      }
      expect(httpClient.requests, isEmpty);
    });

    test('throws after a typed write instead of sending a HEAD', () {
      final books = client.table(Books.table);
      final writes = <PostgrestTypedTransformBuilder<Book, Object?> Function()>[
        () => books.insert(BookInsert(title: 'a')),
        () => books.insertAll([BookInsert(title: 'a')]),
        () => books.upsert(BookInsert(title: 'a')),
        () => books.upsertAll([BookInsert(title: 'a')]),
        () => books.update(BookUpdate(title: 'a')).where(Books.id.eq(1)),
        () => books.delete().where(Books.id.eq(1)),
        () => books.delete().all().select(),
      ];

      for (final write in writes) {
        expect(() => write().head(), throwsStateError);
      }
      expect(httpClient.requests, isEmpty);
    });

    test('still sends a HEAD for a select and a count', () async {
      await client.from('users').select().eq('id', 1).head();
      await client.table(Books.table).select().where(Books.id.eq(1)).head();
      await client.from('users').count().head();

      expect(httpClient.requests.map((request) => request.method), [
        'HEAD',
        'HEAD',
        'HEAD',
      ]);
      expect(requestParameters()['select'], isNull);
    });

    test('moves the arguments of an untyped call to the query', () async {
      await client
          .rpc('search', params: {'query': 'dart', 'limit_to': 3})
          .eq('id', 1)
          .head();

      final request = httpClient.requests.single;
      expect(request.method, 'HEAD');
      expect(request.url.path, '/rest/v1/rpc/search');
      expect(request.queryParameters, {
        'id': 'eq.1',
        'query': 'dart',
        'limit_to': '3',
      });
    });

    test('sends a bytes argument as a bytea literal', () async {
      await client
          .rpc(
            'search',
            params: {
              'cover': Uint8List.fromList([1, 2]),
            },
          )
          .head();

      final request = httpClient.requests.single;
      expect(request.method, 'HEAD');
      expect(request.queryParameters, {'cover': r'\x0102'});
    });

    test('sends an untyped call without arguments as a bare HEAD', () async {
      await client.rpc('ping').head();

      final request = httpClient.requests.single;
      expect(request.method, 'HEAD');
      expect(request.queryParameters, isEmpty);
    });

    test('rejects call arguments PostgREST would not pass on', () {
      const unreadable = [
        {'limit': 3},
        {'query': 'eq.dart'},
        {'query': null},
        {'books.title': 'a'},
        {
          'ids': [1, 2],
        },
        {
          'filter': {'tag': 'dart'},
        },
      ];

      for (final arguments in unreadable) {
        expect(
          () => client.rpc('search', params: arguments).head(),
          throwsArgumentError,
        );
        expect(
          () => client.rpc
              .rows(
                'search',
                arguments: arguments,
                rowFromJson: Book.new,
              )
              .head(),
          throwsArgumentError,
        );
      }
      expect(httpClient.requests, isEmpty);
    });

    test('rejects untyped call arguments that are not a Map', () {
      expect(
        () => client.rpcInSchema('sum', null, params: [1, 2]).head(),
        throwsArgumentError,
      );
      expect(httpClient.requests, isEmpty);
    });
  });

  group('maybeSingle()', () {
    test('asks for one object on an untyped write', () async {
      httpClient.stub({'id': 1});

      final row = await client
          .from('users')
          .delete()
          .eq('team', 1)
          .select()
          .maybeSingle();

      expect(row, {'id': 1});
      final request = httpClient.requests.single;
      expect(request.method, 'DELETE');
      expect(request.headers['Accept'], _objectMediaType);
    });

    test('asks for one object on a typed write', () async {
      httpClient.stub({'id': 1, 'title': 'a'});

      final Book? book = await client
          .table(Books.table)
          .delete()
          .where(Books.title.eq('a'))
          .select()
          .maybeSingle();

      expect(book?.title, 'a');
      final request = httpClient.requests.single;
      expect(request.method, 'DELETE');
      expect(request.headers['Accept'], _objectMediaType);
    });

    test('leaves the Accept header of a read alone', () async {
      await client.from('users').select().maybeSingle();
      await client.table(Books.table).select().maybeSingle();

      for (final request in httpClient.requests) {
        expect(request.headers['Accept'], isNot(_objectMediaType));
      }
    });

    test('leaves the Accept header of a function call alone', () async {
      await client.rpc('find_user', params: {'name': 'x'}).maybeSingle();

      final request = httpClient.requests.single;
      expect(request.method, 'POST');
      expect(request.headers['Accept'], isNot(_objectMediaType));
    });

    test('a later single() still throws when no row matched', () async {
      httpClient.stub(_coerceError(0), statusCode: 406);

      await expectLater(
        () => client
            .from('users')
            .update({'name': 'x'})
            .eq('id', 1)
            .select()
            .maybeSingle()
            .single(),
        throwsA(
          isA<PostgrestApiException>().having(
            (error) => error.errorCode,
            'errorCode',
            'PGRST116',
          ),
        ),
      );
    });

    test('surfaces a write that matched several rows as an error', () async {
      httpClient.stub(_coerceError(2), statusCode: 406);

      await expectLater(
        () =>
            client.from('users').delete().eq('team', 1).select().maybeSingle(),
        throwsA(
          isA<PostgrestApiException>()
              .having((error) => error.statusCode, 'statusCode', 406)
              .having((error) => error.errorCode, 'errorCode', 'PGRST116'),
        ),
      );
    });

    test('resolves a write that matched no row to null', () async {
      httpClient.stub(_coerceError(0), statusCode: 406);

      final row = await client
          .from('users')
          .update({'name': 'x'})
          .eq('id', 1)
          .select()
          .maybeSingle();
      final Book? book = await client
          .table(Books.table)
          .update(BookUpdate(title: 'x'))
          .where(Books.id.eq(1))
          .select()
          .maybeSingle();

      expect(row, isNull);
      expect(book == null, isTrue);
    });

    test('counts a write that matched no row as zero', () async {
      httpClient.stub(_coerceError(0), statusCode: 406);

      final response = await client
          .from('users')
          .update({'name': 'x'})
          .eq('id', 1)
          .select()
          .maybeSingle()
          .count();

      expect(response.data, isNull);
      expect(response.count, 0);
    });
  });

  group('typed count()', () {
    test('sends the filters as a HEAD request', () async {
      httpClient.stub(null, headers: {'content-range': '*/7'});

      final PostgrestTypedCountBuilder<Book> builder = client
          .table(Books.table)
          .count(CountOption.planned)
          .where(Books.id.gt(1))
          .where(Books.title.neq('a'))
          .setHeader('x-trace', '1');
      final int count = await builder;

      expect(count, 7);
      final request = httpClient.requests.single;
      expect(request.method, 'HEAD');
      expect(request.queryParameters, {'id': 'gt.1', 'title': 'neq.a'});
      expect(request.headers['Prefer'], contains('count=planned'));
      expect(request.headers['x-trace'], '1');
    });
  });

  group('count executor', () {
    test('rejects a hand-built count that carries transforms', () async {
      final requests = [
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.count,
          limit: 10,
        ),
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.count,
          shape: PostgrestResultShape.csv,
        ),
      ];

      for (final request in requests) {
        await expectLater(
          () => PostgrestHttpTableExecutor(client).execute(request),
          throwsArgumentError,
        );
      }
      expect(httpClient.requests, isEmpty);
    });
  });

  group('rpc(get: true)', () {
    test('sends a call without arguments as a bare GET', () async {
      await client.rpc('ping', get: true);

      final request = httpClient.requests.single;
      expect(request.method, 'GET');
      expect(request.url.path, '/rest/v1/rpc/ping');
      expect(request.queryParameters, isEmpty);
    });

    test('still rejects arguments that are not a Map', () {
      expect(
        () => client.rpcInSchema('sum', null, params: [1, 2], get: true),
        throwsArgumentError,
      );
    });

    test('sends arguments that fit a query as query parameters', () async {
      await client.rpc(
        'search',
        params: {'query': 'dart', 'page': 2},
        get: true,
      );

      final request = httpClient.requests.single;
      expect(request.method, 'GET');
      expect(request.queryParameters, {'query': 'dart', 'page': '2'});
      expect(request.body, isEmpty);
    });

    for (final (description, params) in [
      ('a reserved name', {'limit': 5}),
      ('a dotted name', {'author.name': 'Ada'}),
      ('a null value', {'name_param': null}),
      ('a value that reads as a filter', {'name_param': 'eq.supabot'}),
      ('a value that reads as a negated filter', {'ids': 'not.in.(1)'}),
      ('a value that starts with not.', {'status': 'not.available'}),
      (
        'a list value',
        {
          'ids': [1, 2],
        },
      ),
      (
        'a map value',
        {
          'filter': {'tag': 'dart'},
        },
      ),
    ]) {
      test('sends $description as a POST body', () async {
        await client.rpc('search', params: params, get: true);

        final request = httpClient.requests.single;
        expect(request.method, 'POST');
        expect(request.url.path, '/rest/v1/rpc/search');
        expect(request.queryParameters, isEmpty);
        expect(request.jsonBody, params);
      });
    }

    test('sends a bytes value as a query parameter', () async {
      await client.rpc(
        'search',
        params: {
          'cover': Uint8List.fromList([1, 2]),
        },
        get: true,
      );

      final request = httpClient.requests.single;
      expect(request.method, 'GET');
      expect(request.queryParameters, {'cover': r'\x0102'});
    });

    test('renders values JSON cannot carry the way a GET does', () async {
      await client.rpc(
        'search',
        params: {
          'limit': 5,
          'after': DateTime.utc(2024, 2, 29, 12),
          'days': [DateTime.utc(2024, 3)],
          'cover': Uint8List.fromList([1, 2]),
          'filter': {'tag': 'dart'},
        },
        get: true,
      );

      final request = httpClient.requests.single;
      expect(request.method, 'POST');
      expect(request.jsonBody, {
        'limit': 5,
        'after': '2024-02-29T12:00:00.000Z',
        'days': ['2024-03-01T00:00:00.000Z'],
        'cover': r'\x0102',
        'filter': {'tag': 'dart'},
      });
    });

    test('sends non-finite numbers of a list as text', () async {
      await client.rpc(
        'search',
        params: {
          'values': [1.5, double.nan, double.infinity, double.negativeInfinity],
        },
        get: true,
      );

      final request = httpClient.requests.single;
      expect(request.method, 'POST');
      expect(request.jsonBody, {
        'values': [1.5, 'NaN', 'Infinity', '-Infinity'],
      });
    });

    test('keeps chained filters on a call sent as a POST', () async {
      await client
          .rpc('search', params: {'limit': 5}, get: true)
          .eq('id', 1)
          .select('id');

      final request = httpClient.requests.single;
      expect(request.method, 'POST');
      expect(request.queryParameters, {'select': 'id', 'id': 'eq.1'});
      expect(request.jsonBody, {'limit': 5});
    });

    test('head() still rejects arguments that do not fit a query', () {
      expect(
        () => client.rpc('search', params: {'limit': 5}, get: true).head(),
        throwsArgumentError,
      );
      expect(httpClient.requests, isEmpty);
    });
  });

  group('rpc() with a non-finite double', () {
    test('sends it as text in a POST body, at any depth', () async {
      await client.rpc(
        'measure',
        params: {
          'nan': double.nan,
          'readings': Float64List.fromList([1.5, double.infinity]),
          'bounds': {
            'low': double.negativeInfinity,
            'steps': [
              {'value': double.nan},
            ],
          },
        },
      );

      final request = httpClient.requests.single;
      expect(request.method, 'POST');
      expect(request.jsonBody, {
        'nan': 'NaN',
        'readings': [1.5, 'Infinity'],
        'bounds': {
          'low': '-Infinity',
          'steps': [
            {'value': 'NaN'},
          ],
        },
      });
    });

    test(
      'sends it as text when a read-only call falls back to a POST',
      () async {
        await client.rpc(
          'measure',
          params: {
            'limit': double.infinity,
            'bounds': {'high': double.infinity},
            'cover': Uint8List.fromList([1, 2]),
          },
          get: true,
        );

        final request = httpClient.requests.single;
        expect(request.method, 'POST');
        expect(request.jsonBody, {
          'limit': 'Infinity',
          'bounds': {'high': 'Infinity'},
          'cover': r'\x0102',
        });
      },
    );

    test('sends it as text in a GET query', () async {
      await client.rpc(
        'measure',
        params: {
          'value': double.nan,
          'cover': Uint8List.fromList([1, 2]),
        },
        get: true,
      );

      final request = httpClient.requests.single;
      expect(request.method, 'GET');
      expect(request.queryParameters, {'value': 'NaN', 'cover': r'\x0102'});
    });

    test('sends a list of arguments with it as text', () async {
      await client.rpc('measure', params: [double.negativeInfinity, 2.5]);

      expect(httpClient.requests.single.jsonBody, ['-Infinity', 2.5]);
    });
  });

  group('writes with values JSON cannot carry', () {
    final at = DateTime.utc(2026, 1, 2, 3, 4, 5);
    const atText = '2026-01-02T03:04:05.000Z';

    test('insert() sends them as text, at any depth', () async {
      await client.from('readings').insert({
        'taken_at': at,
        'value': double.nan,
        'samples': [1.5, double.infinity],
        'meta': {
          'low': double.negativeInfinity,
          'steps': [
            {'at': at},
          ],
        },
      });

      final request = httpClient.requests.single;
      expect(request.method, 'POST');
      expect(request.jsonBody, {
        'taken_at': atText,
        'value': 'NaN',
        'samples': [1.5, 'Infinity'],
        'meta': {
          'low': '-Infinity',
          'steps': [
            {'at': atText},
          ],
        },
      });
    });

    test('insert() of several rows sends them as text', () async {
      await client.from('readings').insert([
        {'taken_at': at, 'value': 1.5},
        {'taken_at': at, 'value': double.infinity},
      ]);

      final request = httpClient.requests.single;
      expect(request.queryParameters['columns'], '"taken_at","value"');
      expect(request.jsonBody, [
        {'taken_at': atText, 'value': 1.5},
        {'taken_at': atText, 'value': 'Infinity'},
      ]);
    });

    test('upsert() sends them as text', () async {
      await client.from('readings').upsert({
        'id': 1,
        'taken_at': at,
        'value': double.nan,
      });

      expect(httpClient.requests.single.jsonBody, {
        'id': 1,
        'taken_at': atText,
        'value': 'NaN',
      });
    });

    test('update() sends them as text', () async {
      await client
          .from('readings')
          .update({'taken_at': at, 'value': double.negativeInfinity})
          .eq('id', 1);

      final request = httpClient.requests.single;
      expect(request.method, 'PATCH');
      expect(request.jsonBody, {'taken_at': atText, 'value': '-Infinity'});
    });

    test('a row with toJson() sends them as text', () async {
      final row = _Reading(at);

      await client.from('readings').insert(row);
      await client.from('readings').upsert(row);
      await client.from('readings').update(row).eq('id', 1);

      for (final request in httpClient.requests) {
        expect(request.jsonBody, {'taken_at': atText, 'value': 'NaN'});
      }
    });

    test('an object whose toJson() returns rows inserts them', () async {
      await client.from('readings').insert(_Readings([_Reading(at)]));

      final request = httpClient.requests.single;
      expect(request.queryParameters['columns'], '"taken_at","value"');
      expect(request.jsonBody, [
        {'taken_at': atText, 'value': 'NaN'},
      ]);
    });

    test('rpc() sends a DateTime as text in a POST body', () async {
      await client.rpc(
        'readings_after',
        params: {
          'after': at,
          'days': [at],
        },
      );

      expect(httpClient.requests.single.jsonBody, {
        'after': atText,
        'days': [atText],
      });
    });
  });

  group('range()', () {
    test('rejects an end before the start', () {
      final users = client.from('users').select();
      final books = client.table(Books.table).select();

      expect(() => users.range(5, 2), throwsArgumentError);
      expect(
        () => users.range(5, 2, referencedTable: 'messages'),
        throwsArgumentError,
      );
      expect(() => books.range(5, 2), throwsArgumentError);
      expect(
        () => books.embedded(Books.reviews, (reviews) => reviews.range(5, 2)),
        throwsArgumentError,
      );
      expect(httpClient.requests, isEmpty);
    });

    test('accepts a single row range', () async {
      await client.from('users').select().range(5, 5);
      expect(requestParameters(), containsPair('limit', '1'));

      await client.table(Books.table).select().range(5, 5);
      expect(requestParameters(), containsPair('offset', '5'));
      expect(requestParameters(), containsPair('limit', '1'));
    });

    test('a typed limit of zero after a range keeps the offset', () async {
      await client
          .table(Books.table)
          .selectOnly([Books.id, Books.reviews.select()])
          .range(5, 9)
          .limit(0)
          .embedded(
            Books.reviews,
            (reviews) => reviews.range(2, 3).limit(0),
          );

      expect(requestParameters(), {
        'select': 'id,reviews(*)',
        'offset': '5',
        'limit': '0',
        'reviews.offset': '2',
        'reviews.limit': '0',
      });
    });
  });
}

class _Reading {
  const _Reading(this.takenAt);

  final DateTime takenAt;

  Map<String, Object?> toJson() => {'taken_at': takenAt, 'value': double.nan};
}

class _Readings {
  const _Readings(this.readings);

  final List<_Reading> readings;

  List<_Reading> toJson() => readings;
}
