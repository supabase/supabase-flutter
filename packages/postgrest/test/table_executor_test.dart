// ignore_for_file: experimental_member_use

import 'dart:async';

import 'package:postgrest/postgrest.dart';
import 'package:supabase_common/supabase_common.dart' show runWithRetryJitter;
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

extension type const Book(Map<String, dynamic> _json) implements Object {
  int get id => _json['id'] as int;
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
    relations: [reviews],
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
  static const rating = PostgrestColumn<Review, int>('rating');
}

const bookRows = [
  {'id': 1, 'title': 'a'},
  {'id': 2, 'title': 'b'},
];

/// Answers every request with [result] and keeps what it was asked.
class RecordingExecutor implements PostgrestTableExecutor {
  RecordingExecutor([this.result = const PostgrestTableResult()]);

  final PostgrestTableResult result;
  final requests = <PostgrestTableRequest>[];

  PostgrestTableRequest get onlyRequest => requests.single;

  @override
  Future<PostgrestTableResult> execute(PostgrestTableRequest request) async {
    requests.add(request);
    return result;
  }
}

class _FailingExecutor implements PostgrestTableExecutor {
  const _FailingExecutor();

  @override
  Future<PostgrestTableResult> execute(PostgrestTableRequest request) async =>
      throw StateError('offline');
}

class _ObservingExecutor implements PostgrestTableExecutor {
  const _ObservingExecutor(this.inner, this.options);

  final PostgrestTableExecutor inner;
  final PostgrestRequestOptions options;

  @override
  Future<PostgrestTableResult> execute(PostgrestTableRequest request) =>
      inner.execute(
        request.copyWith(
          options: request.options.copyWith(
            attemptObservers: [
              ...request.options.attemptObservers,
              ...options.attemptObservers,
            ],
          ),
        ),
      );
}

