import 'package:supabase/supabase.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late MockSupabaseHttpClient httpClient;

  setUp(() {
    httpClient = MockSupabaseHttpClient()..stubTable('items', rows: []);
  });

  SupabaseClient createClient({
    Map<String, String>? headers,
    Map<String, String> clientInfoParameters = const {},
  }) {
    final client = SupabaseClient(
      'http://localhost:54321',
      'sb_publishable_key',
      httpClient: httpClient,
      headers: headers,
      clientInfoParameters: clientInfoParameters,
    );
    addTearDown(client.dispose);
    return client;
  }

  List<String> sentClientInfo() => [
    for (final request in httpClient.requestsTo('/rest/v1/items'))
      for (final MapEntry(:key, :value) in request.headers.entries)
        if (key.toLowerCase() == 'x-client-info') value,
  ];

  test('appends the parameters to the value of the SDK', () async {
    final defaultClientInfo = createClient().headers['X-Client-Info'];
    final client = createClient(
      clientInfoParameters: {'via': 'example-lib/1.2.0'},
    );

    await client.from('items').select();

    expect(sentClientInfo(), ['$defaultClientInfo; via=example-lib/1.2.0']);
  });

  test('appends the parameters to the value of the application', () async {
    final client = createClient(
      headers: {'x-client-info': 'my-app/1.0'},
      clientInfoParameters: {'via': 'example-lib/1.2.0'},
    );

    await client.from('items').select();

    expect(sentClientInfo(), ['my-app/1.0; via=example-lib/1.2.0']);
    expect(client.headers.keys, contains('X-Client-Info'));
    expect(client.headers.keys, isNot(contains('x-client-info')));
  });

  test('keeps the parameters when the headers are replaced', () async {
    final client = createClient(
      clientInfoParameters: {'via': 'example-lib/1.2.0'},
    );
    final clientInfo = client.headers['X-Client-Info'];

    client.headers = {'apikey': 'sb_publishable_key'};
    expect(client.headers['X-Client-Info'], clientInfo);

    client.headers = {...client.headers, 'x-tenant': 'acme'};
    expect(client.headers['X-Client-Info'], clientInfo);

    client.headers = {'X-Client-Info': 'my-app/1.0'};
    expect(
      client.headers['X-Client-Info'],
      'my-app/1.0; via=example-lib/1.2.0',
    );
  });

  test('keeps the headers when replacing them is rejected', () {
    final client = createClient(
      clientInfoParameters: {'via': 'example-lib/1.2.0'},
    );
    final headers = client.headers;

    expect(
      () => client.headers = {
        'X-Client-Info': 'my-app/1.0; via=other/1.0',
        'x-tenant': 'acme',
      },
      throwsArgumentError,
    );
    expect(client.headers, headers);
  });

  test('rejects a reserved key when the client is created', () {
    expect(
      () => SupabaseClient(
        'http://localhost:54321',
        'sb_publishable_key',
        httpClient: httpClient,
        clientInfoParameters: {'runtime': 'node'},
      ),
      throwsArgumentError,
    );
  });

  test('rejects a key the application value already has', () {
    expect(
      () => SupabaseClient(
        'http://localhost:54321',
        'sb_publishable_key',
        httpClient: httpClient,
        headers: {'X-Client-Info': 'my-app/1.0; via=other/1.0'},
        clientInfoParameters: {'via': 'example-lib/1.2.0'},
      ),
      throwsArgumentError,
    );
  });
}
