@TestOn('vm')
library;

import 'dart:async';

import 'package:http/http.dart';
import 'package:supabase/src/redirect_http_client.dart';
import 'package:supabase/supabase.dart';
import 'package:supabase_common/supabase_common.dart' show IdleTimeout;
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

  group('SameOriginRedirectClient', () {
    for (final location in [
      '$_thirdPartyUrl/landing',
      'https://other.supabase.co/landing',
      'http://project.supabase.co/landing',
      '$_supabaseUrl:8443/landing',
    ]) {
      test('returns a redirect to $location unfollowed', () async {
        stubRedirect('/rest/v1/rpc/fn', location, statusCode: 307);

        final response = await SameOriginRedirectClient(httpClient).post(
          Uri.parse('$_supabaseUrl/rest/v1/rpc/fn'),
          headers: {'apikey': 'secret-key'},
          body: '{"a":1}',
        );

        expect(response.statusCode, 307);
        expect(response.headers['location'], location);
        final [original] = httpClient.requests;
        expect(original.request.followRedirects, isFalse);
      });
    }

    test('keeps the apikey on a redirect within the origin', () async {
      httpClient.stub(null, path: '/landing');
      stubRedirect('/rest/v1/table', '/landing', statusCode: 307);

      await SameOriginRedirectClient(httpClient).get(
        Uri.parse('$_supabaseUrl/rest/v1/table'),
        headers: {'apikey': 'secret-key', 'Authorization': 'Bearer token'},
      );

      final redirected = httpClient.requests.last;
      expect(redirected.url, Uri.parse('$_supabaseUrl/landing'));
      expect(redirected.headers['apikey'], 'secret-key');
      expect(redirected.headers['authorization'], 'Bearer token');
    });

    for (final location in [
      'http://[',
      '$_supabaseUrl:999999999999999999999999/landing',
    ]) {
      test('returns a redirect to $location unfollowed as not a URI', () async {
        stubRedirect('/rest/v1/table', location);

        final response = await SameOriginRedirectClient(
          httpClient,
        ).get(Uri.parse('$_supabaseUrl/rest/v1/table'));

        expect(response.statusCode, 302);
        expect(httpClient.requests, hasLength(1));
      });
    }

    test('returns a redirect to another origin after a redirect within '
        'it', () async {
      stubRedirect('/rest/v1/table', '/bounce');
      stubRedirect('/bounce', '$_thirdPartyUrl/landing');
      final request = Request(
        HttpMethod.get.value,
        Uri.parse('$_supabaseUrl/rest/v1/table'),
      );

      final BaseResponse response = await SameOriginRedirectClient(
        httpClient,
      ).send(request);

      expect(response.statusCode, 302);
      expect(response.request, same(request));
      expect(
        response,
        isA<BaseResponseWithUrl>().having(
          (redirected) => redirected.url,
          'url',
          Uri.parse('$_supabaseUrl/bounce'),
        ),
      );
      expect(httpClient.requests, hasLength(2));
    });

    test('drops the body headers when a 303 turns a POST into a GET', () async {
      httpClient.stub(null, path: '/landing');
      stubRedirect('/rest/v1/rpc/fn', '/landing', statusCode: 303);

      await SameOriginRedirectClient(httpClient).post(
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
        SameOriginRedirectClient(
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

    test('aborts a redirect within the origin with the request', () async {
      stubRedirect('/rest/v1/table', '/landing');
      httpClient.stubStall(path: '/landing');
      final abort = Completer<void>();
      final request = AbortableRequest(
        HttpMethod.get.value,
        Uri.parse('$_supabaseUrl/rest/v1/table'),
        abortTrigger: abort.future,
      );

      final response = SameOriginRedirectClient(httpClient).send(request);
      await pumpEventQueue();
      abort.complete();

      await expectLater(response, throwsA(isA<RequestAbortedException>()));
      expect(httpClient.requests, hasLength(2));
    }, timeout: const Timeout(Duration(seconds: 5)));

    test('aborts a redirect within the origin with a request aborted before '
        'the redirect arrives', () async {
      final abort = Completer<void>();
      httpClient
        ..stubHandler((_) {
          abort.complete();
          return Response('', 302, headers: {'location': '/landing'});
        }, path: '/rest/v1/table')
        ..stubStall(path: '/landing');
      final request = AbortableRequest(
        HttpMethod.get.value,
        Uri.parse('$_supabaseUrl/rest/v1/table'),
        abortTrigger: abort.future,
      );

      await expectLater(
        SameOriginRedirectClient(httpClient).send(request),
        throwsA(isA<RequestAbortedException>()),
      );
      expect(httpClient.requests, hasLength(2));
    }, timeout: const Timeout(Duration(seconds: 5)));

    test('aborts a 307 that sends the body again with the request', () async {
      stubRedirect('/rest/v1/rpc/fn', '/landing', statusCode: 307);
      httpClient.stubStall(path: '/landing');
      final abort = Completer<void>();
      final request = AbortableRequest(
        HttpMethod.post.value,
        Uri.parse('$_supabaseUrl/rest/v1/rpc/fn'),
        abortTrigger: abort.future,
      )..body = '{"a":1}';

      final response = SameOriginRedirectClient(httpClient).send(request);
      await pumpEventQueue();
      abort.complete();

      await expectLater(response, throwsA(isA<RequestAbortedException>()));
      final redirected = httpClient.requests.last;
      expect(redirected.method, HttpMethod.post.value);
      expect(redirected.body, '{"a":1}');
    }, timeout: const Timeout(Duration(seconds: 5)));

    test(
      'restarts the idle timeout on every redirect within the origin',
      () async {
        const hopDuration = Duration(milliseconds: 200);
        httpClient
          ..stubHandler((_) async {
            await Future<void>.delayed(hopDuration);
            return Response('', 307, headers: {'location': '/landing'});
          }, path: '/rest/v1/table')
          ..stubHandler((_) async {
            await Future<void>.delayed(hopDuration);
            return Response('ok', 200);
          }, path: '/landing');
        final idleTimeout = IdleTimeout(const Duration(milliseconds: 300));
        final request = idleTimeout.request(
          HttpMethod.post.value,
          Uri.parse('$_supabaseUrl/rest/v1/table'),
        )..body = '{"a":1}';

        final response = await idleTimeout.send(
          request,
          SameOriginRedirectClient(httpClient),
        );

        expect(await response.stream.bytesToString(), 'ok');
        expect(httpClient.requests, hasLength(2));
      },
    );

    test('leaves redirects to the inner client when disabled', () async {
      stubRedirect('/rest/v1/table', '$_thirdPartyUrl/landing');
      final request = Request(
        HttpMethod.get.value,
        Uri.parse('$_supabaseUrl/rest/v1/table'),
      )..followRedirects = false;

      final response = await SameOriginRedirectClient(
        httpClient,
      ).send(request);

      expect(response.statusCode, 302);
      expect(httpClient.requests, hasLength(1));
    });
  });

  test('SupabaseClient returns a cross-origin redirect as an error', () async {
    stubRedirect('/rest/v1/table', '$_thirdPartyUrl/landing');
    final supabase = testSupabaseClient(
      url: _supabaseUrl,
      publishableKey: 'sb_secret_key',
      httpClient: httpClient,
    );
    addTearDown(supabase.dispose);

    await expectLater(
      () => supabase.from('table').select(),
      throwsA(isA<PostgrestException>()),
    );
    expect(httpClient.requests, hasLength(1));
  });
}
