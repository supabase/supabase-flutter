import 'package:meta/meta.dart';
import 'package:supabase_realtime/supabase_realtime.dart';

final _defaultSchemas = Expando<String>('default schema');

/// The schema that typed Postgres changes on a [RealtimeChannel] listen in
/// when their table has no schema.
@internal
extension ChannelDefaultSchema on RealtimeChannel {
  /// The default schema of the client that created this channel, or
  /// `public` for a channel created on the realtime client directly.
  String get defaultSchema => _defaultSchemas[this] ?? 'public';

  set defaultSchema(String schema) => _defaultSchemas[this] = schema;
}
