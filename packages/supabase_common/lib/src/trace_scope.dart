import 'dart:async';

final _traceScopeKey = Object();

/// The trace id an SDK call originated, shared by every request the call
/// sends, so the attempts of a retried call land in one trace.
final class TraceScope {
  /// The originated trace id, `null` until the first request of the call
  /// originates one.
  String? traceId;

  /// The scope of the call [Zone.current] runs in, or `null` outside one.
  static TraceScope? get current => Zone.current[_traceScopeKey] as TraceScope?;

  /// Runs [body] in a new scope, or in the current one when [body] already
  /// runs inside a call.
  static R run<R>(R Function() body) => current == null
      ? runZoned(body, zoneValues: {_traceScopeKey: TraceScope()})
      : body();
}