void main() {
  late MockSupabaseHttpClient httpClient;
  late PostgrestClient client;

  setUp(() {
    httpClient = MockSupabaseHttpClient()..stub(bookRows);
    client = PostgrestClient(
      'http://localhost/rest/v1',
      httpClient: httpClient,
    );
  });

  tearDown(() async {
    await client.dispose();
  });

  group('request value', () {
    test(
      'select collects the table, columns, filters, order and page',
      () async {
        final executor = RecordingExecutor(
          const PostgrestTableResult(data: bookRows),
        );

        final books = await client
            .table(Books.table, executor: executor)
            .selectOnly([Books.id, Books.title])
            .where(Books.id.gt(1))
            .where(Books.title.eq('a'))
            .order(Books.title.desc())
            .range(10, 19);

        final request = executor.onlyRequest;
        expect(request.table.name, 'books');
        expect(request.schema, isNull);
        expect(request.operation, PostgrestTableOperation.select);
        expect(request.shape, PostgrestResultShape.rows);
        expect(request.columns.map((column) => column.expression), [
          'id',
          'title',
        ]);
        // ignore: invalid_use_of_internal_member
        expect(request.filter!.queryParameters, [
          (key: 'id', value: 'gt.1'),
          (key: 'title', value: 'eq.a'),
        ]);
        expect(request.orderings.single.orderKey, 'title.desc');
        expect(request.offset, 10);
        expect(request.limit, 10);
        expect(books.map((book) => book.read(Books.title)), ['a', 'b']);
      },
    );

    test('carries the request options from every phase', () async {
      final executor = RecordingExecutor(
        const PostgrestTableResult(data: bookRows),
      );
      final abortSignal = Completer<void>().future;

      await client
          .table(Books.table, executor: executor)
          .setHeader('X-Query', 'query')
          .retry(enabled: false)
          .select()
          .requestTimeout(const Duration(seconds: 3))
          .order(Books.title)
          .abortSignal(abortSignal)
          .setHeader('X-Transform', 'transform');

      final options = executor.onlyRequest.options;
      expect(options.headers, {
        'X-Query': 'query',
        'X-Transform': 'transform',
      });
      expect(options.retryEnabled, isFalse);
      expect(options.requestTimeout, const Duration(seconds: 3));
      expect(options.abortSignal, same(abortSignal));
    });

    test('has no request options unless one is set', () async {
      final executor = RecordingExecutor(
        const PostgrestTableResult(data: bookRows),
      );

      await client.table(Books.table, executor: executor).select();

      final options = executor.onlyRequest.options;
      expect(options.headers, isEmpty);
      expect(options.retryEnabled, isNull);
      expect(options.requestTimeout, isNull);
      expect(options.abortSignal, isNull);
    });

    test('carries the schema of the client', () async {
      final executor = RecordingExecutor(
        const PostgrestTableResult(data: <Map<String, dynamic>>[]),
      );

      await client
          .schema('library')
          .table(Books.table, executor: executor)
          .select();

      expect(executor.onlyRequest.schema, 'library');
    });

    test('an embedded scope is kept apart from the table page', () async {
      final executor = RecordingExecutor(
        const PostgrestTableResult(data: <Map<String, dynamic>>[]),
      );

      await client
          .table(Books.table, executor: executor)
          .selectOnly([Books.reviews.select()])
          .limit(5)
          .embedded(
            Books.reviews,
            (reviews) => reviews.order(Reviews.rating.desc()).range(2, 3),
          );

      final request = executor.onlyRequest;
      expect(request.limit, 5);
      final scope = request.embeddedScopes.single;
      expect(scope.relation, same(Books.reviews));
      expect(scope.orderings.single.orderKey, 'rating.desc');
      expect(scope.rowOffset, 2);
      expect(scope.rowLimit, 2);
      expect(scope.scopes, isEmpty);
    });

    test('single converts the one returned row', () async {
      final executor = RecordingExecutor(
        const PostgrestTableResult(data: {'id': 1, 'title': 'a'}),
      );

      final Book book = await client
          .table(Books.table, executor: executor)
          .select()
          .single();

      expect(executor.onlyRequest.shape, PostgrestResultShape.single);
      expect(book.title, 'a');
    });

    test('maybeSingle converts a missing row into null', () async {
      final executor = RecordingExecutor();

      final Book? book = await client
          .table(Books.table, executor: executor)
          .select()
          .maybeSingle();

      expect(executor.onlyRequest.shape, PostgrestResultShape.maybeSingle);
      expect(book == null, isTrue);
    });

    test('a mutation carries its payload and asks nothing back', () async {
      final executor = RecordingExecutor();

      await client
          .table(Books.table, executor: executor)
          .update(BookUpdate(title: 'b'))
          .where(Books.id.eq(1));

      final request = executor.onlyRequest;
      expect(request.operation, PostgrestTableOperation.update);
      expect(request.payload, {'title': 'b'});
      expect(request.shape, PostgrestResultShape.none);
      expect(request.returning, isFalse);
      expect(request.filter!.comparison!.operator, PostgrestFilterOperator.eq);
    });

    test('a trailing select on a mutation asks the rows back', () async {
      final executor = RecordingExecutor(
        const PostgrestTableResult(data: bookRows),
      );

      final books = await client
          .table(Books.table, executor: executor)
          .insertAll([BookInsert(title: 'a'), BookInsert(title: 'b')])
          .selectOnly([Books.id]);

      final request = executor.onlyRequest;
      expect(request.operation, PostgrestTableOperation.insert);
      expect(request.payload, [
        {'title': 'a'},
        {'title': 'b'},
      ]);
      expect(request.shape, PostgrestResultShape.rows);
      expect(request.returning, isTrue);
      expect(request.columns.single.expression, 'id');
      expect(books.length, 2);
    });

    test('upsert carries the conflict target and flags', () async {
      final executor = RecordingExecutor();

      await client
          .table(Books.table, executor: executor)
          .upsert(
            BookInsert(title: 'a'),
            onConflict: [Books.title],
            ignoreDuplicates: true,
          );

      final request = executor.onlyRequest;
      expect(request.operation, PostgrestTableOperation.upsert);
      expect(request.onConflict!.single.name, 'title');
      expect(request.ignoreDuplicates, isTrue);
    });

    test('count reads the count of the result', () async {
      final executor = RecordingExecutor(
        const PostgrestTableResult(count: 7),
      );

      final int count = await client
          .table(Books.table, executor: executor)
          .count(CountOption.estimated);

      expect(executor.onlyRequest.operation, PostgrestTableOperation.count);
      expect(executor.onlyRequest.countOption, CountOption.estimated);
      expect(count, 7);
    });

    test('a counted select wraps rows and count', () async {
      final executor = RecordingExecutor(
        const PostgrestTableResult(data: bookRows, count: 12),
      );

      final response = await client
          .table(Books.table, executor: executor)
          .select()
          .count();

      expect(executor.onlyRequest.countOption, CountOption.exact);
      expect(response.count, 12);
      expect(response.data.map((book) => book.id), [1, 2]);
    });

    test('csv, head and explain set their shapes', () async {
      final executor = RecordingExecutor(
        const PostgrestTableResult(data: 'id,title'),
      );
      final builder = client.table(Books.table, executor: executor).select();

      await builder.csv();
      await builder.head();
      await builder.explain(analyze: true);

      expect(executor.requests.map((request) => request.shape), [
        PostgrestResultShape.csv,
        PostgrestResultShape.head,
        PostgrestResultShape.explain,
      ]);
      expect(executor.requests.last.explainOptions!.analyze, isTrue);
    });

    test('an empty column list is rejected when select is called', () {
      expect(
        () => client
            .table(Books.table, executor: RecordingExecutor())
            .selectOnly([]),
        throwsArgumentError,
      );
    });

    test('the request copies the collections it is given', () {
      final columns = <PostgrestColumnExpression<Object?, Object>>[Books.id];
      final request = PostgrestTableRequest(
        table: Books.table,
        operation: PostgrestTableOperation.select,
        columns: columns,
      );

      columns.clear();

      expect(request.columns, hasLength(1));
      expect(() => request.columns.clear(), throwsUnsupportedError);
      expect(() => request.orderings.clear(), throwsUnsupportedError);
    });

    test('asStream delivers the result to a listener added later', () async {
      final stream = client
          .table(
            Books.table,
            executor: RecordingExecutor(
              const PostgrestTableResult(data: bookRows),
            ),
          )
          .select()
          .asStream();

      await Future<void>.delayed(Duration.zero);

      expect(await stream.first, hasLength(2));
    });

    test('asStream forwards an executor failure', () async {
      final stream = client
          .table(Books.table, executor: const _FailingExecutor())
          .select()
          .asStream();

      await expectLater(stream, emitsError(isA<StateError>()));
    });

    test('a builder is a value: reuse does not leak steps', () async {
      final executor = RecordingExecutor(
        const PostgrestTableResult(data: <Map<String, dynamic>>[]),
      );
      final base = client.table(Books.table, executor: executor).select();

      await base.where(Books.id.eq(1));
      await base.order(Books.title.asc());

      expect(executor.requests[0].filter, isNotNull);
      expect(executor.requests[0].orderings, isEmpty);
      expect(executor.requests[1].filter, isNull);
      expect(executor.requests[1].orderings, hasLength(1));
    });
  });

  group('PostgrestHttpTableExecutor', () {
    test('sends what the untyped builder sends for the same query', () async {
      await client
          .table(Books.table)
          .selectOnly([Books.id, Books.title])
          .where(Books.id.gt(1) | Books.title.eq('a'))
          .order(Books.title.desc().nullsLast())
          .range(10, 19);
      await client
          .from('books')
          .select('id,title')
          .or('id.gt.1,title.eq.a')
          .order('title', ascending: false, nullsFirst: false)
          .range(10, 19);

      final typed = httpClient.requests[0];
      final untyped = httpClient.requests[1];
      expect(typed.url.queryParameters, untyped.url.queryParameters);
      expect(typed.method, untyped.method);
    });

    test('lists typed-api in X-Client-Info, unlike the untyped API', () async {
      await client.table(Books.table).select();
      await client.from('books').select();

      final clientInfo = client.headers['X-Client-Info'];
      expect(
        httpClient.requests[0].headers['X-Client-Info'],
        '$clientInfo; features=typed-api',
      );
      expect(httpClient.requests[1].headers['X-Client-Info'], clientInfo);
    });

    test('lists typed-api in an X-Client-Info set on the request', () async {
      await client
          .table(Books.table)
          .select()
          .setHeader('x-client-info', 'custom/1.0');

      expect(
        httpClient.requests.single.headers['X-Client-Info'],
        'custom/1.0; features=typed-api',
      );
    });

    test('lets the result shape set the Accept header', () async {
      httpClient.stub(bookRows.first, path: '/books');

      await client
          .table(Books.table)
          .select()
          .setHeader('Accept', 'application/json')
          .single();

      expect(
        httpClient.requests.last.headers['Accept'],
        'application/vnd.pgrst.object+json',
      );
    });

    test('renders an offset without a limit', () async {
      await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.select,
          offset: 5,
        ),
      );

      final parameters = httpClient.requests.single.queryParameters;
      expect(parameters['offset'], '5');
      expect(parameters.containsKey('limit'), isFalse);
    });

    test('renders the embedded scopes of a recorded request', () async {
      final recorder = RecordingExecutor(
        const PostgrestTableResult(data: <Map<String, dynamic>>[]),
      );
      await client
          .table(Books.table, executor: recorder)
          .selectOnly([Books.reviews.select()])
          .embedded(Books.reviews, (reviews) => reviews.range(3, 4));

      await PostgrestHttpTableExecutor(client).execute(recorder.onlyRequest);

      final parameters = httpClient.requests.single.queryParameters;
      expect(parameters['reviews.offset'], '3');
      expect(parameters['reviews.limit'], '2');
    });

    test('a request without a schema keeps the schema of the client', () async {
      await PostgrestHttpTableExecutor(client.schema('library')).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.select,
        ),
      );

      expect(httpClient.requests.single.headers['Accept-Profile'], 'library');
    });

    test('rejects a filter on an insert instead of dropping it', () {
      final request = PostgrestTableRequest(
        table: Books.table,
        operation: PostgrestTableOperation.insert,
        payload: const {'title': 'c'},
        filter: Books.id.eq(1),
      );

      expect(
        () => PostgrestHttpTableExecutor(client).execute(request),
        throwsArgumentError,
      );
      expect(httpClient.requests, isEmpty);
    });

    test('renders a returning select on a mutation', () async {
      httpClient
        ..reset()
        ..stub([
          {'id': 3, 'title': 'c'},
        ]);

      final books = await client
          .table(Books.table)
          .insert(BookInsert(title: 'c'))
          .selectOnly([Books.id]);

      final request = httpClient.requests.single;
      expect(request.method, 'POST');
      expect(request.headers['Prefer'], contains('return=representation'));
      expect(request.queryParameters['select'], 'id');
      expect(books.single.read(Books.id), 3);
    });

    test('scopes the request to the schema of the request', () async {
      await client.schema('library').table(Books.table).select();

      expect(httpClient.requests.single.headers['Accept-Profile'], 'library');
    });

    test('renders a count only request as HEAD', () async {
      httpClient
        ..reset()
        ..stub(null, headers: {'content-range': '0-1/2'});

      final int count = await client.table(Books.table).count();

      final request = httpClient.requests.single;
      expect(request.method, 'HEAD');
      expect(request.headers['Prefer'], contains('count=exact'));
      expect(count, 2);
    });
  });

  group('attempt observer', () {
    PostgrestRequestOptions observing(
      List<PostgrestAttempt> attempts, {
      List<int>? statusCodes,
      Map<String, String> headers = const {},
    }) => PostgrestRequestOptions(
      attemptObservers: [
        (attempt, send) async {
          attempts.add(attempt);
          final statusCode = await send(headers: headers);
          statusCodes?.add(statusCode);
        },
      ],
    );

    test('sees the method, the redacted URL and the status code', () async {
      final attempts = <PostgrestAttempt>[];
      final statusCodes = <int>[];

      await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.select,
          columns: [Books.id, Books.title],
          filter: Books.title.eq('secret'),
          orderings: [Books.id.asc()],
          limit: 10,
          offset: 20,
          options: observing(attempts, statusCodes: statusCodes),
        ),
      );

      final attempt = attempts.single;
      expect(attempt.method, HttpMethod.get);
      expect(attempt.resendCount, 0);
      expect(attempt.url.path, '/rest/v1/books');
      expect(attempt.url.queryParameters, {
        'select': 'id,title',
        'title': 'REDACTED',
        'order': 'id.asc',
        'limit': '10',
        'offset': '20',
      });
      expect(statusCodes, [200]);
      expect(
        httpClient.requests.single.queryParameters['title'],
        'eq.secret',
      );
    });

    test('redacts the arguments of a read-only function call', () async {
      final attempts = <PostgrestAttempt>[];
      const scores = PostgrestTable<Book, Never, Never>(
        'get_scores',
        Book.new,
        primaryKey: [],
      );

      await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: scores,
          operation: PostgrestTableOperation.rpc,
          payload: {'player': 'alice'},
          readOnly: true,
          options: observing(attempts),
        ),
      );

      final attempt = attempts.single;
      expect(attempt.method, HttpMethod.get);
      expect(attempt.url.path, '/rest/v1/rpc/get_scores');
      expect(attempt.url.queryParameters, {'player': 'REDACTED'});
    });

    test('adds the headers the observer sends without replacing any', () async {
      await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.select,
          options: observing(
            [],
            headers: {'traceparent': 'trace', 'Accept-Profile': 'other'},
          ).copyWith(headers: {'Accept-Profile': 'library'}),
        ),
      );

      final headers = httpClient.requests.single.headers;
      expect(headers['traceparent'], 'trace');
      expect(headers['Accept-Profile'], 'library');
    });

    test(
      'is called once for each attempt of a retried request',
      () => runWithRetryJitter(0, () async {
        httpClient.stubStatuses([503, 200], body: bookRows);
        final attempts = <PostgrestAttempt>[];
        final statusCodes = <int>[];

        await PostgrestHttpTableExecutor(client).execute(
          PostgrestTableRequest(
            table: Books.table,
            operation: PostgrestTableOperation.select,
            options: observing(attempts, statusCodes: statusCodes),
          ),
        );

        expect(attempts.map((attempt) => attempt.resendCount), [0, 1]);
        expect(statusCodes, [503, 200]);
      }),
    );

    test('sees the error of an attempt that fails', () async {
      httpClient.stubError(Exception('offline'));
      Object? seen;

      final result = PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.insert,
          payload: {'title': 'a'},
          options: PostgrestRequestOptions(
            attemptObservers: [
              (attempt, send) async {
                try {
                  await send();
                } catch (error) {
                  seen = error;
                  rethrow;
                }
              },
            ],
          ),
        ),
      );

      await expectLater(result, throwsA(isA<PostgrestTransportException>()));
      expect(seen, isA<PostgrestTransportException>());
    });

    test('cannot fail a request by throwing after sending it', () async {
      final result = await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.select,
          options: PostgrestRequestOptions(
            attemptObservers: [
              (attempt, send) async {
                await send();
                throw StateError('observer bug');
              },
            ],
          ),
        ),
      );

      expect(result.data, bookRows);
    });

    test('sends the attempt itself when the observer does not', () async {
      final result = await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.select,
          options: PostgrestRequestOptions(
            attemptObservers: [
              (attempt, send) => throw StateError('observer bug'),
            ],
          ),
        ),
      );

      expect(result.data, bookRows);
      expect(httpClient.requests, hasLength(1));
    });

    test('does not send twice when the observer sends after failing', () async {
      final late = Completer<Object>();

      final result = await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.insert,
          payload: {'title': 'a'},
          options: PostgrestRequestOptions(
            attemptObservers: [
              (attempt, send) {
                Timer.run(
                  () => send().then(late.complete, onError: late.complete),
                );
                throw StateError('observer bug');
              },
            ],
          ),
        ),
      );

      expect(result, isA<PostgrestTableResult>());
      expect(await late.future, isA<StateError>());
      expect(httpClient.requests, hasLength(1));
    });

    test('sends the attempt when the observer waits before sending', () async {
      final ready = Completer<void>();
      Object? late;

      final result = await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.select,
          options: PostgrestRequestOptions(
            attemptObservers: [
              (attempt, send) async {
                await ready.future;
                try {
                  await send();
                } catch (error) {
                  late = error;
                }
              },
            ],
          ),
        ),
      );
      ready.complete();
      await pumpEventQueue();

      expect(result.data, bookRows);
      expect(late, isA<StateError>());
      expect(httpClient.requests, hasLength(1));
    });

    test('does not send twice when an inner observer reenters', () async {
      PostgrestAttemptSend? outerSend;
      Object? reentry;

      await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.insert,
          payload: {'title': 'a'},
          options: PostgrestRequestOptions(
            attemptObservers: [
              (attempt, send) async {
                outerSend = send;
                await send();
              },
              (attempt, send) async {
                final again = outerSend!().then<void>(
                  (_) {},
                  onError: (Object error) => reentry = error,
                );
                await send();
                await again;
              },
            ],
          ),
        ),
      );
      await pumpEventQueue();

      expect(reentry, isA<StateError>());
      expect(httpClient.requests, hasLength(1));
    });

    test('does not wait for the observer once the attempt settled', () async {
      final result = await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.select,
          options: PostgrestRequestOptions(
            attemptObservers: [
              (attempt, send) async {
                await send();
                await Completer<void>().future;
              },
            ],
          ),
        ),
      );

      expect(result.data, bookRows);
    });

    test('passes the attempt through every observer in order', () async {
      final calls = <String>[];
      PostgrestAttemptObserver named(String name) => (attempt, send) async {
        calls.add('$name before');
        await send(headers: {'x-$name': 'yes'});
        calls.add('$name after');
      };

      await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.select,
          options: PostgrestRequestOptions(
            attemptObservers: [named('outer'), named('inner')],
          ),
        ),
      );

      expect(calls, [
        'outer before',
        'inner before',
        'inner after',
        'outer after',
      ]);
      final headers = httpClient.requests.single.headers;
      expect(headers['x-outer'], 'yes');
      expect(headers['x-inner'], 'yes');
    });

    test('keeps the status code of an inner observer when an outer one '
        'fails', () async {
      var statusCode = 0;

      final result = await PostgrestHttpTableExecutor(client).execute(
        PostgrestTableRequest(
          table: Books.table,
          operation: PostgrestTableOperation.select,
          options: PostgrestRequestOptions(
            attemptObservers: [
              (attempt, send) async {
                await send();
                throw StateError('observer bug');
              },
              (attempt, send) async => statusCode = await send(),
            ],
          ),
        ),
      );

      expect(result.data, bookRows);
      expect(statusCode, 200);
    });

    test('is set by an executor wrapping the HTTP executor', () async {
      final attempts = <PostgrestAttempt>[];

      await client
          .table(
            Books.table,
            executor: _ObservingExecutor(
              PostgrestHttpTableExecutor(client),
              observing(attempts),
            ),
          )
          .select()
          .where(Books.id.eq(1));

      expect(attempts.single.url.queryParameters['id'], 'REDACTED');
    });
  });
}
