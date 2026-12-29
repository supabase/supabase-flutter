// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:supabase/supabase.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/io.dart';

import 'utils.dart';

/// Asserts how the filters of `stream()` are sent to the realtime server and to
/// PostgREST, without needing either of them to be running.
void main() {
  late HttpServer mockServer;
  late SupabaseClient supabase;
  late List<Map<String, dynamic>> postgresChanges;
  late List<Map<String, String>> restQueries;

  setUp(() async {
    postgresChanges = [];
    restQueries = [];
    mockServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);

    mockServer.listen((request) {
      unawaited(
        _handleRequest(
          request,
          postgresChanges: postgresChanges,
          restQueries: restQueries,
        ),
      );
    });

    supabase = SupabaseClient(
      'http://${InternetAddress.loopbackIPv4.address}:${mockServer.port}',
      localStackServiceRoleKey,
      authOptions: AuthClientOptions(asyncStorage: TestAsyncStorage()),
    );
  });

  tearDown(() async {
    await supabase.removeAllChannels();
    await supabase.dispose();
    await mockServer.close(force: true);
  });

  for (final testCase in _testCases) {
    test(testCase.name, () async {
      final subscription = testCase
          .filter(supabase.from('users').stream(primaryKey: ['username']))
          .listen(null);
      addTearDown(subscription.cancel);

      await _eventually(
        () => postgresChanges.isNotEmpty && restQueries.isNotEmpty,
        'the channel to join and the PostgREST request to arrive',
      );

      expect(postgresChanges.single['filter'], testCase.realtimeFilter);
      expect(restQueries.single, testCase.restQuery);
    });
  }

  test('streams from one builder join their own channels', () async {
    final users = supabase.from('users');
    final online = users
        .stream(primaryKey: ['username'])
        .eq('status', 'ONLINE')
        .listen(null);
    addTearDown(online.cancel);
    final offline = users
        .stream(primaryKey: ['username'])
        .eq('status', 'OFFLINE')
        .listen(null);
    addTearDown(offline.cancel);

    await _eventually(
      () => postgresChanges.length == 2,
      'both channels to join',
    );

    expect(postgresChanges.map((change) => change['filter']), [
      'status=eq.ONLINE',
      'status=eq.OFFLINE',
    ]);
  });

  test('a negated inFilter needs a List of values', () {
    final stream = supabase.from('users').stream(primaryKey: ['username']);

    expect(
      () => stream.not('status', PostgresChangeFilterType.inFilter, 'ONLINE'),
      throwsArgumentError,
    );
  });

  group('typed', () {
    for (final testCase in _typedTestCases) {
      test(testCase.name, () async {
        final subscription = testCase
            .filter(
              supabase
                  .table(_Users.table)
                  .stream(primaryKey: [_Users.username]),
            )
            .listen(null);
        addTearDown(subscription.cancel);

        await _eventually(
          () => postgresChanges.isNotEmpty && restQueries.isNotEmpty,
          'the channel to join and the PostgREST request to arrive',
        );

        expect(postgresChanges.single['filter'], testCase.realtimeFilter);
        expect(restQueries.single, testCase.restQuery);
      });
    }

    test('a filter composed with & or | is rejected', () {
      final stream = supabase
          .table(_Users.table)
          .stream(primaryKey: [_Users.username]);

      expect(
        () => stream.filter(_Users.status.eq('ONLINE') & _Users.age.gt(20)),
        throwsArgumentError,
      );
      expect(
        () => stream.filter(
          (_Users.status.eq('ONLINE') & _Users.age.gt(20)).not(),
        ),
        throwsArgumentError,
      );
    });

    test('a filter on an integer vector column is rejected', () {
      final stream = supabase
          .table(_Users.table)
          .stream(primaryKey: [_Users.username]);

      expect(
        () => stream.filter(_Users.keys.eq([1, 2])),
        throwsArgumentError,
      );
      expect(
        () => stream.filter(_Users.previousKeys.isNull()),
        throwsArgumentError,
      );
    });

    test('a filter on an array column is rejected', () {
      final stream = supabase
          .table(_Users.table)
          .stream(primaryKey: [_Users.username]);

      expect(
        () => stream.filter(_Users.tags.eq(['a', 'b'])),
        throwsArgumentError,
      );
      expect(
        () => stream.filter(_Users.tags.neq(['a']).not()),
        throwsArgumentError,
      );
    });
  });

  group('select', () {
    Future<void> expectSelected({
      required List<String>? realtimeSelect,
      required String restSelect,
    }) async {
      await _eventually(
        () => postgresChanges.isNotEmpty && restQueries.isNotEmpty,
        'the channel to join and the PostgREST request to arrive',
      );

      expect(postgresChanges.single['select'], realtimeSelect);
      expect(restQueries.single, {'select': restSelect});
    }

    test('without select every column is requested', () async {
      final subscription = supabase
          .from('users')
          .stream(primaryKey: ['username'])
          .listen(null);
      addTearDown(subscription.cancel);

      await expectSelected(realtimeSelect: null, restSelect: '*');
    });

    test('the primary key is added to the selected columns', () async {
      final subscription = supabase
          .from('users')
          .stream(primaryKey: ['username'], select: ['status', 'age'])
          .listen(null);
      addTearDown(subscription.cancel);

      await expectSelected(
        realtimeSelect: ['status', 'age', 'username'],
        restSelect: 'status,age,username',
      );
    });

    test('a selected primary key is not repeated', () async {
      final subscription = supabase
          .from('users')
          .stream(primaryKey: ['username'], select: ['username', 'status'])
          .listen(null);
      addTearDown(subscription.cancel);

      await expectSelected(
        realtimeSelect: ['username', 'status'],
        restSelect: 'username,status',
      );
    });

    test(
      'the typed streamOnly selects its columns and the primary key',
      () async {
        final subscription = supabase
            .table(_Users.table)
            .streamOnly(
              primaryKey: [_Users.username],
              columns: [_Users.status, _Users.age],
            )
            .listen(null);
        addTearDown(subscription.cancel);

        await expectSelected(
          realtimeSelect: ['status', 'age', 'username'],
          restSelect: 'status,age,username',
        );
      },
    );

    test('the order column is added to the selected columns', () async {
      final subscription = supabase
          .from('users')
          .stream(primaryKey: ['username'], select: ['status'])
          .order('age')
          .listen(null);
      addTearDown(subscription.cancel);

      await _eventually(
        () => postgresChanges.isNotEmpty && restQueries.isNotEmpty,
        'the channel to join and the PostgREST request to arrive',
      );

      expect(postgresChanges.single['select'], ['status', 'username', 'age']);
      expect(restQueries.single['select'], 'status,username,age');
    });

    test('the typed order column is added to the selected columns', () async {
      final subscription = supabase
          .table(_Users.table)
          .streamOnly(primaryKey: [_Users.username], columns: [_Users.status])
          .order(_Users.age)
          .listen(null);
      addTearDown(subscription.cancel);

      await _eventually(
        () => postgresChanges.isNotEmpty && restQueries.isNotEmpty,
        'the channel to join and the PostgREST request to arrive',
      );

      expect(postgresChanges.single['select'], ['status', 'username', 'age']);
      expect(restQueries.single['select'], 'status,username,age');
    });

    test('a column name that needs quoting is quoted for PostgREST', () async {
      final subscription = supabase
          .from('users')
          .stream(
            primaryKey: ['k:ids'],
            select: ['first name', 'c,d', 'a"b', r'c\d', 'status'],
          )
          .listen(null);
      addTearDown(subscription.cancel);

      await expectSelected(
        realtimeSelect: [
          'first name',
          'c,d',
          'a"b',
          r'c\d',
          'status',
          'k:ids',
        ],
        restSelect: r'"first name","c,d","a\"b","c\\d",status,"k:ids"',
      );
    });

    test('the typed streamOnly quotes a column name that needs it', () async {
      final subscription = supabase
          .table(_Users.table)
          .streamOnly(
            primaryKey: [_Users.keyIds],
            columns: [_Users.status, _Users.dottedName],
          )
          .filter(_Users.dottedName.eq('Ada'))
          .listen(null);
      addTearDown(subscription.cancel);

      await _eventually(
        () => postgresChanges.isNotEmpty && restQueries.isNotEmpty,
        'the channel to join and the PostgREST request to arrive',
      );

      expect(postgresChanges.single['select'], [
        'status',
        'first.name',
        'k:ids',
      ]);
      expect(restQueries.single, {
        'select': 'status,"first.name","k:ids"',
        '"first.name"': 'eq.Ada',
      });
    });

    test('an order column that needs quoting is quoted in select', () async {
      final subscription = supabase
          .from('users')
          .stream(primaryKey: ['username'], select: ['status'])
          .order('first name')
          .listen(null);
      addTearDown(subscription.cancel);

      await _eventually(
        () => postgresChanges.isNotEmpty && restQueries.isNotEmpty,
        'the channel to join and the PostgREST request to arrive',
      );

      expect(postgresChanges.single['select'], [
        'status',
        'username',
        'first name',
      ]);
      expect(restQueries.single, {
        'select': 'status,username,"first name"',
        'order': '"first name".asc',
      });
    });

    test('each order column is selected and ordered by in turn', () async {
      final subscription = supabase
          .from('users')
          .stream(primaryKey: ['username'], select: ['status', 'age'])
          .order('age')
          .order('first name', ascending: false)
          .listen(null);
      addTearDown(subscription.cancel);

      await _eventually(
        () => postgresChanges.isNotEmpty && restQueries.isNotEmpty,
        'the channel to join and the PostgREST request to arrive',
      );

      expect(postgresChanges.single['select'], [
        'status',
        'age',
        'username',
        'first name',
      ]);
      expect(restQueries.single, {
        'select': 'status,age,username,"first name"',
        'order': 'age.asc,"first name".desc',
      });
    });

    test('a JSON path order column is not quoted', () async {
      const key = r'data->>"a,\"b"';
      final subscription = supabase
          .from('users')
          .stream(primaryKey: ['username'], select: ['status'])
          .order(key)
          .order('age')
          .listen(null);
      addTearDown(subscription.cancel);

      await _eventually(
        () => postgresChanges.isNotEmpty && restQueries.isNotEmpty,
        'the channel to join and the PostgREST request to arrive',
      );

      expect(postgresChanges.single['select'], [
        'status',
        'username',
        key,
        'age',
      ]);
      expect(restQueries.single, {
        'select': 'status,username,$key,age',
        'order': '$key.asc,age.asc',
      });
    });

    test('a wildcard and a JSON path are not quoted', () async {
      final subscription = supabase
          .from('users')
          .stream(primaryKey: ['username'], select: ['*', 'data->>name'])
          .listen(null);
      addTearDown(subscription.cancel);

      await expectSelected(
        realtimeSelect: ['*', 'data->>name', 'username'],
        restSelect: '*,data->>name,username',
      );
    });

    test('the typed streamOnly needs at least one column', () {
      expect(
        () => supabase
            .table(_Users.table)
            .streamOnly(primaryKey: [_Users.username], columns: []),
        throwsArgumentError,
      );
    });
  });
}

