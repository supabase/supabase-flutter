part of 'postgres_values.dart';

/// A time of day, the value of a Postgres `time` column, or with an [offset]
/// the value of a `timetz` column.
///
/// ```dart
/// PostgresTime(hour: 9, minute: 30).literal                  // 09:30:00
/// PostgresTime(hour: 9, offset: Duration(hours: 2)).literal  // 09:00:00+02
/// PostgresTime.parse('04:05:06.789').microsecond             // 789000
/// PostgresTime.serverTime.literal                            // now
/// ```
///
/// Postgres allows `24:00:00`, the end of the day, so [hour] goes up to 24
/// when every other component is zero.
///
/// Two times are equal when all their components are, including the
/// [offset]. [compareTo] orders them the way Postgres orders `timetz`
/// values: by the UTC instant of the day they name, and by [offset] when
/// those coincide, east of UTC first, so `09:00:00+01` sorts right before
/// `08:00:00+00` without being equal to it. A plain `time` sorts before a
/// `timetz` at the same instant.
///
/// [serverTime] stands for the current time of the database server. It is
/// only meaningful in a value sent to the server, and its components and
/// [compareTo] throw a [StateError].
@experimental
final class PostgresTime implements PostgresValue, Comparable<PostgresTime> {
  /// The time [hour]:[minute]:[second].[microsecond], at the UTC [offset]
  /// for a `timetz` value.
  ///
  /// Throws an [ArgumentError] when a component is out of range or [offset]
  /// is not a whole number of seconds within the 15:59:59 Postgres accepts.
  PostgresTime({
    required int hour,
    int minute = 0,
    int second = 0,
    int microsecond = 0,
    Duration? offset,
  }) : _hour = hour,
       _minute = minute,
       _second = second,
       _microsecond = microsecond,
       _offset = offset,
       _isServerTime = false {
    _checkRange(hour, 'hour', 0, 24);
    _checkRange(minute, 'minute', 0, 59);
    _checkRange(second, 'second', 0, 59);
    _checkRange(microsecond, 'microsecond', 0, 999999);
    if (hour == 24 && (minute != 0 || second != 0 || microsecond != 0)) {
      throw ArgumentError.value(hour, 'hour', '24:00:00 is the end of the day');
    }
    if (offset != null) {
      if (offset.inMicroseconds % Duration.microsecondsPerSecond != 0) {
        throw ArgumentError.value(
          offset,
          'offset',
          'Must be a whole number of seconds',
        );
      }
      if (offset.abs() > _maxOffset) {
        throw ArgumentError.value(
          offset,
          'offset',
          'Must be within 15:59:59 of UTC',
        );
      }
    }
  }

  /// The time of day of [dateTime] in the timezone it carries, without an
  /// [offset].
  PostgresTime.fromDateTime(DateTime dateTime)
    : this(
        hour: dateTime.hour,
        minute: dateTime.minute,
        second: dateTime.second,
        microsecond:
            dateTime.millisecond * Duration.microsecondsPerMillisecond +
            dateTime.microsecond,
      );

  /// Parses the literal Postgres emits for a `time` or `timetz` value:
  /// `HH:MM:SS`, with up to six fractional digits after the seconds and, for
  /// `timetz`, a UTC offset such as `+02`, `-08:30` or `+05:30:15`. The
  /// seconds may be left out on input.
  ///
  /// Throws a [FormatException] when [literal] is not a time.
  factory PostgresTime.parse(String literal) {
    final match = _timePattern.firstMatch(literal.trim());
    if (match == null) throw FormatException('Not a time literal', literal);
    final fraction = match[4];
    final microsecond = fraction == null
        ? 0
        : int.parse(fraction.padRight(6, '0'));
    final offsetText = match[5];
    Duration? offset;
    if (offsetText != null) {
      final sign = offsetText[0] == '-' ? -1 : 1;
      final parts = offsetText.substring(1).split(':');
      offset =
          Duration(
            hours: int.parse(parts[0]),
            minutes: parts.length > 1 ? int.parse(parts[1]) : 0,
            seconds: parts.length > 2 ? int.parse(parts[2]) : 0,
          ) *
          sign;
    }
    try {
      return PostgresTime(
        hour: int.parse(match[1]!),
        minute: int.parse(match[2]!),
        second: int.parse(match[3] ?? '0'),
        microsecond: microsecond,
        offset: offset,
      );
    } on ArgumentError {
      throw FormatException('Not a time literal', literal);
    }
  }

