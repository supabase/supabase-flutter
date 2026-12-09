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

/// The path prefix the redirector moves every request under, and forwards
/// the requests under it to the local stack.
const _movedPrefix = '/moved';

/// Asserts that trace headers reach PostgREST, and that a redirect within the
/// origin of a request keeps them and the access token, while a redirect to
/// another origin is not followed.
void main() {
  test('trace headers reach PostgREST', () async {
    final supabase = _createClient(localStackUrl);
    addTearDown(supabase.dispose);

    final headers = await _requestHeaders(supabase);

    expect(headers['traceparent'], _traceparent);
    expect(headers['tracestate'], _tracestate);
    expect(headers['baggage'], _baggage);
  });

  test('an originated trace reaches PostgREST', () async {
    final supabase = SupabaseClient(
      localStackUrl,
      localStackServiceRoleKey,
      authOptions: AuthClientOptions(asyncStorage: TestAsyncStorage()),
    );
    addTearDown(supabase.dispose);

    final headers = await _requestHeaders(supabase);

    expect(
      headers['traceparent'],
      matches(RegExp(r'^00-[0-9a-f]{32}-[0-9a-f]{16}-0[01]$')),
    );
  });

  group('a redirect', () {
    late HttpServer redirector;
    late HttpClient forwarder;
    late String redirectTarget;

    setUp(() async {
      forwarder = HttpClient()..autoUncompress = false;
      redirector = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      redirector.listen(
        (request) => unawaited(
          request.uri.path.startsWith('$_movedPrefix/')
              ? _forward(request, forwarder)
              : _redirect(request, to: redirectTarget),
        ),
      );
    });

    tearDown(() async {
      await redirector.close(force: true);
      forwarder.close(force: true);
    });

    String redirectorUrl() => 'http://$localStackHost:${redirector.port}';

    test('within the origin keeps the trace headers and the token', () async {
      redirectTarget = '${redirectorUrl()}$_movedPrefix';
      final supabase = _createClient(
        redirectorUrl(),
        key: localStackAnonKey,
        accessToken: () async => localStackServiceRoleKey,
      );
      addTearDown(supabase.dispose);

      final headers = await _requestHeaders(supabase);
      final claims =
          await supabase.rpc('request_claims') as Map<String, dynamic>;

      expect(headers['traceparent'], _traceparent);
      expect(headers['tracestate'], _tracestate);
      expect(headers['baggage'], _baggage);
      expect(headers['authorization'], 'Bearer $localStackServiceRoleKey');
      expect(claims['role'], 'service_role');
    });

    test('to another origin is not followed', () async {
      final otherOrigin = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      addTearDown(() => otherOrigin.close(force: true));
      final reachedOtherOrigin = <Uri>[];
      otherOrigin.listen((request) {
        reachedOtherOrigin.add(request.uri);
        unawaited(request.response.close());
      });
      redirectTarget = 'http://$localStackHost:${otherOrigin.port}';
      final supabase = _createClient(redirectorUrl());
      addTearDown(supabase.dispose);

      await expectLater(
        _requestHeaders(supabase),
        throwsA(
          isA<PostgrestApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            HttpStatus.temporaryRedirect,
          ),
        ),
      );
      expect(reachedOtherOrigin, isEmpty);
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

/// Sends [request] on to the local stack without the [_movedPrefix] and
/// answers it with the response of the stack.
Future<void> _forward(HttpRequest request, HttpClient forwarder) async {
  final path = request.uri.toString().substring(_movedPrefix.length);
  final upstream = await forwarder.openUrl(
    request.method,
    Uri.parse('$localStackUrl$path'),
  );
  request.headers.forEach((name, values) {
    if (name != HttpHeaders.hostHeader) {
      for (final value in values) {
        upstream.headers.add(name, value);
      }
    }
  });
  await upstream.addStream(request);
  final response = await upstream.close();
  request.response.statusCode = response.statusCode;
  response.headers.forEach((name, values) {
    if (name != HttpHeaders.transferEncodingHeader) {
      for (final value in values) {
        request.response.headers.add(name, value);
      }
    }
  });
  await request.response.addStream(response);
  await request.response.close();
}