/// Records what the client sends and answers just enough for the channel to
/// reach the subscribed state and for the PostgREST request to succeed.
Future<void> _handleRequest(
  HttpRequest request, {
  required List<Map<String, dynamic>> postgresChanges,
  required List<Map<String, String>> restQueries,
}) async {
  if (WebSocketTransformer.isUpgradeRequest(request)) {
    final socket = IOWebSocketChannel(
      await WebSocketTransformer.upgrade(request),
    );
    socket.stream.listen((message) {
      final frame = json.decode(message as String) as List;
      if (frame[3] != 'phx_join') {
        return;
      }
      final config =
          (frame[4] as Map<String, dynamic>)['config'] as Map<String, dynamic>;
      final changes = (config['postgres_changes'] as List)
          .cast<Map<String, dynamic>>();
      postgresChanges.addAll(changes);
      socket.sink.add(
        json.encode([
          frame[0],
          frame[1],
          frame[2],
          'phx_reply',
          {
            'status': 'ok',
            'response': {
              'postgres_changes': changes.indexed
                  .map((entry) => {...entry.$2, 'id': entry.$1})
                  .toList(),
            },
          },
        ]),
      );
      socket.sink.add(
        json.encode([
          null,
          null,
          frame[2],
          'system',
          {'extension': 'postgres_changes', 'status': 'ok', 'message': ''},
        ]),
      );
    });
    return;
  }

  restQueries.add(request.uri.queryParameters);
  request.response
    ..statusCode = 200
    ..headers.contentType = ContentType.json
    ..write('[]');
  await request.response.close();
}

