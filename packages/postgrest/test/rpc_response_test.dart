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
}
