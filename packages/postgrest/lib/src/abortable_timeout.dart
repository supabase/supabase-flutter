import 'dart:async';

import 'package:meta/meta.dart';

/// Runs the request built by [run] and completes like [Future.timeout] with
/// [timeLimit] and [onTimeout], but also cancels the request when the time
/// limit passes.
///
/// [run] receives the abort signal to send the request with. That signal
/// completes when [abortSignal] does or when [timeLimit] passes, whichever is
/// first.
@internal
Future<T> abortableTimeout<T>(
  Duration timeLimit,
  FutureOr<T> Function()? onTimeout, {
  required Future<void>? abortSignal,
  required Future<T> Function(Future<void> abortSignal) run,
}) {
  final result = Completer<T>();
  final timedOut = Completer<void>();
  final timer = Timer(timeLimit, () {
    timedOut.complete();
    if (onTimeout == null) {
      result.completeError(
        TimeoutException('Future not completed', timeLimit),
        StackTrace.current,
      );
    } else {
      result.complete(Future.sync(onTimeout));
    }
  });
  final combinedSignal = abortSignal == null
      ? timedOut.future
      : Future.any([abortSignal, timedOut.future]);
  unawaited(
    run(combinedSignal).then(
      (value) {
        if (timer.isActive) {
          timer.cancel();
          result.complete(value);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (timer.isActive) {
          timer.cancel();
          result.completeError(error, stackTrace);
        }
      },
    ),
  );
  return result.future;
}
