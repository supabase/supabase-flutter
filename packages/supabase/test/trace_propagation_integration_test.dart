@Tags(['integration'])
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:supabase/supabase.dart';
import 'package:test/test.dart';

import 'utils.dart';

const _traceId = '0af7651916cd43dd8448eb211c80319c';
const _spanId = 'b7ad6b7169203331';
const _traceparent = '00-$_traceId-$_spanId-01';
const _tracestate = 'vendor=value';
const _baggage = 'user=alice';

/// The local stack reached through a host that is not a Supabase host, since
/// it is not one of the loopback hosts trace headers are sent to.
const _thirdPartyStackUrl = 'http://[::ffff:127.0.0.1]:$localStackPort';

/// Asserts that the trace headers of [TracePropagationOptions] reach
/// PostgREST, and that a redirect keeps them on the way to a Supabase host and
/// drops them on the way to any other host.
void main() {
  test('trace headers reach PostgREST', () async {
    final supabase = _createClient(localStackUrl);
    addTearDown(supabase.dispose);

    final headers = await _requestHeaders(supabase);

    expect(headers['traceparent'], _traceparent);
    expect(headers['tracestate'], _tracestate);
    expect(headers['baggage'], _baggage);
  });

  group('a redirect', () {
    late HttpServer redirector;
    late String redirectTarget;

    setUp(() async {
      redirector = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      redirector.listen(
        (request) => unawaited(_redirect(request, to: redirectTarget)),
      );
    });

    tearDown(() async {
      await redirector.close(force: true);
    });

    SupabaseClient redirectingClient() {
      final supabase = _createClient(
        'http://$localStackHost:${redirector.port}',
      );
      addTearDown(supabase.dispose);
      return supabase;
    }

    test('to a Supabase host keeps the trace headers', () async {
      redirectTarget = 'http://localhost:$localStackPort';

      final headers = await _requestHeaders(redirectingClient());

      expect(headers['traceparent'], _traceparent);
      expect(headers['tracestate'], _tracestate);
      expect(headers['baggage'], _baggage);
    });

    test('to another host drops the trace headers', () async {
      redirectTarget = _thirdPartyStackUrl;

      final headers = await _requestHeaders(redirectingClient());

      expect(headers, isNot(contains('traceparent')));
      expect(headers, isNot(contains('tracestate')));
      expect(headers, isNot(contains('baggage')));
    });

    test('to another origin drops the access token', () async {
      redirectTarget = 'http://localhost:$localStackPort';
      final supabase = _createClient(
        'http://$localStackHost:${redirector.port}',
        key: localStackAnonKey,
        accessToken: () async => localStackServiceRoleKey,
      );
      addTearDown(supabase.dispose);

      final claims =
          await supabase.rpc('request_claims') as Map<String, dynamic>;

      expect(claims['role'], 'anon');
    });
  });
}

SupabaseClient _createClient(
  String url, {
  String key = localStackServiceRoleKey,
  Future<String?> Function()? accessToken,
}) => SupabaseClient(
  url,
  key,
  accessToken: accessToken,
  authOptions: AuthClientOptions(asyncStorage: TestAsyncStorage()),
  tracePropagationOptions: TracePropagationOptions(
    traceContextProvider: () => TraceContext.w3c(
      traceId: _traceId,
      spanId: _spanId,
      tracestate: _tracestate,
      baggage: _baggage,
    ),
  ),
);

Future<Map<String, dynamic>> _requestHeaders(SupabaseClient client) async =>
    await client.rpc('request_headers') as Map<String, dynamic>;

/// Answers [request] with a temporary redirect to the same path on [to].
Future<void> _redirect(HttpRequest request, {required String to}) async {
  await request.drain<void>();
  request.response
    ..statusCode = HttpStatus.temporaryRedirect
    ..headers.set(HttpHeaders.locationHeader, '$to${request.uri}');
  await request.response.close();
}