typedef _TestCase = ({
  String name,
  SupabaseStreamBuilder Function(SupabaseStreamFilterBuilder stream) filter,
  String? realtimeFilter,
  Map<String, String> restQuery,
});

final _testCases = <_TestCase>[
  (
    name: 'without filters no filter is sent',
    filter: (stream) => stream,
    realtimeFilter: null,
    restQuery: {'select': '*'},
  ),
  (
    name: 'eq',
    filter: (stream) => stream.eq('status', 'ONLINE'),
    realtimeFilter: 'status=eq.ONLINE',
    restQuery: {'select': '*', 'status': 'eq.ONLINE'},
  ),
  (
    name: 'neq',
    filter: (stream) => stream.neq('status', 'ONLINE'),
    realtimeFilter: 'status=neq.ONLINE',
    restQuery: {'select': '*', 'status': 'neq.ONLINE'},
  ),
  (
    name: 'lt',
    filter: (stream) => stream.lt('age', 20),
    realtimeFilter: 'age=lt.20',
    restQuery: {'select': '*', 'age': 'lt.20'},
  ),
  (
    name: 'lte',
    filter: (stream) => stream.lte('age', 20),
    realtimeFilter: 'age=lte.20',
    restQuery: {'select': '*', 'age': 'lte.20'},
  ),
  (
    name: 'gt',
    filter: (stream) => stream.gt('age', 20),
    realtimeFilter: 'age=gt.20',
    restQuery: {'select': '*', 'age': 'gt.20'},
  ),
  (
    name: 'gte',
    filter: (stream) => stream.gte('age', 20),
    realtimeFilter: 'age=gte.20',
    restQuery: {'select': '*', 'age': 'gte.20'},
  ),
  (
    name: 'inFilter',
    filter: (stream) => stream.inFilter('status', ['ONLINE', 'OFFLINE']),
    realtimeFilter: 'status=in.(ONLINE,OFFLINE)',
    restQuery: {'select': '*', 'status': 'in.("ONLINE","OFFLINE")'},
  ),
  (
    name: 'like',
    filter: (stream) => stream.like('username', '%supa%'),
    realtimeFilter: 'username=like.%supa%',
    restQuery: {'select': '*', 'username': 'like.%supa%'},
  ),
  (
    name: 'ilike',
    filter: (stream) => stream.ilike('username', '%SUPA%'),
    realtimeFilter: 'username=ilike.%SUPA%',
    restQuery: {'select': '*', 'username': 'ilike.%SUPA%'},
  ),
  (
    name: 'matchRegex',
    filter: (stream) => stream.matchRegex('username', '^supa.*'),
    realtimeFilter: 'username=match.^supa.*',
    restQuery: {'select': '*', 'username': 'match.^supa.*'},
  ),
  (
    name: 'imatchRegex',
    filter: (stream) => stream.imatchRegex('username', '^SUPA.*'),
    realtimeFilter: 'username=imatch.^SUPA.*',
    restQuery: {'select': '*', 'username': 'imatch.^SUPA.*'},
  ),
  (
    name: 'isFilter with null',
    filter: (stream) => stream.isFilter('data', null),
    realtimeFilter: 'data=is.null',
    restQuery: {'select': '*', 'data': 'is.null'},
  ),
  (
    name: 'isFilter with a boolean',
    filter: (stream) => stream.isFilter('confirmed', true),
    realtimeFilter: 'confirmed=is.true',
    restQuery: {'select': '*', 'confirmed': 'is.true'},
  ),
  (
    name: 'isDistinct',
    filter: (stream) => stream.isDistinct('status', 'ONLINE'),
    realtimeFilter: 'status=isdistinct.ONLINE',
    restQuery: {'select': '*', 'status': 'isdistinct.ONLINE'},
  ),
  (
    name: 'multiple filters are combined with a comma',
    filter: (stream) =>
        stream.eq('status', 'ONLINE').like('username', '%supa%'),
    realtimeFilter: 'status=eq.ONLINE,username=like.%supa%',
    restQuery: {
      'select': '*',
      'status': 'eq.ONLINE',
      'username': 'like.%supa%',
    },
  ),
  (
    name: 'the values of an inFilter are not confused with further filters',
    filter: (stream) => stream
        .inFilter('status', ['ONLINE', 'OFFLINE'])
        .like('username', '%supa%'),
    realtimeFilter: 'status=in.(ONLINE,OFFLINE),username=like.%supa%',
    restQuery: {
      'select': '*',
      'status': 'in.("ONLINE","OFFLINE")',
      'username': 'like.%supa%',
    },
  ),
  (
    name: 'a value with a comma is only quoted for realtime',
    filter: (stream) => stream.eq('username', 'supa,bot'),
    realtimeFilter: 'username=eq."supa,bot"',
    restQuery: {'select': '*', 'username': 'eq.supa,bot'},
  ),
  (
    name: 'a map is sent as JSON',
    filter: (stream) => stream.eq('settings', {'theme': 'dark'}),
    realtimeFilter: 'settings=eq."{\\"theme\\":\\"dark\\"}"',
    restQuery: {'select': '*', 'settings': 'eq.{"theme":"dark"}'},
  ),
  (
    name: 'not eq',
    filter: (stream) =>
        stream.not('status', PostgresChangeFilterType.eq, 'ONLINE'),
    realtimeFilter: 'status=not.eq.ONLINE',
    restQuery: {'select': '*', 'status': 'not.eq.ONLINE'},
  ),
  (
    name: 'not inFilter',
    filter: (stream) => stream.not(
      'status',
      PostgresChangeFilterType.inFilter,
      ['ONLINE', 'OFFLINE'],
    ),
    realtimeFilter: 'status=not.in.(ONLINE,OFFLINE)',
    restQuery: {'select': '*', 'status': 'not.in.("ONLINE","OFFLINE")'},
  ),
  (
    name: 'not isFilter with null',
    filter: (stream) =>
        stream.not('data', PostgresChangeFilterType.isFilter, null),
    realtimeFilter: 'data=not.is.null',
    restQuery: {'select': '*', 'data': 'not.is.null'},
  ),
  (
    name: 'a negated filter is combined with the other filters',
    filter: (stream) => stream
        .eq('status', 'ONLINE')
        .not('username', PostgresChangeFilterType.like, '%bot%'),
    realtimeFilter: 'status=eq.ONLINE,username=not.like.%bot%',
    restQuery: {
      'select': '*',
      'status': 'eq.ONLINE',
      'username': 'not.like.%bot%',
    },
  ),
  (
    name: 'a column name that needs quoting is only quoted for PostgREST',
    filter: (stream) => stream
        .eq('first name', 'Ada')
        .not('k:ids', PostgresChangeFilterType.eq, 1)
        .gt('a.b', 2),
    realtimeFilter: 'first name=eq.Ada,k:ids=not.eq.1,a.b=gt.2',
    restQuery: {
      'select': '*',
      '"first name"': 'eq.Ada',
      '"k:ids"': 'not.eq.1',
      '"a.b"': 'gt.2',
    },
  ),
  (
    name: 'quotes and backslashes in a column name are escaped',
    filter: (stream) => stream.eq('a"b', 1).eq(r'c\d', 2),
    realtimeFilter: r'a"b=eq.1,c\d=eq.2',
    restQuery: {'select': '*', r'"a\"b"': 'eq.1', r'"c\\d"': 'eq.2'},
  ),
  (
    name: 'a JSON path is not quoted',
    filter: (stream) => stream.eq('data->>name', 'Ada'),
    realtimeFilter: 'data->>name=eq.Ada',
    restQuery: {'select': '*', 'data->>name': 'eq.Ada'},
  ),
  (
    name: 'a column named like a request option is quoted once',
    filter: (stream) => stream.eq('limit', 1),
    realtimeFilter: 'limit=eq.1',
    restQuery: {'select': '*', '"limit"': 'eq.1'},
  ),
];

