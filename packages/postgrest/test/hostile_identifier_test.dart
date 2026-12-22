import 'package:postgrest/postgrest.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

extension type const Hostile(Map<String, dynamic> _json) implements Object {}

extension type const Kid(Map<String, dynamic> _json) implements Object {}

class Hostiles {
  static const table = PostgrestTable<Hostile, Map<String, Object?>, Never>(
    'hostile_identifiers',
    Hostile.new,
    primaryKey: [id],
    relations: [kids],
  );
  static const id = PostgrestColumn<Hostile, int>('id');
  static const firstName = PostgrestColumn<Hostile, String>('first name');
  static const commaColumn = PostgrestColumn<Hostile, int>('c,d');
  static const apostropheColumn = PostgrestNullableColumn<Hostile, String>(
    "g'h",
  );
  static const colonColumn = PostgrestNullableColumn<Hostile, PostgrestJson>(
    'e:f',
  );
  static const kids = PostgrestToManyRelation<Hostile, Kid>(
    'k:ids!k:ids_parent id_fkey',
    alias: 'my kids',
    columns: [id],
    referencedTable: 'k:ids',
    referencedColumns: [Kids.parentId],
  );
}

class Kids {
  static const parentId = PostgrestColumn<Kid, int>('parent id');
  static const name = PostgrestColumn<Kid, String>('p q');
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

  test('a plain name is sent bare', () async {
    await client
        .table(Hostiles.table)
        .selectOnly([Hostiles.id])
        .where(Hostiles.id.eq(1))
        .order(Hostiles.id);

    expect(sent(), {'select': 'id', 'id': 'eq.1', 'order': 'id'});
  });

  test('a column name that needs quoting is quoted everywhere', () async {
    await client
        .table(Hostiles.table)
        .selectOnly([Hostiles.firstName, Hostiles.commaColumn])
        .where(
          Hostiles.commaColumn.eq(1) &
              (Hostiles.firstName.eq('a') |
                  Hostiles.apostropheColumn.isNull()) &
              Hostiles.colonColumn.jsonText('x').eq('y'),
        )
        .order(Hostiles.apostropheColumn.desc());

    expect(sent(), {
      'select': '"first name","c,d"',
      '"c,d"': 'eq.1',
      'or': '("first name".eq.a,"g\'h".is.null)',
      '"e:f"->>"x"': 'eq.y',
      'order': '"g\'h".desc',
    });
  });

  test('a relation name that needs quoting is quoted everywhere', () async {
    await client
        .table(Hostiles.table)
        .selectOnly([
          Hostiles.kids.select([Kids.name]),
        ])
        .where(Hostiles.kids.isNull().not())
        .embedded(
          Hostiles.kids,
          (kids) => kids.where(Kids.parentId.eq(1)).order(Kids.name),
        );

    expect(sent(), {
      'select': '"my kids":"k:ids"!"k:ids_parent id_fkey"("p q")',
      '"my kids"': 'not.is.null',
      '"my kids"."parent id"': 'eq.1',
      '"my kids".order': '"p q"',
    });
  });

  test('an upsert conflict column that needs quoting is quoted', () async {
    await client
        .table(Hostiles.table)
        .upsert(
          {
            'c,d': 1,
          },
          onConflict: [Hostiles.commaColumn, Hostiles.firstName],
        );

    expect(sent()['on_conflict'], '"c,d","first name"');
  });
}
