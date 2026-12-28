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

  /// Streams the todos table, and waits for the channel to join and the
  /// fetched rows to arrive.
  Future<List<SupabaseStreamEvent>> listenToTodos() async {
    final snapshots = <SupabaseStreamEvent>[];
    final subscription = supabase
        .from('todos')
        .stream(primaryKey: ['id'])
        .order('id', ascending: true)
        .listen(snapshots.add);
    addTearDown(subscription.cancel);
    await waitFor(
      () => realtime.joinedTopics.isNotEmpty && snapshots.isNotEmpty,
    );
    return snapshots;
  }

  test('an insert of a row that was already fetched replaces it', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'task': 'Ship it'},
      ],
    );
    final snapshots = await listenToTodos();

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.insert,
      newRecord: {'id': 1, 'task': 'Ship it'},
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last, [
      {'id': 1, 'task': 'Ship it'},
    ]);
  });

  test('an insert of a new row is added', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'task': 'Ship it'},
      ],
    );
    final snapshots = await listenToTodos();

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.insert,
      newRecord: {'id': 2, 'task': 'Test it'},
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last, [
      {'id': 1, 'task': 'Ship it'},
      {'id': 2, 'task': 'Test it'},
    ]);
  });

  test('an update of the primary key replaces the row', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': 1, 'task': 'Ship it'},
        {'id': 2, 'task': 'Test it'},
      ],
    );
    final snapshots = await listenToTodos();

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.update,
      newRecord: {'id': 3, 'task': 'Ship it'},
      oldRecord: {'id': 1},
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last, [
      {'id': 2, 'task': 'Test it'},
      {'id': 3, 'task': 'Ship it'},
    ]);
  });

  test(
    'an update of the primary key replaces a row fetched after it',
    () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 3, 'task': 'Ship it'},
        ],
      );
      final snapshots = await listenToTodos();

      realtime.emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.update,
        newRecord: {'id': 3, 'task': 'Ship it'},
        oldRecord: {'id': 1},
      );

      await waitFor(() => snapshots.length == 2);
      expect(snapshots.last, [
        {'id': 3, 'task': 'Ship it'},
      ]);
    },
  );

  test(
    'an update of the primary key keeps a row that took the old key',
    () async {
      httpClient.stubTable(
        'todos',
        rows: [
          {'id': 1, 'task': 'Took the old key'},
          {'id': 3, 'task': 'Ship it'},
        ],
      );
      final snapshots = await listenToTodos();

      realtime.emitPostgresChange(
        table: 'todos',
        event: PostgresChangeEvent.update,
        newRecord: {'id': 3, 'task': 'Ship it'},
        oldRecord: {'id': 1},
      );

      await waitFor(() => snapshots.length == 2);
      expect(snapshots.last, [
        {'id': 1, 'task': 'Took the old key'},
        {'id': 3, 'task': 'Ship it'},
      ]);
    },
  );

  test('a buffered update of the primary key replaces the row', () async {
    httpClient.stubHandler(
      (request) async {
        realtime.emitPostgresChange(
          table: 'todos',
          event: PostgresChangeEvent.update,
          newRecord: {'id': 3, 'task': 'Ship it'},
          oldRecord: {'id': 1},
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return jsonResponse([
          {'id': 1, 'task': 'Ship it'},
          {'id': 2, 'task': 'Test it'},
        ]);
      },
      path: '/rest/v1/todos',
    );

    final snapshot = await supabase
        .from('todos')
        .stream(primaryKey: ['id'])
        .order('id', ascending: true)
        .first
        .timeout(const Duration(seconds: 5));
    expect(snapshot, [
      {'id': 2, 'task': 'Test it'},
      {'id': 3, 'task': 'Ship it'},
    ]);
  });

  test(
    'a buffered update of the primary key keeps a row that took the old key',
    () async {
      httpClient.stubHandler(
        (request) async {
          realtime.emitPostgresChange(
            table: 'todos',
            event: PostgresChangeEvent.update,
            newRecord: {'id': 3, 'task': 'Ship it'},
            oldRecord: {'id': 1},
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return jsonResponse([
            {'id': 1, 'task': 'Took the old key'},
            {'id': 3, 'task': 'Ship it'},
          ]);
        },
        path: '/rest/v1/todos',
      );

      final snapshot = await supabase
          .from('todos')
          .stream(primaryKey: ['id'])
          .order('id', ascending: true)
          .first
          .timeout(const Duration(seconds: 5));
      expect(snapshot, [
        {'id': 1, 'task': 'Took the old key'},
        {'id': 3, 'task': 'Ship it'},
      ]);
    },
  );

  test('an update without the old key columns matches the new key', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': null, 'task': 'Ship it'},
        {'id': 2, 'task': 'Test it'},
      ],
    );
    final snapshots = await listenToTodos();

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.update,
      newRecord: {'id': 2, 'task': 'Test it twice'},
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last, [
      {'id': 2, 'task': 'Test it twice'},
      {'id': null, 'task': 'Ship it'},
    ]);
  });

  test('an update without the old key columns replaces no other row', () async {
    httpClient.stubTable(
      'todos',
      rows: [
        {'id': null, 'task': 'Ship it'},
      ],
    );
    final snapshots = await listenToTodos();

    realtime.emitPostgresChange(
      table: 'todos',
      event: PostgresChangeEvent.update,
      newRecord: {'id': 2, 'task': 'Test it'},
    );

    await waitFor(() => snapshots.length == 2);
    expect(snapshots.last, [
      {'id': 2, 'task': 'Test it'},
      {'id': null, 'task': 'Ship it'},
    ]);
  });
}