extension type const _User(Map<String, dynamic> _json) implements Object {
  String get username => _json['username'] as String;
}

class _Users {
  static const table = PostgrestTable<_User, Never, Never>(
    'users',
    _User.new,
    primaryKey: [username],
  );
  static const username = PostgrestColumn<_User, String>('username');
  static const status = PostgrestColumn<_User, String>('status');
  static const age = PostgrestColumn<_User, int>('age');
  static const dottedName = PostgrestColumn<_User, String>('first.name');
  static const keyIds = PostgrestColumn<_User, int>('k:ids');
  static const data = PostgrestNullableColumn<_User, String>('data');
  static const keys = PostgrestIntegerVectorColumn<_User>('keys');
  static const previousKeys = PostgrestNullableIntegerVectorColumn<_User>(
    'previous_keys',
  );
  static const embedding = PostgrestVectorColumn<_User>('embedding');
  static const tags = PostgrestColumn<_User, List<String>>('tags');
  static const settings = PostgrestColumn<_User, Map<String, Object?>>(
    'settings',
  );
  static const seenAt = PostgrestColumn<_User, DateTime>('seen_at');
}

typedef _TypedTestCase = ({
  String name,
  SupabaseTypedStreamBuilder<_User, _User> Function(
    SupabaseTypedStreamFilterBuilder<_User, _User> stream,
  )
  filter,
  String? realtimeFilter,
  Map<String, String> restQuery,
});

