@TestOn('vm')
library;

import 'package:http/http.dart';
import 'package:supabase/src/redirect_http_client.dart';
import 'package:test/test.dart';

import 'utils.dart';

const _supabaseUrl = 'https://project.supabase.co';
const _thirdPartyUrl = 'https://thirdparty.example';

void main() {
  late MockSupabaseHttpClient httpClient;

  setUp(() {
    httpClient = MockSupabaseHttpClient();
  });

  void stubRedirect(String path, String location, {int statusCode = 302}) {
    httpClient.stubHandler(
      (_) => Response('', statusCode, headers: {'location': location}),
      path: path,
    );
  }

  group('CrossOriginRedirectClient', () {
    test('drops the apikey and credentials on a redirect to another '
        'origin', () async {
      httpClient.stub(null, path: '/landing');
      stubRedirect('/rest/v1/table', '$_thirdPartyUrl/landing');

      final response = await CrossOriginRedirectClient(httpClient).get(
        Uri.parse('$_supabaseUrl/rest/v1/table'),
        headers: {
          'apikey': 'secret-key',
          'Authorization': 'Bearer secret-key',
          'Cookie': 'session=value',
          'X-Client-Info': 'supabase-dart',
        },
      );

      expect(response.statusCode, 200);
      final [original, redirected] = httpClient.requests;
      expect(original.request.followRedirects, isFalse);
      expect(original.headers['apikey'], 'secret-key');
      expect(redirected.url, Uri.parse('$_thirdPartyUrl/landing'));
      expect(redirected.headers.containsKey('apikey'), isFalse);
      expect(redirected.headers.containsKey('authorization'), isFalse);
      expect(redirected.headers.containsKey('cookie'), isFalse);
      expect(redirected.headers['x-client-info'], 'supabase-dart');
    });

    test('drops the apikey when only the port changes', () async {
      httpClient.stub(null, path: '/landing');
      stubRedirect('/rest/v1/table', '$_supabaseUrl:8443/landing');

      await CrossOriginRedirectClient(httpClient).get(
        Uri.parse('$_supabaseUrl/rest/v1/table'),
        headers: {'apikey': 'secret-key'},
      );

      expect(httpClient.requests.last.headers.containsKey('apikey'), isFalse);
    });

    test('keeps the apikey on a redirect within the origin', () async {
      httpClient.stub(null, path: '/landing');
      stubRedirect('/rest/v1/table', '/landing', statusCode: 307);

      await CrossOriginRedirectClient(httpClient).get(
        Uri.parse('$_supabaseUrl/rest/v1/table'),
        headers: {'apikey': 'secret-key', 'Authorization': 'Bearer token'},
      );

      final redirected = httpClient.requests.last;
      expect(redirected.url, Uri.parse('$_supabaseUrl/landing'));
      expect(redirected.headers['apikey'], 'secret-key');
      expect(redirected.headers['authorization'], 'Bearer token');
    });

    test('does not restore the apikey on a redirect back', () async {
      httpClient.stub(null, path: '/landing');
      stubRedirect('/rest/v1/table', '$_thirdPartyUrl/bounce');
      stubRedirect('/bounce', '$_supabaseUrl/landing');

      await CrossOriginRedirectClient(httpClient).get(
        Uri.parse('$_supabaseUrl/rest/v1/table'),
        headers: {'apikey': 'secret-key'},
      );

      final redirected = httpClient.requests.last;
      expect(redirected.url, Uri.parse('$_supabaseUrl/landing'));
      expect(redirected.headers.containsKey('apikey'), isFalse);
    });

    test('drops the body headers when a 303 turns a POST into a GET', () async {
      httpClient.stub(null, path: '/landing');
      stubRedirect('/rest/v1/rpc/fn', '/landing', statusCode: 303);

      await CrossOriginRedirectClient(httpClient).post(
        Uri.parse('$_supabaseUrl/rest/v1/rpc/fn'),
        headers: {'Content-Type': 'application/json'},
        body: '{"a":1}',
      );

      final redirected = httpClient.requests.last;
      expect(redirected.method, HttpMethod.get.value);
      expect(redirected.headers.containsKey('content-type'), isFalse);
    });

    test('detects a redirect back to the requested URL as a loop', () async {
      stubRedirect('/first', '$_supabaseUrl/second');
      stubRedirect('/second', '$_supabaseUrl/first');

      await expectLater(
        CrossOriginRedirectClient(
          httpClient,
        ).get(Uri.parse('$_supabaseUrl/first')),
        throwsA(
          isA<ClientException>().having(
            (error) => error.message,
            'message',
            'Redirect loop detected',
          ),
        ),
      );
      expect(httpClient.requests, hasLength(2));
    });

    test('leaves redirects to the inner client when disabled', () async {
      stubRedirect('/rest/v1/table', '$_thirdPartyUrl/landing');
      final request = Request(
        HttpMethod.get.value,
        Uri.parse('$_supabaseUrl/rest/v1/table'),
      )..followRedirects = false;

      final response = await CrossOriginRedirectClient(
        httpClient,
      ).send(request);

      expect(response.statusCode, 302);
      expect(httpClient.requests, hasLength(1));
    });
  });

  test('SupabaseClient drops the apikey on a cross-origin redirect', () async {
    httpClient.stub(<Object>[], path: '/landing');
    stubRedirect('/rest/v1/table', '$_thirdPartyUrl/landing');
    final supabase = testSupabaseClient(
      url: _supabaseUrl,
      publishableKey: 'sb_secret_key',
      httpClient: httpClient,
    );
    addTearDown(supabase.dispose);

    await supabase.from('table').select();

    final [original, redirected] = httpClient.requests;
    expect(original.headers['apikey'], 'sb_secret_key');
    expect(redirected.url, Uri.parse('$_thirdPartyUrl/landing'));
    expect(redirected.headers.containsKey('apikey'), isFalse);
    expect(redirected.headers.containsKey('authorization'), isFalse);
  });
}
