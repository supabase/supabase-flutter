import 'package:http/http.dart';
import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';

import 'logger.dart';
import 'redirect_http_client.dart';
import 'trace_context_format.dart';
import 'trace_propagation.dart';

@internal
class TracePropagationClient extends BaseClient {
  TracePropagationClient(this._inner, this._options, String supabaseUrl)
    : _exactHosts = _defaultExactHosts(supabaseUrl),
      _functionsUrl = Uri.parse('$supabaseUrl/functions/v1');
  final Client _inner;
  final TracePropagationOptions _options;
  final Set<String> _exactHosts;
  final Uri _functionsUrl;
  bool _warnedOnMalformedTraceparent = false;

  static const _wildcardDomains = ['supabase.co', 'supabase.in'];

  static Set<String> _defaultExactHosts(String supabaseUrl) {
    final hosts = {'localhost', '127.0.0.1', '::1'};
    final host = Uri.tryParse(supabaseUrl)?.host;
    if (host != null && host.isNotEmpty) {
      hosts.add(host);
    }
    return hosts;
  }

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    if (!_shouldPropagateTo(request.url) ||
        request.headers.containsKey('traceparent')) {
      return _inner.send(request);
    }
    var context = await _options.traceContextProvider?.call();
    if (context?.traceparent?.isEmpty ?? true) {
      context = _shouldOriginateFor(request.url)
          ? _originateTraceContext()
          : null;
    }
    final traceparent = context?.traceparent;
    if (context == null || traceparent == null) {
      return _inner.send(request);
    }
    final addedHeaders = _applyHeaders(request.headers, context, traceparent);
    if (addedHeaders.isEmpty) {
      return _inner.send(request);
    }
    return sendFollowingRedirects(
      _inner,
      request,
      dropOnRedirectTo: (name, next) =>
          addedHeaders.contains(name) && !_shouldPropagateTo(next),
    );
  }

  bool _shouldPropagateTo(Uri url) {
    final host = url.host;
    if (_exactHosts.contains(host)) {
      return true;
    }
    for (final domain in _wildcardDomains) {
      if (host == domain || host.endsWith('.$domain')) {
        return true;
      }
    }
    return false;
  }

  bool _shouldOriginateFor(Uri url) {
    if (!_options.originateTraces) {
      return false;
    }
    final isFunction =
        url.host == _functionsUrl.host &&
        url.port == _functionsUrl.port &&
        url.path.startsWith(_functionsUrl.path);
    return !isFunction || _options.originateFunctionTraces;
  }

  /// A new unsampled trace context for a request without an active trace.
  ///
  /// The requests of one SDK call share the trace id of its [TraceScope],
  /// each with a parent id of its own.
  static TraceContext _originateTraceContext() {
    final scope = TraceScope.current;
    final traceId = scope == null
        ? generateTraceId()
        : scope.traceId ??= generateTraceId();
    return TraceContext(
      traceparent: formatTraceparent(
        traceId: traceId,
        spanId: generateParentId(),
        sampled: false,
      ),
    );
  }

  /// Writes the headers of [context] onto [headers] and returns the names of
  /// the ones it added.
  ///
  /// A `traceparent` that is not well-formed is dropped rather than sent, as
  /// it correlates with nothing on the server. An unsampled trace keeps its
  /// `traceparent`, so the Supabase logs still get a trace id to correlate
  /// on, and, when [TracePropagationOptions.respectSamplingDecision] is set,
  /// withholds `tracestate` and `baggage`, the vendor and application data
  /// channels.
  Set<String> _applyHeaders(
    Map<String, String> headers,
    TraceContext context,
    String traceparent,
  ) {
    final added = <String>{};
    void add(String name, String value) {
      if (!headers.containsKey(name)) {
        headers[name] = value;
        added.add(name);
      }
    }

    if (!isValidTraceparent(traceparent)) {
      _warnOnMalformedTraceparent(traceparent);
      return added;
    }
    add('traceparent', traceparent);
    if (_options.respectSamplingDecision &&
        !isSampledTraceparent(traceparent)) {
      return added;
    }
    final tracestate = context.tracestate;
    if (tracestate != null) {
      add('tracestate', tracestate);
    }
    final baggage = context.baggage;
    if (baggage != null) {
      add('baggage', baggage);
    }
    return added;
  }

  void _warnOnMalformedTraceparent(String traceparent) {
    if (_warnedOnMalformedTraceparent) {
      return;
    }
    _warnedOnMalformedTraceparent = true;
    final hint = _looksLikeSentryTrace(traceparent)
        ? 'It looks like a sentry-trace header, which formatAsW3CHeader from '
              'package:sentry converts.'
        : 'Build it with TraceContext.w3c or TraceContext.fromCarrier.';
    clientLogger.warning(
      'The traceContextProvider returned a traceparent that is not valid '
      'W3C trace context, so no trace headers are sent. $hint',
    );
  }

  /// Reports whether [traceparent] carries the shape of a `sentry-trace`
  /// header, `<trace id>-<span id>` with an optional sampled digit.
  ///
  /// A W3C header missing its flags field also has three segments, so the
  /// field lengths, not the segment count, tell the two apart.
  bool _looksLikeSentryTrace(String traceparent) {
    final parts = traceparent.split('-');
    return (parts.length == 2 || parts.length == 3) &&
        isValidTraceId(parts[0]) &&
        isValidParentId(parts[1]);
  }

  @override
  void close() => _inner.close();
}
