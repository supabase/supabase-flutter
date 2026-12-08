@TestOn('browser')
library;

import 'package:http/browser_client.dart';
import 'package:http/http.dart';
import 'package:supabase/src/redirect_http_client.dart';
import 'package:test/test.dart';

import '../utils.dart';

const _supabaseUrl = 'https://project.supabase.co';

void main() {
  late MockSupabaseHttpClient httpClient;

  setUp(() {
    httpClient = MockSupabaseHttpClient();
  });

  group('SameOriginRedirectClient', () {
    test('asks the browser not to follow a redirect', () async {
      httpClient.stubHandler(
        (_) => Response('', 302, headers: {'location': '/landing'}),
        path: '/rest/v1/table',
      );

      final response = await SameOriginRedirectClient(
        httpClient,
      ).get(Uri.parse('$_supabaseUrl/rest/v1/table'));

      expect(response.statusCode, 302);
      final [request] = httpClient.requests;
      expect(request.request.followRedirects, isFalse);
    });

    group('with a server redirecting to another origin', () {
      late Uri url;

      setUp(() async {
        final channel = spawnHybridUri('redirect_server.dart');
        final port = await channel.stream.first as int;
        url = Uri.parse('http://127.0.0.1:$port/rest/v1/table');
      });

      test('the browser follows the redirect on its own', () async {
        final client = BrowserClient();
        addTearDown(client.close);

        final response = await client.get(url);

        expect(response.statusCode, 200);
      });

      test('fails the request instead of following the redirect', () async {
        final client = SameOriginRedirectClient(BrowserClient());
        addTearDown(client.close);

        await expectLater(client.get(url), throwsA(isA<ClientException>()));
      });
    });
  });
}
