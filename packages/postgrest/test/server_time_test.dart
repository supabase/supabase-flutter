// The Postgres value types under test are annotated @experimental.
// ignore_for_file: experimental_member_use

@Tags(['integration'])
library;

import 'package:postgrest/postgrest.dart';
import 'package:test/test.dart';

import 'test_utils.dart';

void main() {
  late PostgrestClient postgrest;

  setUp(() {
    postgrest = PostgrestClient(localStackRestUrl, headers: apiHeaders);
  });

  tearDown(() async {
    await postgrest.from('server_times').delete().neq('id', 0);
    await postgrest.dispose();
  });

  test(
    'serverTime sets every date and time column to the server time',
    () async {
      final row = {
        'instant': postgresTimestamp.encode(
          PostgresTimestamp.serverTime.toUtc(),
        ),
        'wall_clock': postgresTimestamp.encode(PostgresTimestamp.serverTime),
        'day': PostgresDate.serverTime.literal,
        'clock': PostgresTime.serverTime.literal,
        'zoned_clock': PostgresTime.serverTime.literal,
      };

      final before = DateTime.now();
      final inserted = await postgrest
          .from('server_times')
          .insert([row, row])
          .select('instant, wall_clock, day, clock, zoned_clock');

      final instant = DateTime.parse(inserted.first['instant'] as String);
      expect(
        instant.difference(before).abs(),
        lessThan(const Duration(minutes: 1)),
      );
      final utc = instant.toUtc();
      expect(
        DateTime.parse(
          '${inserted.first['wall_clock']}Z',
        ).isAtSameMomentAs(utc),
        isTrue,
      );
      expect(
        PostgresDate.parse(inserted.first['day'] as String),
        PostgresDate.fromDateTime(utc),
      );
      expect(
        PostgresTime.parse(inserted.first['clock'] as String),
        PostgresTime.fromDateTime(utc),
      );
      expect(
        PostgresTime.parse(inserted.first['zoned_clock'] as String).literal,
        '${PostgresTime.fromDateTime(utc).literal}+00',
      );
      expect(inserted.last, inserted.first);
    },
  );
}
