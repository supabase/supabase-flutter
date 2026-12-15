import 'package:supabase_common/supabase_common.dart';
import 'package:test/test.dart';

void main() {
  group('parseIso8601', () {
    test('parses a UTC timestamp', () {
      expect(
        parseIso8601({
          'created_at': '2023-04-01T09:38:59.784028Z',
        }, 'created_at'),
        DateTime.utc(2023, 4, 1, 9, 38, 59, 784, 28),
      );
    });

    test('normalizes a timestamp with an offset to UTC', () {
      final parsed = parseIso8601({
        'created_at': '2023-04-01T11:00:00+02:00',
      }, 'created_at');

      expect(parsed.isUtc, isTrue);
      expect(parsed, DateTime.utc(2023, 4, 1, 9));
    });

    test('normalizes a timestamp without a zone designator to UTC', () {
      final parsed = parseIso8601({
        'created_at': '2023-04-01T09:00:00',
      }, 'created_at');

      expect(parsed.isUtc, isTrue);
      expect(parsed, DateTime(2023, 4, 1, 9).toUtc());
    });

    test('throws when the value is missing', () {
      expect(
        () => parseIso8601({}, 'created_at'),
        throwsA(
          isA<FormatException>().having(
            (exception) => exception.message,
            'message',
            'Expected created_at to be a string, got Null',
          ),
        ),
      );
    });

    test('throws when the value is not a string', () {
      expect(
        () => parseIso8601({'created_at': 1735689600}, 'created_at'),
        throwsFormatException,
      );
    });

    test('throws when the value is not a valid timestamp', () {
      expect(
        () => parseIso8601({'created_at': 'yesterday'}, 'created_at'),
        throwsA(
          isA<FormatException>().having(
            (exception) => exception.message,
            'message',
            'Invalid date format for created_at: yesterday',
          ),
        ),
      );
    });

    test('does not carry the payload into the exception', () {
      // The payload can hold personal data, and these exceptions get logged.
      expect(
        () => parseIso8601({
          'email': 'jane.doe@example.com',
          'created_at': 'yesterday',
        }, 'created_at'),
        throwsA(
          isA<FormatException>()
              .having((exception) => exception.source, 'source', isNull)
              .having(
                (exception) => exception.toString(),
                'toString',
                isNot(contains('jane.doe@example.com')),
              ),
        ),
      );
    });

    test('throws instead of carrying an out-of-range day into a real one', () {
      // DateTime.parse would return 2020-02-11 for this.
      expect(
        () => parseIso8601({'created_at': '2020-01-42'}, 'created_at'),
        throwsFormatException,
      );
      expect(
        () =>
            parseIso8601({'created_at': '2025-02-30T10:00:00Z'}, 'created_at'),
        throwsFormatException,
      );
      expect(
        () =>
            parseIso8601({'created_at': '2019-02-29T10:00:00Z'}, 'created_at'),
        throwsFormatException,
      );
      expect(
        () => parseIso8601({'created_at': '2020-01-00'}, 'created_at'),
        throwsFormatException,
      );
    });

    test(
      'throws instead of carrying an out-of-range month into a real one',
      () {
        expect(
          () => parseIso8601({'created_at': '2023-13-01'}, 'created_at'),
          throwsFormatException,
        );
        expect(
          () => parseIso8601({'created_at': '2023-00-01'}, 'created_at'),
          throwsFormatException,
        );
      },
    );

    test('accepts a leap day in a leap year', () {
      expect(
        parseIso8601({'created_at': '2020-02-29T10:00:00Z'}, 'created_at'),
        DateTime.utc(2020, 2, 29, 10),
      );
    });

    test('accepts the basic format the ISO 8601 parser allows', () {
      expect(
        parseIso8601({'created_at': '20230401T090000Z'}, 'created_at'),
        DateTime.utc(2023, 4, 1, 9),
      );
    });

    test('rejects an out-of-range day in the basic format', () {
      expect(
        () => parseIso8601({'created_at': '20230442T090000Z'}, 'created_at'),
        throwsFormatException,
      );
    });
  });

  group('tryParseIso8601', () {
    test('returns null when the value is null', () {
      expect(tryParseIso8601({'created_at': null}, 'created_at'), isNull);
    });

    test('returns null when the value is absent', () {
      expect(tryParseIso8601({}, 'created_at'), isNull);
    });

    test('parses a present value', () {
      expect(
        tryParseIso8601({'created_at': '2023-04-01T09:00:00Z'}, 'created_at'),
        DateTime.utc(2023, 4, 1, 9),
      );
    });

    test('throws when a present value is not a valid timestamp', () {
      expect(
        () => tryParseIso8601({'created_at': 'yesterday'}, 'created_at'),
        throwsFormatException,
      );
    });
  });

  group('parseUnixSeconds', () {
    test('parses whole seconds as UTC', () {
      final parsed = parseUnixSeconds({'expires_at': 1735689600}, 'expires_at');

      expect(parsed.isUtc, isTrue);
      expect(parsed, DateTime.utc(2025, 1, 1));
    });

    test('rounds fractional seconds to the nearest millisecond', () {
      expect(
        parseUnixSeconds({'expires_at': 1735689600.4567}, 'expires_at'),
        DateTime.utc(2025, 1, 1, 0, 0, 0, 457),
      );
    });

    test('throws when the value is not a number', () {
      expect(
        () => parseUnixSeconds({'expires_at': '1735689600'}, 'expires_at'),
        throwsA(
          isA<FormatException>().having(
            (exception) => exception.message,
            'message',
            'Expected expires_at to be a number, got String',
          ),
        ),
      );
    });
  });

  group('tryParseUnixSeconds', () {
    test('returns null when the value is null', () {
      expect(tryParseUnixSeconds({'expires_at': null}, 'expires_at'), isNull);
    });

    test('parses a present value', () {
      expect(
        tryParseUnixSeconds({'expires_at': 1735689600}, 'expires_at'),
        DateTime.utc(2025, 1, 1),
      );
    });
  });

  group('parseUnixMilliseconds', () {
    test('parses whole milliseconds as UTC', () {
      final parsed = parseUnixMilliseconds(
        {'timestamp-ms': 1700000000000},
        'timestamp-ms',
      );

      expect(parsed.isUtc, isTrue);
      expect(
        parsed,
        DateTime.fromMillisecondsSinceEpoch(1700000000000, isUtc: true),
      );
    });

    test('throws when the value is not a number', () {
      expect(
        () => parseUnixMilliseconds({'timestamp-ms': 'nope'}, 'timestamp-ms'),
        throwsA(
          isA<FormatException>().having(
            (exception) => exception.message,
            'message',
            'Expected timestamp-ms to be a number, got String',
          ),
        ),
      );
    });

    test('throws when the value is absent', () {
      expect(
        () => parseUnixMilliseconds({}, 'timestamp-ms'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('tryParseUnixMilliseconds', () {
    test('returns null when the value is null or absent', () {
      expect(
        tryParseUnixMilliseconds({'last-updated-ms': null}, 'last-updated-ms'),
        isNull,
      );
      expect(tryParseUnixMilliseconds({}, 'last-updated-ms'), isNull);
    });

    test('parses a present value', () {
      expect(
        tryParseUnixMilliseconds(
          {'last-updated-ms': 1700000000000},
          'last-updated-ms',
        ),
        DateTime.fromMillisecondsSinceEpoch(1700000000000, isUtc: true),
      );
    });
  });

  group('parseMillisecondsDuration', () {
    test('parses milliseconds as a Duration', () {
      expect(
        parseMillisecondsDuration({
          'max-ref-age-ms': 86400000,
        }, 'max-ref-age-ms'),
        const Duration(days: 1),
      );
    });

    test('throws when the value is not a number', () {
      expect(
        () =>
            parseMillisecondsDuration({'max-ref-age-ms': []}, 'max-ref-age-ms'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('tryParseMillisecondsDuration', () {
    test('returns null when the value is null or absent', () {
      expect(
        tryParseMillisecondsDuration({
          'max-ref-age-ms': null,
        }, 'max-ref-age-ms'),
        isNull,
      );
      expect(tryParseMillisecondsDuration({}, 'max-ref-age-ms'), isNull);
    });

    test('parses a present value', () {
      expect(
        tryParseMillisecondsDuration({
          'max-ref-age-ms': 1500,
        }, 'max-ref-age-ms'),
        const Duration(milliseconds: 1500),
      );
    });
  });

  group('dateTimeFromUnixSeconds and unixSecondsFromDateTime', () {
    test('round trip whole seconds', () {
      expect(
        unixSecondsFromDateTime(dateTimeFromUnixSeconds(1735689600)),
        1735689600,
      );
    });

    test('unixSecondsFromDateTime floors sub-second precision', () {
      expect(
        unixSecondsFromDateTime(DateTime.utc(2025, 1, 1, 0, 0, 0, 999)),
        1735689600,
      );
    });

    test('unixSecondsFromDateTime floors before the epoch too', () {
      // Truncating towards zero would give 0 and -1 here, seconds that do not
      // contain these instants.
      expect(
        unixSecondsFromDateTime(DateTime.utc(1969, 12, 31, 23, 59, 59, 500)),
        -1,
      );
      expect(
        unixSecondsFromDateTime(DateTime.utc(1969, 12, 31, 23, 59, 58, 500)),
        -2,
      );
    });

    test('round trip an instant before the epoch', () {
      expect(unixSecondsFromDateTime(dateTimeFromUnixSeconds(-2)), -2);
    });
  });

  group('postgresTimestampLiteral', () {
    test('the extreme instants are written as infinity', () {
      expect(postgresTimestampLiteral(postgresTimestampInfinity), 'infinity');
      expect(
        postgresTimestampLiteral(postgresTimestampNegativeInfinity),
        '-infinity',
      );
    });

    test('a UTC value ends in Z', () {
      expect(
        postgresTimestampLiteral(DateTime.utc(2026, 1, 1, 12)),
        '2026-01-01T12:00:00.000Z',
      );
    });

    test('a local value keeps its wall clock time and adds its offset', () {
      String literal(Duration offset) =>
          postgresTimestampLiteral(_LocalDateTime(offset));

      expect(literal(Duration.zero), '2026-01-01T12:00:00.000+00:00');
      expect(
        literal(const Duration(hours: -5)),
        '2026-01-01T12:00:00.000-05:00',
      );
      expect(
        literal(const Duration(hours: 5, minutes: 30)),
        '2026-01-01T12:00:00.000+05:30',
      );
      expect(
        literal(const Duration(hours: -3, minutes: -30)),
        '2026-01-01T12:00:00.000-03:30',
      );
      expect(
        literal(const Duration(hours: -4, minutes: -56, seconds: -2)),
        '2026-01-01T12:00:00.000-04:56:02',
      );
    });

    test('a local value names the instant it was created for', () {
      final local = DateTime(2026, 1, 1, 12);
      final literal = postgresTimestampLiteral(local);

      expect(literal, startsWith('2026-01-01T12:00:00.000'));
      expect(DateTime.parse(literal).isAtSameMomentAs(local), isTrue);
    });

    test('a year past 9999 is written without a sign', () {
      expect(
        postgresTimestampLiteral(DateTime.utc(10000)),
        '10000-01-01T00:00:00.000Z',
      );
    });

    test('a year before 1 is written as its BC year, year 0 as 1 BC', () {
      expect(
        postgresTimestampLiteral(DateTime.utc(-43, 3, 15, 12)),
        '0044-03-15T12:00:00.000Z BC',
      );
      expect(
        postgresTimestampLiteral(DateTime.utc(0)),
        '0001-01-01T00:00:00.000Z BC',
      );
    });
  });
}

/// A local `DateTime` at 2026-01-01 12:00 in a time zone [timeZoneOffset]
/// from UTC, whatever the time zone of the test process.
class _LocalDateTime implements DateTime {
  const _LocalDateTime(this.timeZoneOffset);

  @override
  final Duration timeZoneOffset;

  @override
  bool get isUtc => false;

  @override
  int get year => 2026;

  @override
  String toIso8601String() => '2026-01-01T12:00:00.000';

  @override
  bool isAtSameMomentAs(DateTime other) => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
