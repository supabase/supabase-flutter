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
  /// The global providers are looked up on the first request, so the
  /// interceptor can be created before the OpenTelemetry SDK is
  /// initialized.
  SupabaseOpenTelemetry({
    APITracerProvider? tracerProvider,
    APIMeterProvider? meterProvider,
  }) : _tracerProvider = tracerProvider,
       _meterProvider = meterProvider;

  final APITracerProvider? _tracerProvider;
  final APIMeterProvider? _meterProvider;

  late final APITracer _tracer = (_tracerProvider ?? OTelAPI.tracerProvider())
      .getTracer(_instrumentationName, version: version);

  late final APIHistogram<double> _duration =
      (_meterProvider ?? OTelAPI.meterProvider())
          .getMeter(name: _instrumentationName, version: version)
          .createHistogram<double>(
            name: 'http.client.request.duration',
            unit: 's',
            description: 'Duration of HTTP client requests.',
            advisory: const InstrumentAdvisory(
              explicitBucketBoundaries: _durationBuckets,
            ),
          );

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
      if (url.hasPort) 'server.port': url.port,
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
    final headers = <String, String>{};
    OTelAPI.textMapPropagator.inject(
      Context.current.withSpan(span),
      headers,
      _MapSetter(headers),
    );

    final stopwatch = Stopwatch()..start();
    int? statusCode;
    String? errorType;
    try {
      statusCode = await send(headers: headers);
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
  Future<PostgrestTableResult> execute(PostgrestTableRequest request) {
    final previous = request.options.attemptObserver;
    return _inner.execute(
      request.copyWith(
        options: request.options.copyWith(
          attemptObserver: (attempt, send) => _telemetry._record(
            request,
            attempt,
            previous == null ? send : _through(previous, attempt, send),
          ),
        ),
      ),
    );
  }

  /// Sends [attempt] through [previous], the observer an executor further
  /// out set, so that it observes the attempt as well.
  static PostgrestAttemptSend _through(
    PostgrestAttemptObserver previous,
    PostgrestAttempt attempt,
    PostgrestAttemptSend send,
  ) => ({headers = const {}}) async {
    final outer = headers;
    int? statusCode;
    await previous(
      attempt,
      ({headers = const {}}) async =>
          statusCode = await send(headers: {...headers, ...outer}),
    );
    return statusCode ??
        (throw StateError('The attempt observer did not send the attempt'));
  };
}

final class _MapSetter implements TextMapSetter<String> {
  const _MapSetter(this._carrier);

  final Map<String, String> _carrier;

  @override
  void set(String key, String value) => _carrier[key] = value;
}
