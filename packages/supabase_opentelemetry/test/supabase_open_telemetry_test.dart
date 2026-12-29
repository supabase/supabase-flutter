// ignore_for_file: experimental_member_use

import 'package:dartastic_opentelemetry/dartastic_opentelemetry.dart';
import 'package:dartastic_opentelemetry/testing.dart';
import 'package:supabase/supabase.dart';
import 'package:supabase_opentelemetry/supabase_opentelemetry.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

extension type const Book(Map<String, dynamic> _json) implements Object {}

PostgrestTable<Book, Map<String, dynamic>, Map<String, dynamic>> _table(
  String name,
) => PostgrestTable(name, Book.new, primaryKey: const []);

const _title = PostgrestColumn<Book, String>('title');

/// Counts the attempts it sees and adds a header to each.
final class _CountingInterceptor extends SupabaseClientInterceptor {
  int attempts = 0;

  @override
  PostgrestTableExecutor wrapTableExecutor(PostgrestTableExecutor inner) =>
      _CountingExecutor(inner, this);
}

final class _CountingExecutor implements PostgrestTableExecutor {
  const _CountingExecutor(this.inner, this.interceptor);

  final PostgrestTableExecutor inner;
  final _CountingInterceptor interceptor;

  @override
  Future<PostgrestTableResult> execute(PostgrestTableRequest request) =>
      inner.execute(
        request.copyWith(
          options: request.options.copyWith(
            attemptObservers: [
              ...request.options.attemptObservers,
              (attempt, send) async {
                interceptor.attempts++;
                await send(headers: {'x-counted': 'yes'});
              },
            ],
          ),
        ),
      );
}

