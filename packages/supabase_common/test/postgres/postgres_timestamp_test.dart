import 'package:supabase_common/supabase_common.dart';
import 'package:test/test.dart';

void main() {
  group('decode', () {
    test('reads infinity and -infinity as the extreme instants', () {
      expect(postgresTimestamp.decode('infinity'), postgresTimestamp.infinity);
      expect(
        postgresTimestamp.decode('-infinity'),
        postgresTimestamp.negativeInfinity,
      );
      expect(
        postgresTimestamp.infinity,
        DateTime.fromMillisecondsSinceEpoch(8640000000000000, isUtc: true),
      );
    });

    test('reads any other value with DateTime.parse', () {
      expect(
        postgresTimestamp.decode('2024-02-29T12:00:00+00:00'),
        DateTime.utc(2024, 2, 29, 12),
      );
      expect(() => postgresTimestamp.decode('tomorrow'), throwsFormatException);
    });

    test('reads a BC year, with year 0 as 1 BC', () {
      expect(
        postgresTimestamp.decode('0044-03-15T12:00:00+00:00 BC'),
        DateTime.utc(-43, 3, 15, 12),
      );
      expect(
        postgresTimestamp.decode('0001-01-01T00:00:00+05:30 BC'),
        DateTime.utc(-1, 12, 31, 18, 30),
      );
      expect(
        postgresTimestamp.decode('0044-03-15T12:00:00 BC'),
        DateTime(-43, 3, 15, 12),
      );
      expect(
        () => postgresTimestamp.decode('tomorrow BC'),
        throwsFormatException,
      );
    });

    test('reads an offset with seconds', () {
      expect(
        postgresTimestamp.decode('1800-01-01T07:03:58-04:56:02'),
        DateTime.utc(1800, 1, 1, 12),
      );
      expect(
        postgresTimestamp.decode('0044-03-15T07:03:58-04:56:02 BC'),
        DateTime.utc(-43, 3, 15, 12),
      );
      expect(
        postgresTimestamp.decode('1800-01-01T13:01:30+01:01:30'),
        DateTime.utc(1800, 1, 1, 12),
      );
    });
  });

  group('encode', () {
    test('writes the extreme instants as infinity and -infinity', () {
      final infinity = postgresTimestamp.decode('infinity');
      final negativeInfinity = postgresTimestamp.decode('-infinity');

      expect(postgresTimestamp.encode(infinity), 'infinity');
      expect(postgresTimestamp.encode(negativeInfinity), '-infinity');
    });

    test('writes the server time as now', () {
      expect(postgresTimestamp.encode(PostgresTimestamp.serverTime), 'now');
      expect(
        postgresTimestamp.encode(PostgresTimestamp.serverTime.toUtc()),
        'now',
      );
    });

    test('writes an epoch that is not the server time in ISO 8601', () {
      expect(
        postgresTimestamp.encode(DateTime.utc(1970)),
        '1970-01-01T00:00:00.000Z',
      );
      expect(
        postgresTimestamp.encode(DateTime.fromMicrosecondsSinceEpoch(0)),
        isNot('now'),
      );
      expect(postgresTimestamp.encode(DateTime.now()), isNot('now'));
    });

    test('writes any other value in ISO 8601', () {
      expect(
        postgresTimestamp.encode(DateTime.utc(2024, 2, 29, 12)),
        '2024-02-29T12:00:00.000Z',
      );
    });

    test('writes a year before 1 as its BC year and reads it back', () {
      final ides = DateTime.utc(-43, 3, 15, 12);

      expect(postgresTimestamp.encode(ides), '0044-03-15T12:00:00.000Z BC');
      expect(postgresTimestamp.decode(postgresTimestamp.encode(ides)), ides);
    });
  });
}