  const PostgresTime._serverTime()
    : _hour = 0,
      _minute = 0,
      _second = 0,
      _microsecond = 0,
      _offset = null,
      _isServerTime = true;

  /// The current time of the database server, written as `now`, so the
  /// server's clock sets the value instead of the client's.
  static const serverTime = PostgresTime._serverTime();

  static final _timePattern = RegExp(
    r'^(\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,6}))?)?'
    r'([+-]\d{2}(?::\d{2}(?::\d{2})?)?)?$',
  );

  static const _maxOffset = Duration(hours: 15, minutes: 59, seconds: 59);

  final int _hour;
  final int _minute;
  final int _second;
  final int _microsecond;
  final Duration? _offset;
  final bool _isServerTime;

  /// The hour, 0 to 24.
  int get hour => _known(_hour);

  /// The minute, 0 to 59.
  int get minute => _known(_minute);

  /// The second, 0 to 59.
  int get second => _known(_second);

  /// The microsecond within the second, 0 to 999999.
  int get microsecond => _known(_microsecond);

  /// The offset from UTC of a `timetz` value, `null` for a plain `time`.
  Duration? get offset => _known(_offset);

  /// The literal Postgres accepts and emits: `09:30:00`, `04:05:06.789` or
  /// `09:30:00+02`, and `now` for [serverTime], which Postgres only accepts.
  @override
  String get literal {
    if (_isServerTime) return 'now';
    final fraction = microsecond == 0
        ? ''
        : '.${_trimZeros(microsecond.toString().padLeft(6, '0'))}';
    return '${_twoDigits(hour)}:${_twoDigits(minute)}:${_twoDigits(second)}'
        '$fraction${_offsetText()}';
  }

  /// The offset the way Postgres prints it: `+02`, `+05:30` or `+05:30:15`,
  /// empty for a plain `time`.
  String _offsetText() {
    final offset = this.offset;
    if (offset == null) return '';
    final total = offset.inSeconds.abs();
    final hours = _twoDigits(total ~/ Duration.secondsPerHour);
    final minutes =
        total % Duration.secondsPerHour ~/ Duration.secondsPerMinute;
    final seconds = total % Duration.secondsPerMinute;
    final sign = offset.isNegative ? '-' : '+';
    if (seconds != 0) {
      return '$sign$hours:${_twoDigits(minutes)}:${_twoDigits(seconds)}';
    }
    if (minutes != 0) return '$sign$hours:${_twoDigits(minutes)}';
    return '$sign$hours';
  }

  /// The microseconds since midnight UTC of the day, which is how Postgres
  /// orders `timetz` values.
  int get _utcMicroseconds =>
      hour * Duration.microsecondsPerHour +
      minute * Duration.microsecondsPerMinute +
      second * Duration.microsecondsPerSecond +
      microsecond -
      (offset?.inMicroseconds ?? 0);

  @override
  int compareTo(PostgresTime other) {
    final byInstant = _utcMicroseconds.compareTo(other._utcMicroseconds);
    if (byInstant != 0) return byInstant;
    return switch ((offset, other.offset)) {
      (null, null) => 0,
      (null, _) => -1,
      (_, null) => 1,
      // Postgres stores the zone as seconds west of UTC and sorts it
      // ascending, so the larger east offset comes first.
      (final ownOffset?, final otherOffset?) => otherOffset.compareTo(
        ownOffset,
      ),
    };
  }

  @override
  String toString() => literal;

  @override
  bool operator ==(Object other) =>
      other is PostgresTime &&
      other._isServerTime == _isServerTime &&
      other._hour == _hour &&
      other._minute == _minute &&
      other._second == _second &&
      other._microsecond == _microsecond &&
      other._offset == _offset;

  @override
  int get hashCode => Object.hash(
    _isServerTime,
    _hour,
    _minute,
    _second,
    _microsecond,
    _offset,
  );

  T _known<T>(T component) {
    if (_isServerTime) {
      throw StateError('serverTime has no value on the client');
    }
    return component;
  }

  static void _checkRange(int value, String name, int min, int max) {
    if (value < min || value > max) {
      throw ArgumentError.value(value, name, 'Must be between $min and $max');
    }
  }
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Drops the trailing zeros of a fraction, so `789000` becomes `789`.
String _trimZeros(String fraction) => fraction.replaceFirst(RegExp(r'0+$'), '');
