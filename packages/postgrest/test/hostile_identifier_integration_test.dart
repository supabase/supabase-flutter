@Tags(['integration'])
library;

import 'package:postgrest/postgrest.dart';
import 'package:test/test.dart';

import 'test_utils.dart';

extension type const Hostile(Map<String, dynamic> _json) implements Object {}

extension type const Kid(Map<String, dynamic> _json) implements Object {}

class Hostiles {
  static const table = PostgrestTable<Hostile, Map<String, Object?>, Never>(
    'hostile_identifiers',
    Hostile.new,
    primaryKey: [id],
    relations: [kids, hintedKids, aliasedKids],
  );
  static const id = PostgrestColumn<Hostile, int>('id');
  static const firstName = PostgrestColumn<Hostile, String>('first name');
  static const commaColumn = PostgrestColumn<Hostile, int>('c,d');
  static const dotColumn = PostgrestNullableColumn<Hostile, int>('a.b');
  static const apostropheColumn = PostgrestNullableColumn<Hostile, String>(
    "g'h",
  );
  static const colonColumn = PostgrestNullableColumn<Hostile, PostgrestJson>(
    'e:f',
  );
  static const kids = PostgrestToManyRelation<Hostile, Kid>(
    'k:ids',
    columns: [id],
    referencedTable: 'k:ids',
    referencedColumns: [Kids.parentId],
  );
  static const hintedKids = PostgrestToManyRelation<Hostile, Kid>(
    'k:ids!k:ids_parent id_fkey',
    columns: [id],
    referencedTable: 'k:ids',
    referencedColumns: [Kids.parentId],
  );
  static const aliasedKids = PostgrestToManyRelation<Hostile, Kid>(
    'k:ids',
    alias: 'my kids',
    columns: [id],
    referencedTable: 'k:ids',
    referencedColumns: [Kids.parentId],
  );
}

class Kids {
  static const id = PostgrestColumn<Kid, int>('id');
  static const parentId = PostgrestColumn<Kid, int>('parent id');
  static const name = PostgrestColumn<Kid, String>('p q');
}

void main() {
  late PostgrestClient postgrest;

  setUp(() async {
    postgrest = PostgrestClient(localStackRestUrl, headers: apiHeaders);
    await postgrest.from('k:ids').delete().gte('id', 0);
    await postgrest.from('hostile_identifiers').delete().gte('id', 0);
    await postgrest.from('hostile_identifiers').insert([
      {
        'id': 1,
        'first name': 'Ada',
        'c,d': 10,
        'a.b': 1,
        "g'h": 'x',
        'e:f': {'y': 'one'},
      },
      {
        'id': 2,
        'first name': 'Bob',
        'c,d': 20,
        'a.b': 2,
        "g'h": null,
        'e:f': {'y': 'two'},
      },
    ]);
    await postgrest.from('k:ids').insert([
      {'id': 1, 'parent id': 1, 'p q': 'first'},
      {'id': 2, 'parent id': 1, 'p q': 'second'},
    ]);
  });

  tearDown(() async {
    await postgrest.from('k:ids').delete().gte('id', 0);
    await postgrest.from('hostile_identifiers').delete().gte('id', 0);
    await postgrest.dispose();
  });

  test('selectOnly reads columns whose names need quoting', () async {
    final row = await postgrest
        .table(Hostiles.table)
        .selectOnly([
          Hostiles.firstName,
          Hostiles.commaColumn,
          Hostiles.dotColumn,
          Hostiles.apostropheColumn,
        ])
        .where(Hostiles.id.eq(1))
        .single();

    expect(row.read(Hostiles.firstName), 'Ada');
    expect(row.read(Hostiles.commaColumn), 10);
    expect(row.read(Hostiles.dotColumn), 1);
    expect(row.read(Hostiles.apostropheColumn), 'x');
  });

  test('filters on columns whose names need quoting', () async {
    Future<List<int>> ids(PostgrestFilter<Hostile> filter) async {
      final rows = await postgrest
          .table(Hostiles.table)
          .selectOnly([Hostiles.id])
          .where(filter)
          .order(Hostiles.id);
      return [for (final row in rows) row.read(Hostiles.id)];
    }

    expect(await ids(Hostiles.commaColumn.eq(10)), [1]);
    expect(await ids(Hostiles.dotColumn.eq(1).not()), [2]);
    expect(await ids(Hostiles.firstName.eq('Bob')), [2]);
    expect(
      await ids(
        Hostiles.commaColumn.eq(10) | Hostiles.apostropheColumn.isNull(),
      ),
      [1, 2],
    );
    expect(await ids(Hostiles.colonColumn.jsonText('y').eq('two')), [2]);
  });

  test('orders by a column whose name needs quoting', () async {
    final rows = await postgrest
        .table(Hostiles.table)
        .selectOnly([Hostiles.id])
        .order(Hostiles.commaColumn.desc());

    expect([for (final row in rows) row.read(Hostiles.id)], [2, 1]);
  });

  test('embeds a relation and columns whose names need quoting', () async {
    for (final relation in [
      Hostiles.kids,
      Hostiles.hintedKids,
      Hostiles.aliasedKids,
    ]) {
      final row = await postgrest
          .table(Hostiles.table)
          .selectOnly([
            Hostiles.id,
            relation.select([Kids.name]),
          ])
          .where(Hostiles.id.eq(1))
          .embedded(
            relation,
            (kids) => kids.where(Kids.parentId.eq(1)).order(Kids.name.desc()),
          )
          .single();

      expect(
        [for (final kid in row.read(relation)) kid.read(Kids.name)],
        ['second', 'first'],
        reason: relation.name,
      );
    }
  });

  test('filters on a relation whose name needs quoting', () async {
    final rows = await postgrest
        .table(Hostiles.table)
        .selectOnly([
          Hostiles.id,
          Hostiles.kids.select([Kids.id]),
        ])
        .where(Hostiles.kids.isNull());

    expect([for (final row in rows) row.read(Hostiles.id)], [2]);
  });

  test('upserts on a conflict column whose name needs quoting', () async {
    await postgrest
        .table(Hostiles.table)
        .upsert(
          {
            'id': 1,
            'first name': 'Ada Lovelace',
            'c,d': 10,
          },
          onConflict: [Hostiles.commaColumn],
        );

    final row = await postgrest
        .table(Hostiles.table)
        .selectOnly([Hostiles.firstName])
        .where(Hostiles.id.eq(1))
        .single();
    expect(row.read(Hostiles.firstName), 'Ada Lovelace');
  });
}
