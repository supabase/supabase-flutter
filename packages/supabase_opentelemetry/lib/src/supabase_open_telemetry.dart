// ignore_for_file: experimental_member_use

import 'dart:async';

import 'package:dartastic_opentelemetry_api/dartastic_opentelemetry_api.dart';
import 'package:supabase/supabase.dart';

import 'version.dart';

/// The name of the tracer and the meter the spans and the metric are
/// recorded with.
const _instrumentationName = 'supabase.postgrest';

/// The bucket boundaries, in seconds, the OpenTelemetry HTTP semantic
/// conventions advise for `http.client.request.duration`.
const _durationBuckets = [
  0.005,
  0.01,
  0.025,
  0.05,
  0.075,
  0.1,
  0.25,
  0.5,
  0.75,
  1.0,
  2.5,
  5.0,
  7.5,
  10.0,
];

/// Records the database requests of a [SupabaseClient] with OpenTelemetry.
///
/// Every HTTP attempt of a request made through [SupabaseClient.table] or
/// the typed function calls of [SupabaseClient.rpc] becomes a client span
/// named `{method} {path}`, `GET /rest/v1/books` for example, and one
/// `http.client.request.duration` measurement. Both follow the OpenTelemetry
/// semantic conventions for HTTP clients and carry the
/// `supabase.postgrest.operation` attribute, plus
/// `supabase.postgrest.table` or `supabase.postgrest.function`. The span
/// records the URL with the values of the filters redacted, and the metric
/// records no URL at all.
///
/// The spans are children of the span active when the request is made, and
/// the request carries the trace context of its span, written by the global
/// propagator, so the logs of the Supabase project link to it.
///
/// ```dart
/// final supabase = SupabaseClient(
///   'https://xyzcompany.supabase.co',
///   'publishable-key',
///   interceptors: [SupabaseOpenTelemetry()],
/// );
/// ```
///
/// Without an OpenTelemetry SDK, such as `package:dartastic_opentelemetry`,
/// nothing is recorded.
final class SupabaseOpenTelemetry extends SupabaseClientInterceptor {
  /// Records with [tracerProvider] and [meterProvider], or the global ones
  /// of the OpenTelemetry API when they are not given.
  ///
  /// The global providers are looked up on each request, so the
  /// interceptor records once the OpenTelemetry SDK is initialized, even
  /// when it was created or used before that.
  SupabaseOpenTelemetry({
    APITracerProvider? tracerProvider,
    APIMeterProvider? meterProvider,
  }) : _tracerProvider = tracerProvider,
       _meterProvider = meterProvider;

  final APITracerProvider? _tracerProvider;
  final APIMeterProvider? _meterProvider;

  APITracerProvider? _tracerSource;
  APITracer? _cachedTracer;
  APIMeterProvider? _meterSource;
  APIHistogram<double>? _cachedDuration;

  APITracer get _tracer {
    final provider = _tracerProvider ?? OTelAPI.tracerProvider();
    if (!identical(provider, _tracerSource)) {
      _tracerSource = provider;
      _cachedTracer = provider.getTracer(
        _instrumentationName,
        version: version,
      );
    }
    return _cachedTracer!;
  }

  APIHistogram<double> get _duration {
    final provider = _meterProvider ?? OTelAPI.meterProvider();
    if (!identical(provider, _meterSource)) {
      _meterSource = provider;
      _cachedDuration = provider
          .getMeter(name: _instrumentationName, version: version)
          .createHistogram<double>(
            name: 'http.client.request.duration',
            unit: 's',
            description: 'Duration of HTTP client requests.',
            advisory: const InstrumentAdvisory(
              explicitBucketBoundaries: _durationBuckets,
            ),
          );
    }
    return _cachedDuration!;
  }

  @override
  PostgrestTableExecutor wrapTableExecutor(PostgrestTableExecutor inner) =>
      _TracingExecutor(inner, this);

