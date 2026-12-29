import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:http/http.dart' show RequestAbortedException;
import 'package:supabase_common/supabase_common.dart';
import 'package:test/test.dart';

const _fast = SupabaseRetryOptions(
  initialDelay: Duration(milliseconds: 1),
  randomizationFactor: 0,
);

const _fiftyMilliseconds = Duration(milliseconds: 50);

void main() {
  group('retry', () {
    test('retries until success and counts attempts', () async {
      var attempts = 0;
      final result = await retry(
        () async {
          attempts++;
          if (attempts < 3) throw const FormatException('fail');
          return 'ok';
        },
        options: _fast,
        retryIf: (error) => error is FormatException,
      );
      expect(result, 'ok');
      expect(attempts, 3);
    });

    test('stops after count retries and rethrows', () async {
      var attempts = 0;
      await expectLater(
        retry(() async {
          attempts++;
          throw const FormatException('always');
        }, options: _fast.copyWith(count: 3)),
        throwsA(isA<FormatException>()),
      );
      expect(attempts, 4);
    });

    test('a count of zero sends the action exactly once', () async {
      var attempts = 0;
      await expectLater(
        retry(() async {
          attempts++;
          throw const FormatException('always');
        }, options: _fast.copyWith(count: 0)),
        throwsA(isA<FormatException>()),
      );
      expect(attempts, 1);
    });

    test('disabled options send the action exactly once', () async {
      var attempts = 0;
      await expectLater(
        retry(() async {
          attempts++;
          throw const FormatException('always');
        }, options: _fast.copyWith(enabled: false)),
        throwsA(isA<FormatException>()),
      );
      expect(attempts, 1);
    });

    test('does not retry when retryIf returns false', () async {
      var attempts = 0;
      await expectLater(
        retry(
          () async {
            attempts++;
            throw const FormatException('nope');
          },
          options: _fast,
          retryIf: (error) => false,
        ),
        throwsA(isA<FormatException>()),
      );
      expect(attempts, 1);
    });

    test('invokes onRetry before each retry with the thrown error', () async {
      final seenErrors = <Object>[];
      var attempts = 0;
      final result = await retry(
        () async {
          attempts++;
          if (attempts < 3) throw FormatException('fail $attempts');
          return 'ok';
        },
        options: _fast,
        onRetry: seenErrors.add,
      );
      expect(result, 'ok');
      expect(seenErrors, hasLength(2));
      expect(seenErrors.every((error) => error is FormatException), isTrue);
    });

    test('never retries a RequestAbortedException', () async {
      var attempts = 0;
      await expectLater(
        retry(
          () async {
            attempts++;
            throw RequestAbortedException();
          },
          options: _fast,
          retryIf: (error) => true,
        ),
        throwsA(isA<RequestAbortedException>()),
      );
      expect(attempts, 1);
    });

    test('an abort during the delay before the next attempt ends the loop '
        'without making that attempt', () async {
      final abortSignal = Completer<void>();
      var attempts = 0;
      final result = retry(
        () async {
          attempts++;
          throw const FormatException('fail');
        },
        options: const SupabaseRetryOptions(initialDelay: Duration(hours: 1)),
        retryIf: (error) => error is FormatException,
        abortSignal: abortSignal.future,
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      abortSignal.complete();

      await expectLater(result, throwsA(isA<RequestAbortedException>()));
      expect(attempts, 1);
    });

    test('retries a result retryIfResult rejects', () async {
      var attempts = 0;
      final result = await retry(
        () => ++attempts,
        options: _fast,
        retryIfResult: (attempt) => attempt < 3,
      );
      expect(result, 3);
    });

    test('returns the rejected result once the retries run out', () async {
      var attempts = 0;
      final result = await retry(
        () => ++attempts,
        options: _fast.copyWith(count: 2),
        retryIfResult: (attempt) => true,
      );
      expect(result, 3);
    });

    test('passes the rejected result to retryAfter', () async {
      final outcomes = <Object>[];
      var attempts = 0;
      await retry(
        () => ++attempts,
        options: _fast,
        retryIfResult: (attempt) => attempt < 2,
        retryAfter: (outcome) {
          outcomes.add(outcome);
          return Duration.zero;
        },
      );
      expect(outcomes, [1]);
    });

    test('waits the delay retryAfter returns instead of the backoff', () async {
      var attempts = 0;
      final stopwatch = Stopwatch()..start();
      final result = await retry(
        () async {
          attempts++;
          if (attempts < 2) throw const FormatException('fail');
          return 'ok';
        },
        options: const SupabaseRetryOptions(initialDelay: Duration(hours: 1)),
        retryAfter: (error) => const Duration(milliseconds: 50),
      );
      stopwatch.stop();

      expect(result, 'ok');
      expect(stopwatch.elapsed, greaterThanOrEqualTo(_fiftyMilliseconds));
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));
    });

    test('falls back to the backoff when retryAfter returns null', () async {
      var attempts = 0;
      final stopwatch = Stopwatch()..start();
      await retry(
        () async {
          attempts++;
          if (attempts < 2) throw const FormatException('fail');
          return 'ok';
        },
        options: _fast.copyWith(initialDelay: _fiftyMilliseconds),
        retryAfter: (error) => null,
      );
      stopwatch.stop();

      expect(stopwatch.elapsed, greaterThanOrEqualTo(_fiftyMilliseconds));
    });

    test('waits a retryAfter delay equal to maxDelay', () {
      fakeAsync((async) {
        var attempts = 0;
        String? result;
        unawaited(
          retry(
            () async {
              attempts++;
              if (attempts < 2) throw const FormatException('fail');
              return 'ok';
            },
            options: _fast.copyWith(maxDelay: const Duration(seconds: 30)),
            retryAfter: (error) => const Duration(seconds: 30),
          ).then((value) => result = value),
        );

        async.elapse(const Duration(seconds: 29));
        expect(attempts, 1);
        async.elapse(const Duration(seconds: 1));
        expect(result, 'ok');
      });
    });

    test('rethrows an exception retryAfter asks to wait longer than maxDelay '
        'for', () async {
      final seenErrors = <Exception>[];
      var attempts = 0;
      await expectLater(
        retry(
          () async {
            attempts++;
            throw const FormatException('fail');
          },
          options: _fast.copyWith(maxDelay: const Duration(seconds: 30)),
          onRetry: seenErrors.add,
          retryAfter: (error) => const Duration(seconds: 120),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(attempts, 1);
      expect(seenErrors, isEmpty);
    });

    test('returns a result retryAfter asks to wait longer than maxDelay '
        'for', () async {
      var attempts = 0;
      final result = await retry(
        () => ++attempts,
        options: _fast.copyWith(maxDelay: const Duration(seconds: 30)),
        retryIfResult: (attempt) => true,
        retryAfter: (outcome) => const Duration(seconds: 120),
      );
      expect(result, 1);
    });

    test('the delays at maxDelay keep their jitter', () {
      fakeAsync((async) {
        final attemptTimes = <Duration>[];
        retry(
          () async {
            attemptTimes.add(async.elapsed);
            throw const FormatException('fail');
          },
          options: const SupabaseRetryOptions(
            count: 5,
            initialDelay: Duration(seconds: 30),
          ),
        ).ignore();
        async.elapse(const Duration(minutes: 5));

        final delays = [
          for (var i = 1; i < attemptTimes.length; i++)
            attemptTimes[i] - attemptTimes[i - 1],
        ];
        expect(delays, hasLength(5));
        expect(
          delays,
          everyElement(
            allOf(
              greaterThanOrEqualTo(const Duration(milliseconds: 22500)),
              lessThanOrEqualTo(const Duration(milliseconds: 37500)),
            ),
          ),
        );
        expect(delays.toSet().length, greaterThan(1));
      });
    });

    test('an abort during the delay cancels its timer', () {
      fakeAsync((async) {
        final abortSignal = Completer<void>();
        Object? error;
        unawaited(
          retry(
            () async => throw const FormatException('fail'),
            options: const SupabaseRetryOptions(
              initialDelay: Duration(hours: 1),
            ),
            abortSignal: abortSignal.future,
          ).then<void>((_) {}, onError: (Object e) => error = e),
        );
        async.flushMicrotasks();
        expect(async.pendingTimers, hasLength(1));

        abortSignal.complete();
        async.flushMicrotasks();

        expect(error, isA<RequestAbortedException>());
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('an abort signal that completes with an error ends the loop with a '
        'RequestAbortedException', () {
      fakeAsync((async) {
        final abortSignal = Completer<void>();
        Object? error;
        unawaited(
          retry(
            () async => throw const FormatException('fail'),
            options: const SupabaseRetryOptions(
              initialDelay: Duration(hours: 1),
            ),
            abortSignal: abortSignal.future,
          ).then<void>((_) {}, onError: (Object e) => error = e),
        );
        async.flushMicrotasks();

        abortSignal.completeError(
          StateError('signal failed'),
          StackTrace.current,
        );
        async.flushMicrotasks();

        expect(error, isA<RequestAbortedException>());
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('an abort during a retryAfter delay ends the loop', () async {
      final abortSignal = Completer<void>();
      var attempts = 0;
      final result = retry(
        () async {
          attempts++;
          throw const FormatException('fail');
        },
        options: const SupabaseRetryOptions(maxDelay: Duration(hours: 1)),
        retryAfter: (error) => const Duration(hours: 1),
        abortSignal: abortSignal.future,
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      abortSignal.complete();

      await expectLater(result, throwsA(isA<RequestAbortedException>()));
      expect(attempts, 1);
    });
  });

  group('runWithoutRetryDelays', () {
    test('retries at once instead of after the delay', () {
      fakeAsync((async) {
        var attempts = 0;
        String? result;
        unawaited(
          runWithoutRetryDelays(
            () => retry(
              () {
                attempts++;
                if (attempts < 3) throw const FormatException('fail');
                return 'ok';
              },
              options: const SupabaseRetryOptions(
                initialDelay: Duration(hours: 1),
              ),
              retryAfter: (_) => const Duration(seconds: 10),
            ),
          ).then((value) => result = value),
        );
        async.elapse(Duration.zero);
        expect(attempts, 3);
        expect(result, 'ok');
      });
    });

    test('keeps the number of retries', () async {
      var attempts = 0;
      await expectLater(
        runWithoutRetryDelays(
          () => retry<String>(() {
            attempts++;
            throw const FormatException('fail');
          }, options: const SupabaseRetryOptions(count: 2)),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(attempts, 3);
    });
  });

  group('parseRetryAfter', () {
    final now = DateTime.utc(2015, 10, 21, 7, 28);

    Duration? parse(Map<String, String> headers) =>
        withClock(Clock.fixed(now), () => parseRetryAfter(headers));

    test('reads a number of seconds', () {
      expect(
        parse({'retry-after': '3'}),
        const Duration(seconds: 3),
      );
    });

    test('matches the header name regardless of case', () {
      expect(
        parse({'Retry-After': ' 2 '}),
        const Duration(seconds: 2),
      );
    });

    test('reads an HTTP date in the future', () {
      expect(
        parse({
          'retry-after': 'Wed, 21 Oct 2015 07:28:10 GMT',
        }),
        const Duration(seconds: 10),
      );
    });

    test('ignores an HTTP date that is not in the future', () {
      expect(
        parse({
          'retry-after': 'Wed, 21 Oct 2015 07:27:00 GMT',
        }),
        isNull,
      );
      expect(
        parse({
          'retry-after': 'Wed, 21 Oct 2015 07:28:00 GMT',
        }),
        isNull,
      );
    });

    test('caps a number of seconds too large for a Duration', () {
      for (final value in ['2305843009213693952', '1' * 40]) {
        expect(
          parse({'retry-after': value}),
          greaterThan(const Duration(days: 365)),
          reason: value,
        );
      }
    });

    test('ignores a missing, zero, negative or unparseable value', () {
      expect(parse({}), isNull);
      expect(parse({'retry-after': '0'}), isNull);
      expect(parse({'retry-after': '-5'}), isNull);
      expect(parse({'retry-after': 'soon'}), isNull);
    });
  });

  group('SupabaseRetryOptions', () {
    test('the delay doubles for every retry and is capped at maxDelay', () {
      const options = SupabaseRetryOptions(
        initialDelay: Duration(milliseconds: 100),
        randomizationFactor: 0,
        maxDelay: Duration(seconds: 1),
      );

      expect(options.delay(0), const Duration(milliseconds: 100));
      expect(options.delay(1), const Duration(milliseconds: 200));
      expect(options.delay(2), const Duration(milliseconds: 400));
      expect(options.delay(10), const Duration(seconds: 1));
    });

    test('copyWith keeps the fields that are not overridden', () {
      const options = SupabaseRetryOptions(
        enabled: false,
        count: 7,
        initialDelay: Duration(milliseconds: 5),
        maxDelay: Duration(milliseconds: 50),
        randomizationFactor: 0.5,
      );

      final copy = options.copyWith(enabled: true);

      expect(copy.enabled, isTrue);
      expect(copy.count, 7);
      expect(copy.initialDelay, const Duration(milliseconds: 5));
      expect(copy.maxDelay, const Duration(milliseconds: 50));
      expect(copy.randomizationFactor, 0.5);
    });

    test('two options with the same fields are equal', () {
      expect(
        const SupabaseRetryOptions(count: 2),
        const SupabaseRetryOptions(count: 2),
      );
      expect(
        const SupabaseRetryOptions(count: 2).hashCode,
        const SupabaseRetryOptions(count: 2).hashCode,
      );
      expect(
        const SupabaseRetryOptions(count: 2),
        isNot(const SupabaseRetryOptions(count: 3)),
      );
    });

    test('a negative count is rejected', () {
      expect(
        () => SupabaseRetryOptions(count: -1),
        throwsA(isA<AssertionError>()),
      );
    });

    test('a randomization factor outside 0 to 1 is rejected', () {
      expect(
        () => SupabaseRetryOptions(randomizationFactor: 1.5),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('FullJitterRetryPolicy', () {
    const policy = FullJitterRetryPolicy(
      count: 3,
      initialDelay: Duration(seconds: 1),
      maxDelay: Duration(seconds: 30),
    );

    test('the longest delay doubles for every retry up to maxDelay', () {
      return runWithRetryJitter(1, () async {
        expect(policy.delay(0), const Duration(seconds: 1));
        expect(policy.delay(1), const Duration(seconds: 2));
        expect(policy.delay(2), const Duration(seconds: 4));
        expect(policy.delay(10), const Duration(seconds: 30));
      });
    });

    test('the delay is the jitter fraction of the longest delay', () async {
      await runWithRetryJitter(0.5, () async {
        expect(policy.delay(2), const Duration(seconds: 2));
      });
      await runWithRetryJitter(0, () async {
        expect(policy.delay(2), Duration.zero);
      });
    });

    test('a random delay lies between zero and the longest delay', () {
      for (var i = 0; i < 100; i++) {
        expect(
          policy.delay(1).inMicroseconds,
          inInclusiveRange(0, const Duration(seconds: 2).inMicroseconds),
        );
      }
    });

    test('retry waits the delay of the policy', () {
      fakeAsync((async) {
        var attempts = 0;
        unawaited(
          runWithRetryJitter(
            0.5,
            () => retry(() {
              attempts++;
              if (attempts == 1) throw const FormatException('fail');
              return 'ok';
            }, options: policy),
          ),
        );
        async.flushMicrotasks();
        expect(attempts, 1);
        async.elapse(const Duration(milliseconds: 499));
        expect(attempts, 1);
        async.elapse(const Duration(milliseconds: 1));
        expect(attempts, 2);
      });
    });
  });
}
