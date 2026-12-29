@Tags(['integration'])
library;

import 'package:postgrest/postgrest.dart';
import 'package:test/test.dart';

import 'test_utils.dart';

void main() {
  late PostgrestClient postgrest;

  setUp(() async {
    postgrest = PostgrestClient(localStackRestUrl, headers: apiHeaders);
    await postgrest.from('reserved_column_names').delete().gte('id', 0);
    await postgrest.from('reserved_column_names').insert([
      {'id': 1, 'limit': 100, 'order': 1},
      {'id': 2, 'limit': 200, 'order': 2},
      {'id': 3, 'limit': 300, 'order': 3},
    ]);
  });

  tearDown(() async {
    await postgrest.from('reserved_column_names').delete().gte('id', 0);
  });

  Future<List<int>> remainingIds() async {
    final rows = await postgrest
        .from('reserved_column_names')
        .select('id')
        .order('id');
    return [for (final row in rows) row['id'] as int];
  }

  test('a delete filtered on limit removes only the matching row', () async {
    await postgrest.from('reserved_column_names').delete().eq('limit', 100);

    expect(await remainingIds(), [2, 3]);
  });

  test('an update filtered on order changes only the matching row', () async {
    await postgrest
        .from('reserved_column_names')
        .update({'limit': 0})
        .eq('order', 2);

    final rows = await postgrest
        .from('reserved_column_names')
        .select('id,limit')
        .order('id');
    expect(rows, [
      {'id': 1, 'limit': 100},
      {'id': 2, 'limit': 0},
      {'id': 3, 'limit': 300},
    ]);
  });

  test('a select filtered on limit returns only the matching row', () async {
    final rows = await postgrest
        .from('reserved_column_names')
        .select('id')
        .inFilter('limit', [200, 300])
        .order('id');

    expect(rows, [
      {'id': 2},
      {'id': 3},
    ]);
  });
}
