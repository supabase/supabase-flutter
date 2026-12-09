@Tags(['integration'])
// The typed table access API and the interceptor seam are @experimental.
// ignore_for_file: experimental_member_use
library;

import 'dart:async';

import 'package:supabase/supabase.dart';
import 'package:test/test.dart';

import 'utils.dart';

extension type const _User(Map<String, dynamic> _json)
    implements Map<String, dynamic> {
  String get username => _json['username'] as String;
}

extension type const _UserInsert._(Map<String, dynamic> _json)
    implements Object {
  _UserInsert({required String username, required String status})
    : this._({'username': username, 'status': status});
}

extension type const _UserUpdate._(Map<String, dynamic> _json)
    implements Object {
  _UserUpdate({required String status}) : this._({'status': status});
}

class _Users {
  static const table = PostgrestTable<_User, _UserInsert, _UserUpdate>(
    'users',
    _User.new,
    primaryKey: [username],
  );
  static const username = PostgrestColumn<_User, String>('username');
  static const status = PostgrestNullableColumn<_User, String>('status');
}

class _RecordingInterceptor extends SupabaseClientInterceptor {
  final requests = <PostgrestTableRequest>[];

  @override
  PostgrestTableExecutor wrapTableExecutor(PostgrestTableExecutor inner) =>
      _RecordingExecutor(inner, requests);
}

class _RecordingExecutor implements PostgrestTableExecutor {
  const _RecordingExecutor(this._inner, this._requests);

  final PostgrestTableExecutor _inner;
  final List<PostgrestTableRequest> _requests;

  @override
  Future<PostgrestTableResult> execute(PostgrestTableRequest request) {
    _requests.add(request);
    return _inner.execute(request);
  }
}

/// Holds every request back until [release] is called, as an interceptor
/// that queues requests while offline does.
class _HoldingInterceptor extends SupabaseClientInterceptor {
  final _released = Completer<void>();

  void release() => _released.complete();

  @override
  PostgrestTableExecutor wrapTableExecutor(PostgrestTableExecutor inner) =>
      _HoldingExecutor(inner, _released.future);
}

class _HoldingExecutor implements PostgrestTableExecutor {
  const _HoldingExecutor(this._inner, this._released);

  final PostgrestTableExecutor _inner;
  final Future<void> _released;

  @override
  Future<PostgrestTableResult> execute(PostgrestTableRequest request) async {
    await _released;
    return _inner.execute(request);
  }
}

const _prefix = 'typed_table_';

/// Asserts that the typed table API returns the rows the untyped builders
/// return from PostgREST, with and without a [SupabaseClientInterceptor]
/// wrapping its executor.
void main() {
  late SupabaseClient untyped;

  setUp(() {
    untyped = _createClient();
  });

  tearDown(() async {
    await untyped.from('users').delete().like('username', '$_prefix%');
    await untyped.dispose();
  });

  for (final intercepted in [false, true]) {
    group(intercepted ? 'with an interceptor' : 'without an interceptor', () {
      late SupabaseClient typed;
      late _RecordingInterceptor interceptor;

      setUp(() {
        interceptor = _RecordingInterceptor();
        typed = _createClient(interceptors: [if (intercepted) interceptor]);
      });

      tearDown(() async {
        await typed.dispose();
        expect(interceptor.requests, intercepted ? isNotEmpty : isEmpty);
      });

      test('select returns the rows of from()', () async {
        final List<_User> rows = await typed
            .table(_Users.table)
            .select()
            .where(_Users.status.eq('ONLINE'))
            .order(_Users.username.desc())
            .limit(2);

        final expected = await untyped
            .from('users')
            .select()
            .eq('status', 'ONLINE')
            .order('username', ascending: false)
            .limit(2);
        expect(rows, hasLength(2));
        expect(rows, expected);
      });

      test('count returns the count of from()', () async {
        final count = await typed
            .table(_Users.table)
            .count()
            .where(_Users.status.eq('ONLINE'));

        final expected = await untyped
            .from('users')
            .count()
            .eq('status', 'ONLINE');
        expect(count, greaterThan(0));
        expect(count, expected);
      });

      test('insert, update and delete return the rows they wrote', () async {
        final users = typed.table(_Users.table);
        final username = _Users.username.eq('${_prefix}a');
        Future<List<Map<String, dynamic>>> stored() =>
            untyped.from('users').select().eq('username', '${_prefix}a');

        final inserted = await users
            .insert(_UserInsert(username: '${_prefix}a', status: 'ONLINE'))
            .select();
        expect(inserted, await stored());

        final updated = await users
            .update(_UserUpdate(status: 'OFFLINE'))
            .where(username)
            .select();
        expect(updated.single['status'], 'OFFLINE');
        expect(updated, await stored());

        final expectedDeleted = await stored();
        final deleted = await users.delete().where(username).select();
        expect(deleted, expectedDeleted);
        expect(await stored(), isEmpty);
      });

      test('function calls return the result of rpc()', () async {
        final rows = await typed.rpc.rows(
          'get_username_and_status',
          arguments: {'name_param': 'supabot'},
          rowFromJson: (json) => json,
        );
        final status = await typed.rpc.value(
          'get_status',
          arguments: {'name_param': 'supabot'},
          fromJson: (json) => json as String?,
        );

        expect(
          rows,
          await untyped.rpc(
            'get_username_and_status',
            params: {'name_param': 'supabot'},
          ),
        );
        expect(
          status,
          await untyped.rpc('get_status', params: {'name_param': 'supabot'}),
        );
      });
    });
  }

  test('a request an interceptor holds back sends the current token', () async {
    final interceptor = _HoldingInterceptor();
    final supabase = _createClient(
      key: localStackAnonKey,
      interceptors: [interceptor],
    );
    addTearDown(supabase.dispose);

    final subject = supabase.rpc
        .value(
          'request_claims',
          fromJson: (json) => json as Map<String, dynamic>,
        )
        .then((claims) => claims['sub']);
    final session = await supabase.auth.signInAnonymously();
    addTearDown(() => untyped.auth.admin.deleteUser(session.user.id));
    interceptor.release();

    expect(await subject, session.user.id);
  });
}

SupabaseClient _createClient({
  String key = localStackServiceRoleKey,
  List<SupabaseClientInterceptor> interceptors = const [],
}) => SupabaseClient(
  localStackUrl,
  key,
  interceptors: interceptors,
  authOptions: AuthClientOptions(asyncStorage: TestAsyncStorage()),
);
