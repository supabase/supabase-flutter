import 'package:postgrest/postgrest.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late MockSupabaseHttpClient httpClient;
  late PostgrestClient client;

  setUp(() {
    httpClient = MockSupabaseHttpClient();
    client = PostgrestClient('http://localhost:3000', httpClient: httpClient);
  });

  // Postgres sends a whole `float8` such as `4.0` as the JSON number `4`
  test('rpc<double> reads a whole number as a double', () async {
    httpClient.stub(4, path: '/rpc/average_rating');
    expect(await client.rpc<double>('average_rating'), 4.0);
  });

  // Postgres sends a `NaN` or `Infinity` float as a JSON string
  test('rpc<double> reads a non-finite number', () async {
    httpClient.stub('-Infinity', path: '/rpc/average_rating');
    expect(await client.rpc<double>('average_rating'), double.negativeInfinity);

    httpClient.stub('NaN', path: '/rpc/average_rating');
    expect(await client.rpc<double?>('average_rating'), isNaN);
  });

  test('rpc<double?> reads a whole number and null', () async {
    httpClient.stub(4, path: '/rpc/average_rating');
    expect(await client.rpc<double?>('average_rating'), 4.0);

    httpClient.stub(null, path: '/rpc/missing_rating');
    expect(await client.rpc<double?>('missing_rating'), isNull);
  });

  test(
    'rpc typed as a list of scalars reads the elements as that type',
    () async {
      httpClient.stub([1, 2], path: '/rpc/book_ids');
      expect(await client.rpc<List<int>>('book_ids'), [1, 2]);
      expect(await client.rpc<List<num>>('book_ids'), [1, 2]);

      httpClient.stub(['a', 'b'], path: '/rpc/book_titles');
      expect(await client.rpc<List<String>>('book_titles'), ['a', 'b']);

      httpClient.stub([true, false], path: '/rpc/book_flags');
      expect(await client.rpc<List<bool>>('book_flags'), [true, false]);
    },
  );

  test('rpc<List<double>> reads whole and non-finite numbers', () async {
    httpClient.stub([4, 2.5, 'Infinity'], path: '/rpc/ratings');
    expect(await client.rpc<List<double>>('ratings'), [
      4.0,
      2.5,
      double.infinity,
    ]);
  });

  test('rpc<List<num>> reads non-finite numbers', () async {
    httpClient.stub([4, 2.5, 'NaN'], path: '/rpc/ratings');
    final ratings = await client.rpc<List<num>>('ratings');
    expect(ratings.take(2), [4, 2.5]);
    expect(ratings.last, isNaN);
  });

  test('rpc typed as a nullable list reads null and a list', () async {
    httpClient.stub(null, path: '/rpc/tags');
    expect(await client.rpc<List<int>?>('tags'), isNull);

    httpClient.stub([1, 2], path: '/rpc/tags');
    expect(await client.rpc<List<int>?>('tags'), [1, 2]);
  });

  test('rpc typed as a list of nullable scalars keeps null elements', () async {
    httpClient.stub([4, null, 'Infinity'], path: '/rpc/ratings');
    expect(await client.rpc<List<double?>>('ratings'), [
      4.0,
      null,
      double.infinity,
    ]);

    httpClient.stub(['a', null], path: '/rpc/titles');
    expect(await client.rpc<List<String?>?>('titles'), ['a', null]);
  });
}