void main() {
  late TestHarness harness;
  late MockSupabaseHttpClient httpClient;
  late SupabaseClient supabase;

  setUpAll(() async {
    harness = await maybeInitializeOtelForTest();
  });

  setUp(() {
    harness.clear();
    httpClient = MockSupabaseHttpClient()..stub(const <Object?>[]);
    supabase = testSupabaseClient(
      httpClient: httpClient,
      interceptors: [SupabaseOpenTelemetry()],
    );
    addTearDown(supabase.dispose);
  });

  Span onlySpan() => harness.spans.spans.single;

  test('records a select as a client span', () async {
    await supabase.table(_table('books')).select().where(_title.eq('secret'));

    final span = onlySpan();
    final attributes = span.attributes;
    expect(span.name, 'GET /rest/v1/books');
    expect(span.kind, SpanKind.client);
    expect(span.status, SpanStatusCode.Unset);
    expect(attributes.getString('http.request.method'), 'GET');
    expect(attributes.getString('server.address'), 'localhost');
    expect(attributes.getInt('server.port'), 54321);
    expect(attributes.getString('url.template'), '/rest/v1/books');
    expect(
      attributes.getString('url.full'),
      'http://localhost:54321/rest/v1/books?select=%2A&title=REDACTED',
    );
    expect(attributes.getInt('http.response.status_code'), 200);
    expect(attributes.getString('supabase.postgrest.operation'), 'select');
    expect(attributes.getString('supabase.postgrest.table'), 'books');
    expect(attributes.getString('supabase.postgrest.function'), isNull);
    expect(attributes.getInt('http.request.resend_count'), isNull);
  });

  test('sends the trace context of the span with the request', () async {
    await supabase.table(_table('books')).select();

    final context = onlySpan().spanContext;
    expect(
      httpClient.requests.single.headers['traceparent'],
      '00-${context.traceId}-${context.spanId}-01',
    );
  });

  test('is a child of the active span', () async {
    final tracer = OTel.tracerProvider().getTracer('test');
    final parent = tracer.startSpan('parent');

    await tracer.withSpanAsync(
      parent,
      () => supabase.table(_table('books')).select(),
    );
    parent.end();

    final span = harness.spans.findSpanByName('GET /rest/v1/books')!;
    expect(span.parentSpanContext?.spanId, parent.spanContext.spanId);
    expect(span.spanContext.traceId, parent.spanContext.traceId);
  });

  test('names the function of a function call', () async {
    await supabase.rpc.value(
      'get_scores',
      arguments: {'player': 'alice'},
      fromJson: (json) => json,
      get: true,
    );

    final span = onlySpan();
    expect(span.name, 'GET /rest/v1/rpc/get_scores');
    expect(
      span.attributes.getString('url.full'),
      'http://localhost:54321/rest/v1/rpc/get_scores?player=REDACTED',
    );
    expect(span.attributes.getString('supabase.postgrest.operation'), 'rpc');
    expect(
      span.attributes.getString('supabase.postgrest.function'),
      'get_scores',
    );
    expect(span.attributes.getString('supabase.postgrest.table'), isNull);
  });

  test('records a count as a select', () async {
    httpClient.stub(
      null,
      method: HttpMethod.head,
      headers: {'content-range': '*/3'},
    );

    await supabase.table(_table('books')).count();

    final span = onlySpan();
    expect(span.name, 'HEAD /rest/v1/books');
    expect(span.attributes.getString('supabase.postgrest.operation'), 'select');
  });

  test('records the operation of a mutation', () async {
    httpClient.stub(null, method: HttpMethod.post, statusCode: 201);

    await supabase.table(_table('books')).insert({'title': 'a'});

    final span = onlySpan();
    expect(span.name, 'POST /rest/v1/books');
    expect(span.attributes.getString('supabase.postgrest.operation'), 'insert');
    expect(span.attributes.getInt('http.response.status_code'), 201);
  });

  test('marks a span with an error status code as failed', () async {
    httpClient.stub({'message': 'denied'}, statusCode: 403);

    await expectLater(
      () => supabase.table(_table('books')).select(),
      throwsA(isA<PostgrestException>()),
    );

    final span = onlySpan();
    expect(span.status, SpanStatusCode.Error);
    expect(span.attributes.getInt('http.response.status_code'), 403);
    expect(span.attributes.getString('error.type'), '403');
  });

  test('marks a span whose request failed as failed', () async {
    httpClient.stubError(Exception('offline'));

    await expectLater(
      () => supabase.table(_table('books')).select(),
      throwsA(isA<PostgrestTransportException>()),
    );

    final span = onlySpan();
    expect(span.status, SpanStatusCode.Error);
    expect(span.attributes.getString('error.type'), 'transport');
    expect(span.attributes.getInt('http.response.status_code'), isNull);
  });

  test('records the request duration without the URL', () async {
    await supabase.table(_table('durations')).select();
    await harness.collectMetrics();

    final metric = harness.metrics.findMetricByName(
      'http.client.request.duration',
    )!;
    expect(metric.unit, 's');
    final point = metric.points.singleWhere(
      (candidate) =>
          candidate.attributes.getString('supabase.postgrest.table') ==
          'durations',
    );
    final attributes = point.attributes;
    expect(attributes.getString('http.request.method'), 'GET');
    expect(attributes.getString('server.address'), 'localhost');
    expect(attributes.getInt('server.port'), 54321);
    expect(attributes.getString('url.template'), '/rest/v1/durations');
    expect(attributes.getInt('http.response.status_code'), 200);
    expect(attributes.getString('supabase.postgrest.operation'), 'select');
    expect(attributes.getString('url.full'), isNull);
  });

  test('keeps the attempt observer of another interceptor', () async {
    final counting = _CountingInterceptor();
    final client = testSupabaseClient(
      httpClient: httpClient,
      interceptors: [SupabaseOpenTelemetry(), counting],
    );
    addTearDown(client.dispose);

    await client.table(_table('books')).select();

    expect(counting.attempts, 1);
    expect(harness.spans.spans, hasLength(1));
    final headers = httpClient.requests.single.headers;
    expect(headers['x-counted'], 'yes');
    expect(headers['traceparent'], isNotNull);
  });

  test('keeps observing when another interceptor is inside it', () async {
    final counting = _CountingInterceptor();
    final client = testSupabaseClient(
      httpClient: httpClient,
      interceptors: [counting, SupabaseOpenTelemetry()],
    );
    addTearDown(client.dispose);

    await client.table(_table('books')).select();

    expect(counting.attempts, 1);
    expect(harness.spans.spans, hasLength(1));
    expect(httpClient.requests.single.headers['traceparent'], isNotNull);
  });

  test('records the default port of the scheme', () async {
    final client = testSupabaseClient(
      httpClient: httpClient,
      url: 'https://project.supabase.co',
      interceptors: [SupabaseOpenTelemetry()],
    );
    addTearDown(client.dispose);

    await client.table(_table('books')).select();

    expect(onlySpan().attributes.getInt('server.port'), 443);
  });

  test('sends no baggage or trace state on an unsampled trace', () async {
    final client = testSupabaseClient(
      httpClient: httpClient,
      interceptors: [
        SupabaseOpenTelemetry(
          tracerProvider: OTel.addTracerProvider(
            'unsampled',
            sampler: const AlwaysOffSampler(),
          ),
        ),
      ],
    );
    addTearDown(client.dispose);
    final parent = OTelAPI.nonRecordingSpan(
      OTelAPI.spanContext(
        traceFlags: TraceFlags.sampled,
        traceState: OTelAPI.traceState({'vendor': 'value'}),
        isRemote: true,
      ),
    );
    final context = Context.current
        .withSpan(parent)
        .withBaggage(OTelAPI.baggageForMap({'user': 'alice'}));

    await context.run(() async => client.table(_table('books')).select());

    final headers = httpClient.requests.single.headers;
    expect(headers['traceparent'], endsWith('-00'));
    expect(headers['tracestate'], isNull);
    expect(headers['baggage'], isNull);
  });

  test('sends baggage and trace state on a sampled trace', () async {
    final context = Context.current.withBaggage(
      OTelAPI.baggageForMap({'user': 'alice'}),
    );

    await context.run(() async => supabase.table(_table('books')).select());

    final headers = httpClient.requests.single.headers;
    expect(headers['traceparent'], endsWith('-01'));
    expect(headers['baggage'], 'user=alice');
  });

  test('sends the request when the propagator fails', () async {
    final propagator = OTelAPI.textMapPropagator;
    OTelAPI.textMapPropagator = const _FailingPropagator();
    addTearDown(() => OTelAPI.textMapPropagator = propagator);

    await supabase.table(_table('books')).select();

    expect(httpClient.requests, hasLength(1));
    expect(onlySpan().attributes.getInt('http.response.status_code'), 200);
  });
}

final class _FailingPropagator
    implements TextMapPropagator<Map<String, String>, String> {
  const _FailingPropagator();

  @override
  List<String> fields() => const [];

  @override
  void inject(
    Context context,
    Map<String, String> carrier,
    TextMapSetter<String> setter,
  ) => throw StateError('propagator bug');

  @override
  Context extract(
    Context context,
    Map<String, String> carrier,
    TextMapGetter<String> getter,
  ) => context;
}
