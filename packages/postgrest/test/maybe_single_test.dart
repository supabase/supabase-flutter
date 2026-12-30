import 'package:postgrest/postgrest.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late MockSupabaseHttpClient httpClient;
  late PostgrestClient postgrest;

  setUp(() {
    httpClient = MockSupabaseHttpClient();
    postgrest = PostgrestClient('https://example.com', httpClient: httpClient);
  });

  test('maybeSingle() does not override the Accept header of a read', () async {
    httpClient.stub([], path: '/users');

    await postgrest.from('users').select().maybeSingle();

    expect(
      httpClient.requests.single.headers['Accept'],
      isNot('application/vnd.pgrst.object+json'),
    );
  });

  test(
    'maybeSingle().count() returns null data and count 0 when no rows match',
    () async {
      httpClient.stub(
        [],
        path: '/users',
        headers: {'content-range': '*/0'},
      );

      final response = await postgrest
          .from('users')
          .select()
          .eq('name', 'x')
          .maybeSingle()
          .count();

      expect(response.data, isNull);
      expect(response.count, 0);
    },
  );

  test('maybeSingle() throws when a read returns more than one row', () async {
    httpClient.stub([
      {'name': 'a'},
      {'name': 'b'},
    ], path: '/users');

    await expectLater(
      () => postgrest.from('users').select().maybeSingle(),
      throwsA(
        isA<PostgrestApiException>()
            .having((e) => e.statusCode, 'statusCode', 406)
            .having((e) => e.errorCode, 'errorCode', 'PGRST116')
            .having(
              (e) => e.details,
              'details',
              'Results contain 2 rows, application/vnd.pgrst.object+json '
                  'requires 1 row',
            ),
      ),
    );
  });

  test('maybeSingle() surfaces a real error unchanged', () async {
    httpClient.stub(
      {
        'code': '42501',
        'details': 'Policy check failed',
        'hint': 'Check your RLS policies',
        'message': 'permission denied for table users',
      },
      path: '/users',
      statusCode: 403,
    );

    await expectLater(
      () => postgrest.from('users').select().maybeSingle(),
      throwsA(
        isA<PostgrestApiException>()
            .having((e) => e.statusCode, 'statusCode', 403)
            .having((e) => e.errorCode, 'errorCode', '42501')
            .having((e) => e.hint, 'hint', 'Check your RLS policies')
            .having((e) => e.details, 'details', 'Policy check failed'),
      ),
    );
  });

  test('maybeSingle() counts the rows of a function call', () async {
    httpClient.stub(
      [
        {'name': 'a'},
        {'name': 'b'},
      ],
      path: '/rpc/find_users',
      method: HttpMethod.post,
      headers: {'content-range': '0-1/*'},
    );

    await expectLater(
      () => postgrest.rpc('find_users').maybeSingle(),
      throwsA(
        isA<PostgrestApiException>()
            .having((e) => e.errorCode, 'errorCode', 'PGRST116')
            .having((e) => e.details, 'details', contains('2 rows')),
      ),
    );
  });

  test(
    'maybeSingle() counts the rows of a read from the Content-Range',
    () async {
      httpClient.stub(
        [
          {'name': 'a'},
        ],
        path: '/users',
        headers: {'content-range': '5-6/*'},
      );

      await expectLater(
        () => postgrest.from('users').select().maybeSingle(),
        throwsA(
          isA<PostgrestApiException>()
              .having((e) => e.errorCode, 'errorCode', 'PGRST116')
              .having((e) => e.details, 'details', contains('2 rows')),
        ),
      );
    },
  );

  test('maybeSingle() resolves a read with a range of * to null', () async {
    httpClient.stub(
      [
        {'name': 'a'},
      ],
      path: '/users',
      headers: {'content-range': '*/1'},
    );

    expect(await postgrest.from('users').select().maybeSingle(), isNull);
  });

  test(
    'maybeSingle() resolves an offset range of one row to the row',
    () async {
      httpClient.stub(
        [
          {'name': 'a'},
        ],
        path: '/users',
        headers: {'content-range': '5-5/10'},
      );

      expect(await postgrest.from('users').select().maybeSingle(), {
        'name': 'a',
      });
    },
  );

  test('maybeSingle() throws when a HEAD request counts two rows', () async {
    httpClient.stub(
      null,
      path: '/users',
      method: HttpMethod.head,
      headers: {'content-range': '0-1/*'},
    );

    await expectLater(
      () => postgrest.from('users').select().maybeSingle().head(),
      throwsA(
        isA<PostgrestApiException>()
            .having((e) => e.errorCode, 'errorCode', 'PGRST116')
            .having((e) => e.details, 'details', contains('2 rows')),
      ),
    );
  });

  test('maybeSingle() completes a HEAD request that counts one row', () async {
    httpClient.stub(
      null,
      path: '/users',
      method: HttpMethod.head,
      headers: {'content-range': '0-0/*'},
    );

    await postgrest.from('users').select().maybeSingle().head();

    expect(httpClient.requests.single.method, HttpMethod.head.value);
  });

  test('maybeSingle() then explain() resolves to the text plan', () async {
    const plan = 'Seq Scan on users  (cost=0.00..25.88 rows=6 width=36)';
    httpClient.stubText(
      plan,
      path: '/users',
      contentType: 'application/vnd.pgrst.plan+text',
    );

    expect(
      await postgrest.from('users').select().maybeSingle().explain(),
      plan,
    );
  });

  test('maybeSingle() rejects a function returning an array value', () async {
    httpClient.stub(
      [1, 2, 3],
      path: '/rpc/numbers',
      method: HttpMethod.post,
      headers: {'content-range': '0-0/*'},
    );

    await expectLater(
      () => postgrest.rpc('numbers').maybeSingle(),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          allOf(contains('List<dynamic>'), contains('client.rpc.value')),
        ),
      ),
    );
  });

  test('maybeSingle() rejects a function returning a scalar', () async {
    httpClient.stub(
      5,
      path: '/rpc/count_users',
      method: HttpMethod.post,
      headers: {'content-range': '0-0/*'},
    );

    await expectLater(
      () => postgrest.rpc('count_users').maybeSingle(),
      throwsA(isA<StateError>()),
    );
  });

  test('csv() after maybeSingle() resolves to the CSV text', () async {
    httpClient.stubText('id\n1', path: '/users', contentType: 'text/csv');

    final csv = await postgrest.from('users').select().maybeSingle().csv();

    expect(csv, 'id\n1');
    expect(httpClient.requests.single.headers['Accept'], 'text/csv');
  });

  test('geojson() after maybeSingle() resolves to the collection', () async {
    final collection = {
      'type': 'FeatureCollection',
      'features': [
        {'type': 'Feature'},
        {'type': 'Feature'},
      ],
    };
    httpClient.stub(
      collection,
      path: '/users',
      headers: {'content-range': '0-1/*'},
    );

    final result = await postgrest
        .from('users')
        .select()
        .maybeSingle()
        .geojson();

    expect(result, collection);
  });
}
