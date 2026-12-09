@Tags(['integration'])
// The typed table access API under test is annotated @experimental.
// ignore_for_file: experimental_member_use
library;

import 'package:supabase/supabase.dart';
import 'package:test/test.dart';

import 'utils.dart';

extension type const _User(Map<String, dynamic> _json)
    implements Map<String, dynamic> {
  String get username => _json['username'] as String;
}

class _PersonalUsers {
  static const table = PostgrestTable<_User, Never, Never>(
    'users',
    _User.new,
    primaryKey: [username],
    schema: 'personal',
  );
  static const username = PostgrestColumn<_User, String>('username');
}

/// Only seeded into `personal.users`, not into `public.users`.
const _personalOnly = 'leroyjenkins';
const _inserted = 'schema_switching';

/// Asserts that [SupabaseClient.schema] and the schema options address the
/// tables and functions of that schema in PostgREST, the `personal` schema
/// the migrations expose next to `public`.
void main() {
  late SupabaseClient supabase;

  setUp(() {
    supabase = _createClient();
  });

  tearDown(() async {
    await supabase
        .schema('personal')
        .from('users')
        .delete()
        .eq('username', _inserted);
    await supabase.dispose();
  });

  test('from() reads the table of the selected schema', () async {
    final personal = await supabase
        .schema('personal')
        .from('users')
        .select('username')
        .eq('username', _personalOnly);
    final public = await supabase
        .from('users')
        .select('username')
        .eq('username', _personalOnly);

    expect(personal, [
      {'username': _personalOnly},
    ]);
    expect(public, isEmpty);
  });

  test('from() writes to the table of the selected schema', () async {
    await supabase.schema('personal').from('users').insert({
      'username': _inserted,
    });

    final personal = await supabase
        .schema('personal')
        .from('users')
        .select('username')
        .eq('username', _inserted);
    final public = await supabase
        .from('users')
        .select('username')
        .eq('username', _inserted);
    expect(personal, hasLength(1));
    expect(public, isEmpty);
  });

  test('rpc() calls the function of the selected schema', () async {
    final personal = await supabase
        .schema('personal')
        .rpc('get_status', params: {'name_param': _personalOnly});
    final public = await supabase.rpc(
      'get_status',
      params: {'name_param': _personalOnly},
    );

    expect(personal, 'ONLINE');
    expect(public, isNull);
  });

  test('table() reads the schema of the table', () async {
    final List<_User> users = await supabase
        .table(_PersonalUsers.table)
        .select()
        .where(_PersonalUsers.username.eq(_personalOnly));

    expect(users.single.username, _personalOnly);
  });

  test('the schema option sets the default schema', () async {
    final personalClient = _createClient(
      postgrestOptions: const PostgrestClientOptions(schema: 'personal'),
    );
    addTearDown(personalClient.dispose);

    final personal = await personalClient
        .from('users')
        .select('username')
        .eq('username', _personalOnly);
    final public = await personalClient
        .schema('public')
        .from('users')
        .select('username')
        .eq('username', _personalOnly);

    expect(personal, hasLength(1));
    expect(public, isEmpty);
  });
}

SupabaseClient _createClient({
  PostgrestClientOptions postgrestOptions = const PostgrestClientOptions(),
}) => SupabaseClient(
  localStackUrl,
  localStackServiceRoleKey,
  postgrestOptions: postgrestOptions,
  authOptions: AuthClientOptions(asyncStorage: TestAsyncStorage()),
);
