import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:http/http.dart' show RequestAbortedException;
import 'package:http_parser/http_parser.dart' show parseHttpDate;
import 'package:supabase_common/src/http_header.dart';
import 'package:supabase_common/src/retry_options.dart';
import 'package:supabase_common/src/retry_policy.dart';
import 'package:supabase_common/src/trace_scope.dart';

/// Calls [action], retrying it so long as [retryIf] returns `true` for the
/// thrown [Exception], up to [RetryPolicy.count] times.
///
/// A client that retries on what the server answered, a `503` for example,
/// passes [retryIfResult]. A result it returns `true` for is retried like a
/// thrown exception, and is returned as is once the retries run out. A result
/// that is retried is dropped without being read, so a streamed body has to be
/// consumed or cancelled before [retryIfResult] returns `true`.
///
/// [onRetry] is called with the error that caused the retry, before the delay
/// is waited.
///
/// The delay before the next attempt is the one [retryAfter] returns for the
/// outcome being retried, the thrown exception or the result, typically read
/// from a `Retry-After` header with [parseRetryAfter]. An outcome [retryAfter]
/// asks to wait longer than [RetryPolicy.maxDelay] for is not
/// retried, but rethrown or returned as is. When [retryAfter] is omitted or
/// returns `null`, [RetryPolicy.delay] of [options] is waited instead.
///
/// A [RequestAbortedException] is never retried. Completing [abortSignal],
/// with a value or an error, while the delay before the next attempt is
/// running ends the loop with a [RequestAbortedException] instead of making
/// that attempt.
///
/// Every attempt runs in one [TraceScope], so a trace the client originates
/// for the first attempt is shared by the ones that follow.
Future<T> retry<T extends Object>(
  FutureOr<T> Function() action, {
  RetryPolicy options = const SupabaseRetryOptions(),
  FutureOr<bool> Function(Exception)? retryIf,
  FutureOr<bool> Function(T)? retryIfResult,
  FutureOr<void> Function(Exception)? onRetry,
  Duration? Function(Object outcome)? retryAfter,
  Future<void>? abortSignal,
}) => TraceScope.run(
  () => _retry(
    action,
    options: options,
    retryIf: retryIf,
    retryIfResult: retryIfResult,
    onRetry: onRetry,
    retryAfter: retryAfter,
    abortSignal: abortSignal,
  ),
);

Future<T> _retry<T extends Object>(
  FutureOr<T> Function() action, {
  required RetryPolicy options,
  required FutureOr<bool> Function(Exception)? retryIf,
  required FutureOr<bool> Function(T)? retryIfResult,
  required FutureOr<void> Function(Exception)? onRetry,
  required Duration? Function(Object outcome)? retryAfter,
  required Future<void>? abortSignal,
}) async {
  var retries = 0;
  Duration? delayBefore(Object outcome) {
    final requestedDelay = retryAfter?.call(outcome);
    if (requestedDelay == null) {
      return options.delay(retries);
    }
    return requestedDelay <= options.maxDelay ? requestedDelay : null;
  }

  while (true) {
    final canRetry = options.enabled && retries < options.count;
    final T result;
    try {
      result = await action();
    } on RequestAbortedException {
      rethrow;
    } on Exception catch (error) {
      if (!canRetry || (retryIf != null && !(await retryIf(error)))) {
        rethrow;
      }
      final delay = delayBefore(error);
      if (delay == null) {
        rethrow;
      }
      if (onRetry != null) {
        await onRetry(error);
      }
      await _delayUnlessAborted(
        _skipDelay ? Duration.zero : delay,
        abortSignal,
      );
      retries++;
      continue;
    }
    if (!canRetry || retryIfResult == null || !(await retryIfResult(result))) {
      return result;
    }
    final delay = delayBefore(result);
    if (delay == null) {
      return result;
    }
    await _delayUnlessAborted(_skipDelay ? Duration.zero : delay, abortSignal);
    retries++;
  }
}

final _skipDelayKey = Object();

bool get _skipDelay => Zone.current[_skipDelayKey] == true;

/// Awaits [body] with every retry [retry] makes in it sent at once, instead
/// of after its backoff or `Retry-After` delay.
///
/// Which failures are retried and how often stays the same, so a test can
/// exercise retry handling without waiting for the real delays. The future
/// [body] returns is awaited in that zone too, so a lazy request builder that
/// only starts once it is awaited is covered as well.
Future<R> runWithoutRetryDelays<R>(Future<R> Function() body) =>
    runZoned(() async {
      final result = await body();
      return result;
    }, zoneValues: {_skipDelayKey: true});

final _digits = RegExp(r'^\d+$');

/// Far longer than any client waits, and small enough that a [Duration] of
/// it cannot overflow.
const _maxRetryAfterSeconds = 4294967296;

/// The wait a `Retry-After` header in [headers] asks for, or `null` when there
/// is none or it carries no usable timing.
///
/// The header holds either a number of seconds or an HTTP date. A value of
/// zero seconds or a date that is not after the current time is ignored,
/// since waiting zero would make every client that saw it repeat its request
/// at the same instant.
Duration? parseRetryAfter(Map<String, String> headers) {
  final name = HttpHeader.retryAfter.toLowerCase();
  final value = headers.entries
      .where((header) => header.key.toLowerCase() == name)
      .firstOrNull
      ?.value
      .trim();
  if (value == null || value.isEmpty) {
    return null;
  }
  if (_digits.hasMatch(value)) {
    final seconds = int.tryParse(value) ?? _maxRetryAfterSeconds;
    return seconds > 0
        ? Duration(seconds: min(seconds, _maxRetryAfterSeconds))
        : null;
  }
  final DateTime date;
  try {
    date = parseHttpDate(value);
  } on FormatException {
    return null;
  }
  final delay = date.difference(clock.now());
  return delay > Duration.zero ? delay : null;
}

Future<void> _delayUnlessAborted(
  Duration duration,
  Future<void>? abortSignal,
) {
  final stackTrace = StackTrace.current;
  final completer = Completer<void>();
  final timer = Timer(duration, completer.complete);
  void abort() {
    if (completer.isCompleted) {
      return;
    }
    timer.cancel();
    completer.completeError(RequestAbortedException(), stackTrace);
  }

  unawaited(
    abortSignal?.then<void>((_) => abort(), onError: (Object _) => abort()),
  );
  return completer.future;
}