  Future<void> _record(
    PostgrestTableRequest request,
    PostgrestAttempt attempt,
    PostgrestAttemptSend send,
  ) async {
    final url = attempt.url;
    final common = <String, Object>{
      'http.request.method': attempt.method.value,
      'server.address': url.host,
      'server.port': url.port,
      'url.template': url.path,
      ..._supabaseAttributes(request),
    };
    final span = _tracer.startSpan(
      '${attempt.method.value} ${url.path}',
      kind: SpanKind.client,
      attributes: OTelAPI.attributesFromMap({
        ...common,
        'url.full': url.toString(),
        if (attempt.resendCount > 0)
          'http.request.resend_count': attempt.resendCount,
      }),
    );
    final stopwatch = Stopwatch()..start();
    int? statusCode;
    String? errorType;
    try {
      statusCode = await send(headers: _traceHeaders(span));
      if (statusCode >= 400) errorType = '$statusCode';
    } catch (error) {
      errorType = _errorType(error);
      rethrow;
    } finally {
      stopwatch.stop();
      if (statusCode != null) {
        span.setIntAttribute('http.response.status_code', statusCode);
      }
      if (errorType != null) {
        span
          ..setStringAttribute('error.type', errorType)
          ..setStatus(SpanStatusCode.Error);
      }
      span.end();
      _duration.recordWithMap(
        stopwatch.elapsedMicroseconds / Duration.microsecondsPerSecond,
        {
          ...common,
          'http.response.status_code': ?statusCode,
          'error.type': ?errorType,
        },
      );
    }
  }

  /// The trace context of [span] as the global propagator writes it, without
  /// `tracestate` and `baggage` when the span is not sampled, the same way
  /// the client withholds them by default.
  ///
  /// A propagator that fails leaves the attempt without trace headers rather
  /// than failing it.
  static Map<String, String> _traceHeaders(APISpan span) {
    final headers = <String, String>{};
    try {
      OTelAPI.textMapPropagator.inject(
        Context.current.withSpan(span),
        headers,
        _MapSetter(headers),
      );
    } on Object {
      return const {};
    }
    if (!span.spanContext.traceFlags.isSampled) {
      headers.removeWhere(
        (key, _) => const {'tracestate', 'baggage'}.contains(key.toLowerCase()),
      );
    }
    return headers;
  }

  static Map<String, Object> _supabaseAttributes(
    PostgrestTableRequest request,
  ) {
    final name = request.table.name;
    return switch (request.operation) {
      PostgrestTableOperation.rpc => {
        'supabase.postgrest.operation': 'rpc',
        'supabase.postgrest.function': name,
      },
      PostgrestTableOperation.count => {
        'supabase.postgrest.operation': 'select',
        'supabase.postgrest.table': name,
      },
      final operation => {
        'supabase.postgrest.operation': operation.name,
        'supabase.postgrest.table': name,
      },
    };
  }

  /// A low-cardinality `error.type` for an attempt that failed before a
  /// response arrived.
  static String _errorType(Object error) => switch (error) {
    RequestAbortedException() => 'aborted',
    PostgrestTransportException(cause: TimeoutException()) => 'timeout',
    PostgrestTransportException() => 'transport',
    _ => '_OTHER',
  };
}

final class _TracingExecutor implements PostgrestTableExecutor {
  const _TracingExecutor(this._inner, this._telemetry);

  final PostgrestTableExecutor _inner;
  final SupabaseOpenTelemetry _telemetry;

  @override
  Future<PostgrestTableResult> execute(PostgrestTableRequest request) =>
      _inner.execute(
        request.copyWith(
          options: request.options.copyWith(
            attemptObservers: [
              ...request.options.attemptObservers,
              (attempt, send) => _telemetry._record(request, attempt, send),
            ],
          ),
        ),
      );
}

final class _MapSetter implements TextMapSetter<String> {
  const _MapSetter(this._carrier);

  final Map<String, String> _carrier;

  @override
  void set(String key, String value) => _carrier[key] = value;
}
