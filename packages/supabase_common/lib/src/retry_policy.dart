import 'dart:async';
import 'dart:math';

import 'package:meta/meta.dart';
import 'package:supabase_common/src/backoff.dart';

/// How many times [retry] repeats a failed action and how long it waits in
/// between.
abstract interface class RetryPolicy {
  /// Whether failed actions are retried at all.
  bool get enabled;

  /// The number of retries made before giving up.
  int get count;

  /// The longest wait a `Retry-After` header may ask for before the outcome
  /// is returned instead of retried.
  Duration get maxDelay;

  /// The delay before the retry that follows the zero based [attempt].
  Duration delay(int attempt);
}

/// A fixed [RetryPolicy] that waits a uniformly random delay between zero
/// and `min(maxDelay, initialDelay * 2^attempt)` before every retry.
@immutable
class FullJitterRetryPolicy implements RetryPolicy {
  const FullJitterRetryPolicy({
    required this.count,
    required this.initialDelay,
    required this.maxDelay,
  });

  @override
  bool get enabled => true;

  @override
  final int count;

  /// The upper bound of the delay before the first retry, doubled for every
  /// retry after that until [maxDelay] is reached.
  final Duration initialDelay;

  @override
  final Duration maxDelay;

  @override
  Duration delay(int attempt) =>
      exponentialBackoff(
        attempt,
        initialDelay: initialDelay,
        maxDelay: maxDelay,
      ) *
      ((Zone.current[_jitterKey] as double?) ?? _random.nextDouble());
}

final _random = Random();
final _jitterKey = Object();

/// Awaits [body] with every [FullJitterRetryPolicy] waiting [jitter], a
/// fraction between 0 and 1, of its longest delay instead of a random one, so
/// a test can make the delays deterministic.
///
/// The future [body] returns is awaited in that zone too, so a lazy request
/// builder that only starts once it is awaited still uses [jitter].
@visibleForTesting
Future<R> runWithRetryJitter<R>(double jitter, Future<R> Function() body) {
  assert(jitter >= 0 && jitter <= 1, 'jitter must be between 0 and 1');
  return runZoned(() async {
    final result = await body();
    return result;
  }, zoneValues: {_jitterKey: jitter});
}