/// The typed [SupabaseTypedStreamFilterBuilder.filter] has to end up sending
/// exactly what the untyped filters above send.
final _typedTestCases = <_TypedTestCase>[
  (
    name: 'a map is sent as JSON',
    filter: (stream) => stream.filter(_Users.settings.eq({'theme': 'dark'})),
    realtimeFilter: 'settings=eq."{\\"theme\\":\\"dark\\"}"',
    restQuery: {'select': '*', 'settings': 'eq.{"theme":"dark"}'},
  ),
  (
    name: 'a DateTime is sent in ISO 8601',
    filter: (stream) =>
        stream.filter(_Users.seenAt.gt(DateTime.utc(2026, 10, 21, 12))),
    realtimeFilter: 'seen_at=gt.2026-10-21T12:00:00.000Z',
    restQuery: {'select': '*', 'seen_at': 'gt.2026-10-21T12:00:00.000Z'},
  ),
  (
    name: 'vector members of inFilter are sent as their literals',
    filter: (stream) => stream.filter(
      _Users.embedding.inFilter([
        [0.5, 1.5],
        [2],
      ]),
    ),
    realtimeFilter: 'embedding=in.("[0.5,1.5]",[2.0])',
    restQuery: {'select': '*', 'embedding': 'in.("[0.5,1.5]","[2.0]")'},
  ),
  (
    name: 'a vector is sent as its literal',
    filter: (stream) => stream.filter(_Users.embedding.eq([0.5, 1.5])),
    realtimeFilter: 'embedding=eq."[0.5,1.5]"',
    restQuery: {'select': '*', 'embedding': 'eq.[0.5,1.5]'},
  ),
  (
    name: 'eq',
    filter: (stream) => stream.filter(_Users.status.eq('ONLINE')),
    realtimeFilter: 'status=eq.ONLINE',
    restQuery: {'select': '*', 'status': 'eq.ONLINE'},
  ),
  (
    name: 'neq',
    filter: (stream) => stream.filter(_Users.status.neq('ONLINE')),
    realtimeFilter: 'status=neq.ONLINE',
    restQuery: {'select': '*', 'status': 'neq.ONLINE'},
  ),
  (
    name: 'lt',
    filter: (stream) => stream.filter(_Users.age.lt(20)),
    realtimeFilter: 'age=lt.20',
    restQuery: {'select': '*', 'age': 'lt.20'},
  ),
  (
    name: 'lte',
    filter: (stream) => stream.filter(_Users.age.lte(20)),
    realtimeFilter: 'age=lte.20',
    restQuery: {'select': '*', 'age': 'lte.20'},
  ),
  (
    name: 'gt',
    filter: (stream) => stream.filter(_Users.age.gt(20)),
    realtimeFilter: 'age=gt.20',
    restQuery: {'select': '*', 'age': 'gt.20'},
  ),
  (
    name: 'gte',
    filter: (stream) => stream.filter(_Users.age.gte(20)),
    realtimeFilter: 'age=gte.20',
    restQuery: {'select': '*', 'age': 'gte.20'},
  ),
  (
    name: 'inFilter',
    filter: (stream) =>
        stream.filter(_Users.status.inFilter(['ONLINE', 'OFFLINE'])),
    realtimeFilter: 'status=in.(ONLINE,OFFLINE)',
    restQuery: {'select': '*', 'status': 'in.("ONLINE","OFFLINE")'},
  ),
  (
    name: 'like',
    filter: (stream) => stream.filter(_Users.username.like('%supa%')),
    realtimeFilter: 'username=like.%supa%',
    restQuery: {'select': '*', 'username': 'like.%supa%'},
  ),
  (
    name: 'ilike',
    filter: (stream) => stream.filter(_Users.username.ilike('%SUPA%')),
    realtimeFilter: 'username=ilike.%SUPA%',
    restQuery: {'select': '*', 'username': 'ilike.%SUPA%'},
  ),
  (
    name: 'matchRegex',
    filter: (stream) => stream.filter(_Users.username.matchRegex('^supa.*')),
    realtimeFilter: 'username=match.^supa.*',
    restQuery: {'select': '*', 'username': 'match.^supa.*'},
  ),
  (
    name: 'imatchRegex',
    filter: (stream) => stream.filter(_Users.username.imatchRegex('^SUPA.*')),
    realtimeFilter: 'username=imatch.^SUPA.*',
    restQuery: {'select': '*', 'username': 'imatch.^SUPA.*'},
  ),
  (
    name: 'isNull',
    filter: (stream) => stream.filter(_Users.data.isNull()),
    realtimeFilter: 'data=is.null',
    restQuery: {'select': '*', 'data': 'is.null'},
  ),
  (
    name: 'isDistinct',
    filter: (stream) => stream.filter(_Users.status.isDistinct('ONLINE')),
    realtimeFilter: 'status=isdistinct.ONLINE',
    restQuery: {'select': '*', 'status': 'isdistinct.ONLINE'},
  ),
  (
    name: 'multiple filters are combined with a comma',
    filter: (stream) => stream
        .filter(_Users.status.eq('ONLINE'))
        .filter(_Users.username.like('%supa%')),
    realtimeFilter: 'status=eq.ONLINE,username=like.%supa%',
    restQuery: {
      'select': '*',
      'status': 'eq.ONLINE',
      'username': 'like.%supa%',
    },
  ),
  (
    name: 'a negated eq',
    filter: (stream) => stream.filter(_Users.status.eq('ONLINE').not()),
    realtimeFilter: 'status=not.eq.ONLINE',
    restQuery: {'select': '*', 'status': 'not.eq.ONLINE'},
  ),
  (
    name: 'a negated inFilter',
    filter: (stream) =>
        stream.filter(_Users.status.inFilter(['ONLINE', 'OFFLINE']).not()),
    realtimeFilter: 'status=not.in.(ONLINE,OFFLINE)',
    restQuery: {'select': '*', 'status': 'not.in.("ONLINE","OFFLINE")'},
  ),
  (
    name: 'a negated isNull',
    filter: (stream) => stream.filter(_Users.data.isNull().not()),
    realtimeFilter: 'data=not.is.null',
    restQuery: {'select': '*', 'data': 'not.is.null'},
  ),
  (
    name: 'a negated filter is combined with the other filters',
    filter: (stream) => stream
        .filter(_Users.status.eq('ONLINE'))
        .filter(_Users.username.like('%bot%').not()),
    realtimeFilter: 'status=eq.ONLINE,username=not.like.%bot%',
    restQuery: {
      'select': '*',
      'status': 'eq.ONLINE',
      'username': 'not.like.%bot%',
    },
  ),
];

Future<void> _eventually(bool Function() condition, String description) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (condition()) {
      return;
    }
    await Future.delayed(const Duration(milliseconds: 50));
  }
  fail('Timed out waiting for $description.');
}
