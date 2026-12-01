import 'dart:async';

final _traceScopeKey = Object();

/// The trace id an SDK call originated, shared by every request the call
/// sends, so the attempts of a retried call land in one trace.
final class TraceScope {
  TraceScope._();

  bool _isClosed = false;

  /// The originated trace id, `null` until the first request of the call
  /// originates one.
  String? traceId;

  /// The scope of the call that is running, or `null` outside one.
  ///
  /// Work a call starts and leaves running, such as a timer, still runs in
  /// its zone, but sees no scope once the call has completed.
  static TraceScope? get current {
    final scope = Zone.current[_traceScopeKey] as TraceScope?;
    return scope == null || scope._isClosed ? null : scope;
  }

  /// Runs [body] as one call in a scope of its own, which a call nested in
  /// it does not share.
  static Future<R> run<R>(Future<R> Function() body) async {
    final scope = TraceScope._();
    try {
      return await runZoned(body, zoneValues: {_traceScopeKey: scope});
    } finally {
      scope._isClosed = true;
    }
  }
}
