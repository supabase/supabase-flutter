import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart' show JsonFields;

/// A PostgreSQL column type, as sent in the `type` field of a column
/// description.
enum PostgresType {
  /// Legacy `abstime` (absolute time).
  abstime,

  bool,

  date,

  /// `daterange`, a range of dates.
  daterange,

  /// `real`, a 4-byte floating point number.
  float4,

  /// `double precision`, an 8-byte floating point number.
  float8,

  /// `smallint`, a 2-byte integer.
  int2,

  /// `integer`, a 4-byte integer.
  int4,

  /// `int4range`, a range of 4-byte integers.
  int4range,

  /// `bigint`, an 8-byte integer.
  int8,

  /// `int8range`, a range of 8-byte integers.
  int8range,

  json,

  jsonb,

  money,

  /// `numeric`/`decimal`.
  numeric,

  /// `oid`, an object identifier.
  oid,

  /// Legacy `reltime` (relative time).
  reltime,

  /// `time`, a time of day without a time zone.
  time,

  text,

  /// `timestamp`, without a time zone.
  timestamp,

  /// `timestamptz`, with a time zone.
  timestamptz,

  /// `timetz`, a time of day with a time zone.
  timetz,

  /// `tsrange`, a range of timestamps.
  tsrange,

  /// `tstzrange`, a range of timestamps with a time zone.
  tstzrange,
}

/// A PostgreSQL column description, as sent in the `columns` field of a
/// postgres changes payload.
class PostgresColumn {
  const PostgresColumn(
    this.name,
    this.type, {
    this.flags = const [],
    this.typeModifier,
  });

  /// the column name. eg: "user_id"
  final String name;

  /// the column type. eg: "uuid"
  final String type;

  /// any special flags for the column. eg: ["key"]
  final List<String>? flags;

  /// the type modifier. eg: 4294967295
  final int? typeModifier;
}

/// Returns [record] as the server sent it, except that the values of
/// `float4` and `float8` columns, and the elements of arrays of them, become
/// [double]s.
///
/// Postgres prints a whole floating point number without a fraction, such as
/// `5`, which the JSON decoder turns into an [int].
@internal
Map<String, dynamic> convertChangeData(
  List<Map<String, dynamic>> columns,
  Map<String, dynamic> record,
) {
  final floatColumns = {
    for (final column in columns)
      if (_floatTypes.contains(column.field<String?>('type')))
        column.field<String?>('name'),
  };
  if (floatColumns.isEmpty) {
    return record;
  }
  return {
    for (final MapEntry(:key, :value) in record.entries)
      key: floatColumns.contains(key) ? toDouble(value) : value,
  };
}

const _floatTypes = {'float4', 'float8', '_float4', '_float8'};

/// Turns a number, or the string `NaN`, `Infinity` or `-Infinity` that
/// Postgres sends for those values, into a [double], recursing into lists.
/// Any other value is returned unchanged.
@internal
dynamic toDouble(dynamic value) => switch (value) {
  final num number => number.toDouble(),
  final String text => double.tryParse(text) ?? text,
  final List<dynamic> list => list.map(toDouble).toList(),
  _ => value,
};

@internal
Map<String, dynamic> getEnrichedPayload(Map<String, dynamic> payload) {
  final postgresChanges =
      payload.field<Map<String, dynamic>?>('data') ?? payload;
  final schema = postgresChanges['schema'];
  final table = postgresChanges['table'];
  final commitTimestamp = postgresChanges['commit_timestamp'];
  final type = postgresChanges['type'];
  final errors = postgresChanges['errors'];

  final enrichedPayload = {
    'schema': schema,
    'table': table,
    'commit_timestamp': commitTimestamp,
    'eventType': type,
    'new': {},
    'old': {},
    'errors': errors,
  };

  return {
    ...enrichedPayload,
    ...getPayloadRecords(postgresChanges),
  };
}

@internal
Map<String, Map<String, dynamic>> getPayloadRecords(
  Map<String, dynamic> payload,
) {
  final Map<String, Map<String, dynamic>> records = {
    'new': {},
    'old': {},
  };

  if (payload['type'] == 'INSERT' || payload['type'] == 'UPDATE') {
    records['new'] = convertChangeData(
      _columns(payload),
      payload.field<Map<String, dynamic>>('record'),
    );
  }

  if (payload['type'] == 'UPDATE' || payload['type'] == 'DELETE') {
    records['old'] = convertChangeData(
      _columns(payload),
      payload.field<Map<String, dynamic>>('old_record'),
    );
  }

  return records;
}

List<Map<String, dynamic>> _columns(Map<String, dynamic> payload) =>
    payload.requiredListOf('columns');

/// Converts a WebSocket URL to an HTTP URL without its query and fragment.
@internal
String httpEndpointUrl(String socketUrl) {
  final uri = Uri.parse(socketUrl);
  final path = uri.path
      .replaceFirst(
        RegExp(
          r'(/socket/websocket|/socket|/websocket)/?$',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAll(RegExp(r'/+$'), '');
  return Uri(
    scheme: uri.scheme.replaceFirst(RegExp('^ws'), 'http'),
    userInfo: uri.userInfo,
    host: uri.hasAuthority ? uri.host : null,
    port: uri.hasPort ? uri.port : null,
    path: path,
  ).toString();
}
