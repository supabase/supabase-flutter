// ignore_for_file: experimental_member_use

import 'package:postgrest/postgrest.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

extension type const Plan(Map<String, dynamic> _json) implements Object {}

extension type const Tier(Map<String, dynamic> _json) implements Object {}

class Plans {
  static const table = PostgrestTable<Plan, Never, Never>(
    'plans',
    Plan.new,
    primaryKey: [id],
    relations: [tiers, tiersAsOrder],
  );
  static const id = PostgrestColumn<Plan, int>('id');
  static const limit = PostgrestColumn<Plan, int>('limit');
  static const name = PostgrestColumn<Plan, String>('name');
  static const tiers = PostgrestToManyRelation<Plan, Tier>(
    'tiers',
    columns: [id],
    referencedTable: 'tiers',
    referencedColumns: [Tiers.planId],
  );
  static const tiersAsOrder = PostgrestToManyRelation<Plan, Tier>(
    'tiers',
    alias: 'order',
    columns: [id],
    referencedTable: 'tiers',
    referencedColumns: [Tiers.planId],
  );
}

class Tiers {
  static const planId = PostgrestColumn<Tier, int>('plan_id');
  static const order = PostgrestColumn<Tier, int>('order');
}

void main() {
  late MockSupabaseHttpClient httpClient;
  late PostgrestClient client;

  setUp(() {
    httpClient = MockSupabaseHttpClient()..stub([]);
    client = PostgrestClient('http://localhost:3000', httpClient: httpClient);
  });

  tearDown(() async {
    await client.dispose();
  });

  Map<String, String> sent() => httpClient.requests.last.queryParameters;

  group('a column PostgREST reads as a request option is quoted', () {
    for (final column in [
      'select',
      'columns',
      'on_conflict',
      'order',
      'limit',
      'offset',
      'and',
      'or',
    ]) {
      test(column, () async {
        await client.from('t').select('id').eq(column, 1);

        expect(sent()['"$column"'], 'eq.1');
        expect(sent()[column], isNot('eq.1'));
      });
    }
  });

  group('every column filter method quotes the column', () {
    final filters =
        <
          String,
          PostgrestFilterBuilder<PostgrestList> Function(
            PostgrestFilterBuilder<PostgrestList>,
          )
        >{
          'not': (q) => q.not('limit', 'eq', 1),
          'eq': (q) => q.eq('limit', 1),
          'neq': (q) => q.neq('limit', 1),
          'gt': (q) => q.gt('limit', 1),
          'gte': (q) => q.gte('limit', 1),
          'lt': (q) => q.lt('limit', 1),
          'lte': (q) => q.lte('limit', 1),
          'like': (q) => q.like('limit', '%a%'),
          'likeAllOf': (q) => q.likeAllOf('limit', ['%a%']),
          'likeAnyOf': (q) => q.likeAnyOf('limit', ['%a%']),
          'ilike': (q) => q.ilike('limit', '%a%'),
          'ilikeAllOf': (q) => q.ilikeAllOf('limit', ['%a%']),
          'ilikeAnyOf': (q) => q.ilikeAnyOf('limit', ['%a%']),
          'isFilter': (q) => q.isFilter('limit', null),
          'isUnknown': (q) => q.isUnknown('limit'),
          'inFilter': (q) => q.inFilter('limit', [1, 2]),
          'notInFilter': (q) => q.notInFilter('limit', [1, 2]),
          'contains': (q) => q.contains('limit', [1]),
          'containedBy': (q) => q.containedBy('limit', [1]),
          'rangeLt': (q) => q.rangeLt('limit', '[1,2)'),
          'rangeGt': (q) => q.rangeGt('limit', '[1,2)'),
          'rangeGte': (q) => q.rangeGte('limit', '[1,2)'),
          'rangeLte': (q) => q.rangeLte('limit', '[1,2)'),
          'rangeAdjacent': (q) => q.rangeAdjacent('limit', '[1,2)'),
          'overlaps': (q) => q.overlaps('limit', [1]),
          'textSearch': (q) => q.textSearch('limit', 'a'),
          'filter': (q) => q.filter('limit', 'eq', 1),
          'filter with in': (q) => q.filter('limit', 'in', [1, 2]),
          'match': (q) => q.match({'limit': 1}),
          'matchRegex': (q) => q.matchRegex('limit', '^a'),
          'imatchRegex': (q) => q.imatchRegex('limit', '^a'),
          'isDistinct': (q) => q.isDistinct('limit', 1),
        };

    for (final MapEntry(key: name, value: apply) in filters.entries) {
      test(name, () async {
        await apply(client.from('t').select('id'));

        expect(sent().keys, contains('"limit"'));
        expect(sent().keys, isNot(contains('limit')));
      });
    }
  });

  test('a delete filtered on a reserved column quotes it', () async {
    await client.from('t').delete().eq('limit', 100);

    expect(httpClient.requests.last.url.query, '%22limit%22=eq.100');
  });

  group('after an embed path', () {
    for (final segment in ['order', 'limit', 'offset', 'and', 'or']) {
      test('quotes a last segment named $segment', () async {
        await client.from('t').select('id,plans(*)').eq('plans.$segment', 1);

        expect(sent()['plans."$segment"'], 'eq.1');
      });
    }

    for (final segment in ['select', 'columns', 'on_conflict', 'name']) {
      test('leaves a last segment named $segment bare', () async {
        await client.from('t').select('id,plans(*)').eq('plans.$segment', 1);

        expect(sent()['plans.$segment'], 'eq.1');
      });
    }

    test('leaves the embed path bare', () async {
      await client.from('t').select('id,limit(*)').eq('limit.name', 1);

      expect(sent()['limit.name'], 'eq.1');
    });
  });

  test('leaves other columns bare', () async {
    await client.from('t').select('id').eq('name', 1).eq('limits', 2);

    expect(sent(), containsPair('name', 'eq.1'));
    expect(sent(), containsPair('limits', 'eq.2'));
  });

  test('sends a column the caller already quoted unchanged', () async {
    await client
        .from('t')
        .select('id,plans(*)')
        .eq('"limit"', 1)
        .eq('plans."order"', 2);

    expect(sent(), containsPair('"limit"', 'eq.1'));
    expect(sent(), containsPair('plans."order"', 'eq.2'));
  });

  group('keys the SDK builds as options stay bare', () {
    test('or and its columns', () async {
      await client.from('t').select('id').or('limit.eq.1,order.eq.2');

      expect(sent(), containsPair('or', '(limit.eq.1,order.eq.2)'));
    });

    test('or on a referenced table', () async {
      await client
          .from('t')
          .select('id,plans(*)')
          .or('limit.eq.1', referencedTable: 'plans');

      expect(sent(), containsPair('plans.or', '(limit.eq.1)'));
    });

    test('transforms', () async {
      await client
          .from('t')
          .select('id')
          .order('id')
          .order('id', referencedTable: 'plans')
          .limit(1)
          .limit(2, referencedTable: 'plans')
          .range(0, 4, referencedTable: 'tiers');

      expect(
        sent().keys,
        containsAll([
          'select',
          'order',
          'plans.order',
          'limit',
          'plans.limit',
          'tiers.offset',
          'tiers.limit',
        ]),
      );
    });

    test('on_conflict and columns of an upsert', () async {
      await client
          .from('t')
          .upsert(
            [
              {'id': 1, 'limit': 2},
            ],
            onConflict: 'id',
            defaultToNull: false,
          );

      expect(sent().keys, containsAll(['on_conflict', 'columns']));
    });
  });

  group('typed filters', () {
    test('quote a reserved column', () async {
      await client
          .table(Plans.table)
          .select()
          .where(Plans.limit.eq(1) & Plans.name.eq('a'));

      expect(sent(), containsPair('"limit"', 'eq.1'));
      expect(sent(), containsPair('name', 'eq.a'));
    });

    test('quote a negated reserved column', () async {
      await client.table(Plans.table).select().where(Plans.limit.eq(1).not());

      expect(sent(), containsPair('"limit"', 'not.eq.1'));
    });

    test('keep or and its columns bare', () async {
      await client
          .table(Plans.table)
          .select()
          .where(Plans.limit.eq(1) | Plans.id.eq(2));

      expect(sent(), containsPair('or', '(limit.eq.1,id.eq.2)'));
    });

    test('keep not.or bare', () async {
      await client
          .table(Plans.table)
          .select()
          .where((Plans.limit.eq(1) | Plans.id.eq(2)).not());

      expect(sent(), containsPair('not.or', '(limit.eq.1,id.eq.2)'));
    });

    test('quote a reserved column in an embedded scope', () async {
      await client
          .table(Plans.table)
          .selectOnly([Plans.id, Plans.tiers.select()])
          .embedded(Plans.tiers, (tiers) => tiers.where(Tiers.order.eq(1)));

      expect(sent(), containsPair('tiers."order"', 'eq.1'));
    });

    test('quote a reserved column of a raw operand', () async {
      await client
          .table(Plans.table)
          .select()
          .where(Plans.limit.raw('eq.1') & Plans.limit.raw('gt.0').not());

      expect(httpClient.requests.last.url.queryParametersAll['"limit"'], [
        'eq.1',
        'not.gt.0',
      ]);
    });

    test(
      'quote a reserved column of a raw operand in an embedded scope',
      () async {
        await client
            .table(Plans.table)
            .selectOnly([Plans.id, Plans.tiers.select()])
            .embedded(
              Plans.tiers,
              (tiers) => tiers.where(Tiers.order.raw('eq.1')),
            );

        expect(sent(), containsPair('tiers."order"', 'eq.1'));
      },
    );

    test('quote an embed null check on a reserved key', () async {
      await client
          .table(Plans.table)
          .selectOnly([Plans.id, Plans.tiersAsOrder.select()])
          .where(
            Plans.tiersAsOrder.isNull() & Plans.tiersAsOrder.isNull().not(),
          );

      expect(httpClient.requests.last.url.queryParametersAll['"order"'], [
        'is.null',
        'not.is.null',
      ]);
    });

    test('keep an embed null check on a reserved key bare in or', () async {
      await client
          .table(Plans.table)
          .selectOnly([Plans.id, Plans.tiersAsOrder.select()])
          .where(Plans.tiersAsOrder.isNull() | Plans.id.eq(1));

      expect(sent(), containsPair('or', '(order.is.null,id.eq.1)'));
    });

    test('send a raw filter as written', () async {
      await client
          .table(Plans.table)
          .select()
          .where(PostgrestFilter.raw('limit', 'eq.1'));

      expect(sent(), containsPair('limit', 'eq.1'));
    });
  });
}
