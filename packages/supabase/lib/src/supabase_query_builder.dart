import 'package:meta/meta.dart';
import 'package:supabase/src/counter.dart';
import 'package:supabase/supabase.dart';

/// A [PostgrestQueryBuilder] that can also stream a table's rows over
/// Realtime with [stream].
class SupabaseQueryBuilder extends PostgrestQueryBuilder {
  /// Use [SupabaseClient.from] to create one.
  @internal
  SupabaseQueryBuilder(
    String url,
    RealtimeClient realtime, {
    super.headers = const {},
    required String super.schema,
    required String table,
    super.httpClient,
    required Counter counter,
    required super.jsonCodec,
    super.autoRetry,
    super.requestTimeout,
  }) : _realtime = realtime,
       _schema = schema,
       _table = table,
       _counter = counter,
       super(
         url: Uri.parse(url),
       );
  final RealtimeClient _realtime;
  final String _schema;
  final String _table;
  final Counter _counter;

  /// Combines the current state of your table from PostgREST with changes from
  /// the realtime server to return real-time data from your table as a
  /// [Stream].
  ///
  /// Realtime is disabled by default for new tables. You can turn it on by
  /// [managing replication](https://supabase.com/docs/guides/realtime/subscribing-to-database-changes#enable-postgres-changes).
  ///
  /// Pass the list of primary key column names to [primaryKey], which will be
  /// used to update and delete the proper records internally as the stream
  /// receives realtime updates. Throws an [ArgumentError] when [primaryKey]
  /// is empty, or when [select] is given but empty.
  ///
  /// The underlying [RealtimeChannel] is public by default. Set [private] to
  /// `true` to make it private, which requires additional RLS policies to be
  /// set up. See https://supabase.com/docs/guides/realtime/authorization for
  /// more details.
  ///
  /// [select] restricts the rows to a subset of columns, in the initial
  /// snapshot and in every change payload, instead of the full row. The
  /// [primaryKey] columns are always included, since they identify the rows,
  /// and so is the column passed to `order`, which the rows are sorted by.
  ///
  /// The rows are fetched from PostgREST once the realtime server streams the
  /// changes, and again after every rejoin, so changes missed while the
  /// connection was down are picked up. Changes that arrive during a fetch are
  /// applied on top of its result, and a change the server could not send in
  /// full triggers a fetch instead.
  ///
  /// Connection drops are not reported, since the channel rejoins by itself.
  /// A failed fetch is reported as an error, once until a fetch succeeds
  /// again, and retried with the backoff of the realtime client. A client
  /// error that a retry cannot fix, such as a missing table, is reported and
  /// closes the stream. A join the server declines is reported as a
  /// [RealtimeSubscribeException]. Otherwise the stream stays open until it
  /// is cancelled or its channel is removed. Provide `onError` to
  /// [Stream.listen] to handle the errors, since an `await for` loop ends at
  /// the first one.
  ///
  /// Be aware of the following limitations when using streams:
  /// - When using filters like `eq` only realtime updates matching the filter
  ///   will be received. Therefore, an update that changes a record to no
  ///   longer match the filter will not be received, and the record will remain
  ///   in the stream.
  /// - By default, the old record of a DELETE event only contains the primary
  ///   key columns, so a filter on any other column never matches and the
  ///   deleted record remains in the stream. Set the replica identity of the
  ///   table to `full` to filter deletions on other columns as well. Refer to
  ///   the documentation about [receiving old records](https://supabase.com/docs/guides/realtime/postgres-changes?queryGroups=language&language=dart#receiving-old-records).
  ///
  /// ```dart
  /// supabase
  ///     .from('chats')
  ///     .stream(primaryKey: ['id'])
  ///     .listen(_onChatsReceived);
  /// ```
  ///
  /// `eq`, `neq`, `lt`, `lte`, `gt`, `gte`, `inFilter`, `like`, `ilike`,
  /// `matchRegex`, `imatchRegex`, `isFilter` and `isDistinct` are available to
  /// limit the data being queried, and `not` negates any of them. Multiple
  /// filters are combined with an `AND`. `order` and `limit` are available to
  /// sort and cap the result.
  ///
  /// ```dart
  /// supabase
  ///     .from('chats')
  ///     .stream(primaryKey: ['id'])
  ///     .eq('room_id', '123')
  ///     .order('created_at')
  ///     .limit(20)
  ///     .listen(_onChatsReceived);
  /// ```
  ///
  /// ```dart
  /// supabase
  ///     .from('chats')
  ///     .stream(primaryKey: ['id'])
  ///     .eq('room_id', '123')
  ///     .like('message', '%supabase%')
  ///     .listen(_onChatsReceived);
  /// ```
  ///
  /// ```dart
  /// supabase
  ///     .from('chats')
  ///     .stream(primaryKey: ['id'], select: ['message', 'created_at'])
  ///     .not('status', PostgresChangeFilterType.inFilter, ['draft', 'spam'])
  ///     .listen(_onChatsReceived);
  /// ```
  SupabaseStreamFilterBuilder stream({
    required List<String> primaryKey,
    bool private = false,
    List<String>? select,
  }) {
    if (primaryKey.isEmpty) {
      throw ArgumentError.value(
        primaryKey,
        'primaryKey',
        'stream needs at least one primary key column',
      );
    }
    if (select != null && select.isEmpty) {
      throw ArgumentError.value(
        select,
        'select',
        'stream needs at least one column, or no select for every column',
      );
    }
    return SupabaseStreamFilterBuilder(
      queryBuilder: this,
      realtimeClient: _realtime,
      realtimeTopic: '$_schema:$_table:${_counter.increment()}',
      schema: _schema,
      table: _table,
      primaryKey: primaryKey,
      private: private,
      select: select,
    );
  }
}
