// ignore_for_file: experimental_member_use

import 'dart:async';

import 'package:supabase/supabase.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late MockSupabaseHttpClient httpClient;
  late MockRealtimeTransport realtime;
  late SupabaseClient supabase;

  setUp(() {
    httpClient = MockSupabaseHttpClient();
    realtime = MockRealtimeTransport();
    supabase = testSupabaseClient(
      httpClient: httpClient,
      realtimeTransport: realtime.call,
    );
  });

  tearDown(() async {
    await supabase.removeAllChannels();
    await supabase.dispose();
  });

  Future<void> waitFor(bool Function() condition) async {
    while (!condition()) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<List<SupabaseStreamEvent>> listenToTodosByPriority({
    required bool ascending,
  }) async {
    final snapshots = <SupabaseStreamEvent>[];
    final subscription = supabase
        .from('todos')
        .stream(primaryKey: ['id'])
        .order('priority', ascending: ascending)
        .listen(snapshots.add);
    addTearDown(subscription.cancel);
    await waitFor(
      () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
    );
    return snapshots;
  }

  test('an ascending order keeps null values last', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'priority': 1},
        {'id': 2, 'priority': null},
      ],
    );
    final snapshots = await listenToTodosByPriority(ascending: true);

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.insert,
      newRecord: {'id': 3, 'priority': 0},
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last, [
      {'id': 3, 'priority': 0},
      {'id': 1, 'priority': 1},
      {'id': 2, 'priority': null},
    ]);
  });

  test('a descending order puts null values first', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'priority': 5},
        {'id': 2, 'priority': 1},
      ],
    );
    final snapshots = await listenToTodosByPriority(ascending: false);

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.insert,
      newRecord: {'id': 3, 'priority': null},
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last, [
      {'id': 3, 'priority': null},
      {'id': 1, 'priority': 5},
      {'id': 2, 'priority': 1},
    ]);
  });

  test('an ordered stream refills its limit when a row is deleted', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'priority': 1},
      ],
    );
    final snapshots = <SupabaseStreamEvent>[];
    final refilled = Completer<SupabaseStreamEvent>();
    final subscription = supabase
        .from('todos')
        .stream(primaryKey: ['id'])
        .order('priority', ascending: true)
        .limit(1)
        .listen((rows) {
          snapshots.add(rows);
          if (snapshots.length == 3) refilled.complete(rows);
        });
    addTearDown(subscription.cancel);
    await waitFor(
      () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
    );
    expect(snapshots.last.single['id'], 1);

    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 2, 'priority': 2},
      ],
    );
    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.delete,
      oldRecord: {'id': 1},
    );

    expect(await refilled.future.timeout(Duration(seconds: 5)), [
      {'id': 2, 'priority': 2},
    ]);
    expect(snapshots[1], isEmpty);
  });

  test(
    'a buffered insert does not hide the need to refill a deletion',
    () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 3, 'priority': 3},
        ],
      );
      httpClient.stubHandler(
        (request) async {
          realtime
            ..emitPostgresChange(
              table: 'todos',
              event: PostgresChangeEvent.delete,
              oldRecord: {'id': 2},
            )
            ..emitPostgresChange(
              table: 'todos',
              event: PostgresChangeEvent.insert,
              newRecord: {'id': 4, 'priority': 4},
            );
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return jsonResponse([
            {'id': 2, 'priority': 2},
          ]);
        },
        path: '/rest/v1/todos',
        times: 1,
      );

      final snapshots = await supabase
          .from('todos')
          .stream(primaryKey: ['id'])
          .order('priority', ascending: true)
          .limit(1)
          .take(2)
          .toList()
          .timeout(const Duration(seconds: 5));
      expect(snapshots, [
        [
          {'id': 4, 'priority': 4},
        ],
        [
          {'id': 3, 'priority': 3},
        ],
      ]);
    },
  );

  test(
    'deleting a visible row refills a limit with off-screen cached rows',
    () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1, 'priority': 1},
        ],
      );
      final snapshots = <SupabaseStreamEvent>[];
      final refilled = Completer<SupabaseStreamEvent>();
      final subscription = supabase
          .from('todos')
          .stream(primaryKey: ['id'])
          .order('priority', ascending: true)
          .limit(1)
          .listen((rows) {
            snapshots.add(rows);
            if (snapshots.length == 4) refilled.complete(rows);
          });
      addTearDown(subscription.cancel);
      await waitFor(
        () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
      );
      realtime.emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.insert,
        newRecord: {'id': 4, 'priority': 4},
      );
      await waitFor(() => snapshots.length == 2);
      expect(snapshots.last.single['id'], 1);

      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 2, 'priority': 2},
        ],
      );
      realtime.emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.delete,
        oldRecord: {'id': 1},
      );
      expect(await refilled.future.timeout(const Duration(seconds: 5)), [
        {'id': 2, 'priority': 2},
      ]);
    },
  );

  test('deleting a row outside the limit does not refetch', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'priority': 1},
      ],
    );
    final snapshots = <SupabaseStreamEvent>[];
    final subscription = supabase
        .from('todos')
        .stream(primaryKey: ['id'])
        .order('priority', ascending: true)
        .limit(1)
        .listen(snapshots.add);
    addTearDown(subscription.cancel);
    await waitFor(
      () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
    );
    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.insert,
      newRecord: {'id': 4, 'priority': 4},
    );
    await waitFor(() => snapshots.length == 2);

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.delete,
      oldRecord: {'id': 4},
    );
    await waitFor(() => snapshots.length == 3);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(snapshots.last, [
      {'id': 1, 'priority': 1},
    ]);
    expect(httpClient.requestsTo('/rest/v1/todos'), hasLength(1));
  });

  test(
    'an update that moves a visible row out of the limit refills it',
    () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1, 'priority': 1},
        ],
      );
      final snapshots = <SupabaseStreamEvent>[];
      final refilled = Completer<SupabaseStreamEvent>();
      final subscription = supabase
          .from('todos')
          .stream(primaryKey: ['id'])
          .order('priority', ascending: true)
          .limit(1)
          .listen((rows) {
            snapshots.add(rows);
            if (snapshots.length == 3) refilled.complete(rows);
          });
      addTearDown(subscription.cancel);
      await waitFor(
        () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
      );

      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 2, 'priority': 2},
        ],
      );
      realtime.emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.update,
        newRecord: {'id': 1, 'priority': 9},
        oldRecord: {'id': 1},
      );

      expect(await refilled.future.timeout(const Duration(seconds: 5)), [
        {'id': 2, 'priority': 2},
      ]);
    },
  );

  test('an update of the primary key that moves a visible row out of the limit '
      'refills it', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'priority': 1},
      ],
    );
    final snapshots = <SupabaseStreamEvent>[];
    final refilled = Completer<SupabaseStreamEvent>();
    final subscription = supabase
        .from('todos')
        .stream(primaryKey: ['id'])
        .order('id', ascending: true)
        .limit(1)
        .listen((rows) {
          snapshots.add(rows);
          if (snapshots.length == 3) refilled.complete(rows);
        });
    addTearDown(subscription.cancel);
    await waitFor(
      () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
    );

    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 2, 'priority': 2},
      ],
    );
    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.update,
      newRecord: {'id': 9, 'priority': 1},
      oldRecord: {'id': 1},
    );

    expect(await refilled.future.timeout(const Duration(seconds: 5)), [
      {'id': 2, 'priority': 2},
    ]);
  });

  test(
    'an update that keeps a row inside the limit does not refetch',
    () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1, 'priority': 1},
          {'id': 2, 'priority': 2},
          {'id': 3, 'priority': 5},
        ],
      );
      final snapshots = <SupabaseStreamEvent>[];
      final subscription = supabase
          .from('todos')
          .stream(primaryKey: ['id'])
          .order('priority', ascending: true)
          .limit(3)
          .listen(snapshots.add);
      addTearDown(subscription.cancel);
      await waitFor(
        () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
      );

      realtime.emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.update,
        newRecord: {'id': 1, 'priority': 4},
        oldRecord: {'id': 1},
      );
      await waitFor(() => snapshots.length == 2);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(snapshots.last, [
        {'id': 2, 'priority': 2},
        {'id': 1, 'priority': 4},
        {'id': 3, 'priority': 5},
      ]);
      expect(httpClient.requestsTo('/rest/v1/todos'), hasLength(1));
    },
  );

  test(
    'a buffered update that moves a row out of the limit refills it',
    () async {
      httpClient
        ..stubTable(
          'todos',
          rows: [
            {'id': 2, 'priority': 2},
          ],
        )
        ..stubHandler(
          (request) async {
            realtime.emitPostgresChange(
              table: 'todos',
              event: PostgresChangeEvent.update,
              newRecord: {'id': 1, 'priority': 9},
              oldRecord: {'id': 1},
            );
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return jsonResponse([
              {'id': 1, 'priority': 1},
            ]);
          },
          path: '/rest/v1/todos',
          times: 1,
        );

      final snapshots = await supabase
          .from('todos')
          .stream(primaryKey: ['id'])
          .order('priority', ascending: true)
          .limit(1)
          .take(2)
          .toList()
          .timeout(const Duration(seconds: 5));
      expect(snapshots.last, [
        {'id': 2, 'priority': 2},
      ]);
    },
  );

  test(
    'buffered updates that chain a primary key out of the limit refill it',
    () async {
      httpClient
        ..stubTable(
          'todos',
          rows: [
            {'id': 5, 'priority': 5},
            {'id': 6, 'priority': 6},
          ],
        )
        ..stubHandler(
          (request) async {
            realtime
              ..emitPostgresChange(
                table: 'todos',
                event: PostgresChangeEvent.update,
                newRecord: {'id': 2, 'priority': 1},
                oldRecord: {'id': 1},
              )
              ..emitPostgresChange(
                table: 'todos',
                event: PostgresChangeEvent.update,
                newRecord: {'id': 9, 'priority': 1},
                oldRecord: {'id': 2},
              );
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return jsonResponse([
              {'id': 1, 'priority': 1},
              {'id': 5, 'priority': 5},
            ]);
          },
          path: '/rest/v1/todos',
          times: 1,
        );

      final snapshots = await supabase
          .from('todos')
          .stream(primaryKey: ['id'])
          .order('id', ascending: true)
          .limit(2)
          .take(2)
          .toList()
          .timeout(const Duration(seconds: 5));
      expect(snapshots.last, [
        {'id': 5, 'priority': 5},
        {'id': 6, 'priority': 6},
      ]);
    },
  );

  test('a stream limited to no rows ignores changes', () async {
    httpClient.stubTable('todos', rows: []);
    final snapshots = <SupabaseStreamEvent>[];
    final subscription = supabase
        .from('todos')
        .stream(primaryKey: ['id'])
        .order('priority', ascending: true)
        .limit(0)
        .listen(snapshots.add);
    addTearDown(subscription.cancel);
    await waitFor(
      () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
    );

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.insert,
      newRecord: {'id': 1, 'priority': 1},
    );
    await waitFor(() => snapshots.length == 2);

    expect(snapshots.last, isEmpty);
  });

  test('a failed refill keeps buffered deletions visible', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'priority': 1},
      ],
    );
    final snapshots = <SupabaseStreamEvent>[];
    final failed = Completer<Object>();
    final subscription = supabase
        .from('todos')
        .stream(primaryKey: ['id'])
        .order('priority', ascending: true)
        .limit(1)
        .listen(snapshots.add, onError: failed.complete);
    addTearDown(subscription.cancel);
    await waitFor(
      () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
    );

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.insert,
      newRecord: {'id': 4, 'priority': 4},
    );
    await waitFor(() => snapshots.length == 2);

    final fetching = Completer<void>();
    final failRefill = Completer<void>();
    httpClient
      ..stubTable(
        'todos',
        rows: [
          {'id': 2, 'priority': 2},
        ],
      )
      ..stubHandler(
        (_) async {
          fetching.complete();
          await failRefill.future;
          return jsonResponse({
            'message': 'Temporary failure',
          }, statusCode: 503);
        },
        path: '/rest/v1/todos',
        times: 1,
      );
    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.delete,
      oldRecord: {'id': 1},
    );
    await fetching.future.timeout(const Duration(seconds: 5));
    await waitFor(() => snapshots.last.single['id'] == 4);
    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.delete,
      oldRecord: {'id': 4},
    );
    await Future<void>.delayed(Duration.zero);
    failRefill.complete();

    expect(
      await failed.future.timeout(const Duration(seconds: 5)),
      isA<PostgrestException>(),
    );
    await Future<void>.delayed(Duration.zero);
    expect(snapshots.last, isEmpty);
    await waitFor(() => snapshots.last.firstOrNull?['id'] == 2);
  });

  test('booleans sort false before true', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'priority': true},
      ],
    );
    final snapshots = await listenToTodosByPriority(ascending: true);

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.insert,
      newRecord: {'id': 2, 'priority': false},
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last, [
      {'id': 2, 'priority': false},
      {'id': 1, 'priority': true},
    ]);
  });

  test('null values do not unsort the rows around them', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        for (var id = 1; id <= 100; id++) {'id': id, 'priority': id},
        {'id': 101, 'priority': null},
        {'id': 102, 'priority': null},
        {'id': 103, 'priority': null},
      ],
    );
    final snapshots = await listenToTodosByPriority(ascending: true);

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.insert,
      newRecord: {'id': 104, 'priority': 0},
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last.map((row) => row['priority']), [
      for (var priority = 0; priority <= 100; priority++) priority,
      null,
      null,
      null,
    ]);
  });

  test('a change does not reorder rows with the same order value', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        for (var id = 1; id <= 40; id++) {'id': id, 'priority': 1},
      ],
    );
    final snapshots = await listenToTodosByPriority(ascending: true);
    final ids = [for (var id = 1; id <= 40; id++) id];
    expect(snapshots.last.map((row) => row['id']), ids);

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.update,
      newRecord: {'id': 5, 'priority': 1, 'done': true},
      oldRecord: {'id': 5},
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last.map((row) => row['id']), ids);
  });

  test('a second order column breaks ties of the first', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'priority': 1, 'title': 'b'},
        {'id': 2, 'priority': 2, 'title': 'a'},
      ],
    );
    final snapshots = <SupabaseStreamEvent>[];
    final subscription = supabase
        .from('todos')
        .stream(primaryKey: ['id'])
        .order('priority')
        .order('title', ascending: false)
        .listen(snapshots.add);
    addTearDown(subscription.cancel);
    await waitFor(
      () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
    );

    realtime
      ..emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.insert,
        newRecord: {'id': 3, 'priority': 1, 'title': 'c'},
      )
      ..emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.insert,
        newRecord: {'id': 4, 'priority': 1, 'title': 'a'},
      );

    await waitFor(() => snapshots.length == 3);
    expect(snapshots.last.map((row) => row['id']), [3, 1, 4, 2]);
    expect(
      httpClient.requestsTo('/rest/v1/todos').single.url.queryParameters,
      containsPair('order', 'priority.asc,title.desc'),
    );
  });

  test('a column that cannot be compared locally keeps the server order of '
      'the later columns', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {
          'id': 2,
          'tags': ['a'],
          'data': {'rank': 'a'},
        },
        {
          'id': 1,
          'tags': ['b'],
          'data': {'rank': 'b'},
        },
      ],
    );
    final byTags = <SupabaseStreamEvent>[];
    final byRank = <SupabaseStreamEvent>[];
    final subscriptions = [
      supabase
          .from('todos')
          .stream(primaryKey: ['id'])
          .order('tags')
          .order('id')
          .listen(byTags.add),
      supabase
          .from('todos')
          .stream(primaryKey: ['id'])
          .order('data->>rank')
          .order('id')
          .listen(byRank.add),
    ];
    for (final subscription in subscriptions) {
      addTearDown(subscription.cancel);
    }

    await waitFor(() => byTags.isNotEmpty && byRank.isNotEmpty);
    expect(byTags.single.map((row) => row['id']), [2, 1]);
    expect(byRank.single.map((row) => row['id']), [2, 1]);
  });

  test('equal array values fall through to the next order column', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {
          'id': 1,
          'tags': ['a'],
        },
        {
          'id': 2,
          'tags': ['a'],
        },
      ],
    );
    final snapshots = <SupabaseStreamEvent>[];
    final subscription = supabase
        .from('todos')
        .stream(primaryKey: ['id'])
        .order('tags')
        .order('id')
        .listen(snapshots.add);
    addTearDown(subscription.cancel);
    await waitFor(
      () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
    );

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.insert,
      newRecord: {
        'id': 0,
        'tags': ['a'],
      },
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last.map((row) => row['id']), [0, 1, 2]);
  });

  group('typed order', () {
    Future<List<List<_Todo>>> listenToTypedTodos(
      PostgrestColumnOrdering<_Todo> ordering,
    ) async {
      final snapshots = <List<_Todo>>[];
      final subscription = supabase
          .table(_Todos.table)
          .stream(primaryKey: [_Todos.id])
          .order(ordering)
          .listen(snapshots.add);
      addTearDown(subscription.cancel);
      await waitFor(
        () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
      );
      return snapshots;
    }

    test('takes the direction from the ordering', () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1, 'priority': 5},
          {'id': 2, 'priority': 1},
        ],
      );
      final snapshots = await listenToTypedTodos(_Todos.priority.desc());

      realtime.emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.insert,
        newRecord: {'id': 3, 'priority': 3},
      );

      await waitFor(() => snapshots.length == 2);
      expect(snapshots.last.map((todo) => todo.id), [1, 3, 2]);
      expect(
        httpClient.requestsTo('/rest/v1/todos').single.url.queryParameters,
        containsPair('order', 'priority.desc'),
      );
    });

    test('a bare column sorts ascending', () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1, 'priority': 1},
          {'id': 2, 'priority': 5},
        ],
      );
      final snapshots = await listenToTypedTodos(_Todos.priority);

      realtime.emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.insert,
        newRecord: {'id': 3, 'priority': 3},
      );

      await waitFor(() => snapshots.length == 2);
      expect(snapshots.last.map((todo) => todo.id), [1, 3, 2]);
      expect(
        httpClient.requestsTo('/rest/v1/todos').single.url.queryParameters,
        containsPair('order', 'priority.asc'),
      );
    });

    test('a second ordering breaks ties of the first', () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1, 'priority': 1},
          {'id': 2, 'priority': 5},
        ],
      );
      final snapshots = <List<_Todo>>[];
      final subscription = supabase
          .table(_Todos.table)
          .stream(primaryKey: [_Todos.id])
          .order(_Todos.priority)
          .order(_Todos.id.desc())
          .listen(snapshots.add);
      addTearDown(subscription.cancel);
      await waitFor(
        () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
      );

      realtime.emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.insert,
        newRecord: {'id': 3, 'priority': 1},
      );

      await waitFor(() => snapshots.length == 2);
      expect(snapshots.last.map((todo) => todo.id), [3, 1, 2]);
      expect(
        httpClient.requestsTo('/rest/v1/todos').single.url.queryParameters,
        containsPair('order', 'priority.asc,id.desc'),
      );
    });

    test('a null placement or a computed field is no column ordering', () {
      expect(
        _Todos.priority.desc().nullsLast(),
        isNot(isA<PostgrestColumnOrdering<_Todo>>()),
      );
      expect(
        _Todos.priority.nullsFirst(),
        isNot(isA<PostgrestColumnOrdering<_Todo>>()),
      );
      expect(_Todos.label.desc(), isNot(isA<PostgrestColumnOrdering<_Todo>>()));
    });
  });
}

extension type const _Todo(Map<String, dynamic> _json) implements Object {
  int get id => _json['id'] as int;
}

class _Todos {
  static const table = PostgrestTable<_Todo, Never, Never>(
    'todos',
    _Todo.new,
    primaryKey: [id],
  );
  static const id = PostgrestColumn<_Todo, int>('id');
  static const priority = PostgrestNullableColumn<_Todo, int>('priority');
  static const label = PostgrestComputedField<_Todo, String>('label');
}
