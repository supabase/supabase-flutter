part of 'postgrest_typed_builder.dart';

/// The database operation a [PostgrestTableRequest] performs.
@experimental
enum PostgrestTableOperation {
  /// Reads rows.
  select,

  /// Inserts the payload rows.
  insert,

  /// Inserts the payload rows, merging or skipping the ones that conflict.
  upsert,

  /// Updates the matching rows with the payload.
  update,

  /// Deletes the matching rows.
  delete,

  /// Counts the matching rows without reading them.
  count,

  /// Calls the Postgres function the request's table is named after, with
  /// the payload as its arguments.
  rpc;

  /// Whether the operation may write to the database. A function call
  /// counts as one, since nothing on the client tells whether it does.
  bool get isMutation => switch (this) {
    select || count => false,
    insert || upsert || update || delete || rpc => true,
  };
}

/// The form a [PostgrestTableRequest] asks its result back in.
@experimental
enum PostgrestResultShape {
  /// Every matching row.
  rows,

  /// Exactly one row; anything else is an error.
  single,

  /// At most one row, or nothing.
  maybeSingle,

  /// No rows; the request runs for its effect only.
  none,

  /// No rows and no body, a `HEAD` request.
  head,

  /// The rows rendered as csv text.
  csv,

  /// The rows as one GeoJSON object.
  geojson,

  /// The query plan instead of the rows.
  explain,

  /// The response body of a function call as decoded, whatever its shape.
  value,
}

/// The options of a [PostgrestResultShape.explain] request, see
/// [PostgrestTransformBuilder.explain].
@experimental
final class PostgrestExplainOptions {
  const PostgrestExplainOptions({
    this.analyze = false,
    this.verbose = false,
    this.settings = false,
    this.buffers = false,
    this.wal = false,
    this.format = ExplainFormat.text,
  });

  /// Runs the query and reports actual run times.
  final bool analyze;

  /// Includes additional plan detail.
  final bool verbose;

  /// Includes the configuration parameters that affect the plan.
  final bool settings;

  /// Includes buffer usage.
  final bool buffers;

  /// Includes write-ahead log usage.
  final bool wal;

  /// The output format of the plan.
  final ExplainFormat format;
}

/// How a [PostgrestTableRequest] is sent, as opposed to what it asks for.
///
/// [PostgrestHttpTableExecutor] applies every option. An executor that does
/// not send the request over HTTP, one answering from a local store for
/// example, may ignore them.
@experimental
final class PostgrestRequestOptions {
  PostgrestRequestOptions({
    Map<String, String> headers = const {},
    this.retryEnabled,
    this.requestTimeout,
    this.abortSignal,
    List<PostgrestAttemptObserver> attemptObservers = const [],
  }) : headers = Map.unmodifiable(headers),
       attemptObservers = List.unmodifiable(attemptObservers);

  /// The headers sent on top of the ones the request produces, see
  /// [PostgrestBuilder.setHeader]. A result shape such as `single()` or
  /// `csv()` replaces an `Accept` header set here.
  final Map<String, String> headers;

  /// Whether a failed attempt is retried, or `null` for the client's
  /// [PostgrestClient.autoRetry], see [PostgrestBuilder.retry].
  final bool? retryEnabled;

  /// How long a single attempt may go without progress, or `null` for the
  /// client's [PostgrestClient.requestTimeout], see
  /// [PostgrestBuilder.requestTimeout].
  final Duration? requestTimeout;

  /// Cancels the request when it completes, see [PostgrestBuilder.abortSignal].
  ///
  /// A signal is not part of what the request asks for, so a cache that keys
  /// on the request leaves it out of the key.
  final Future<void>? abortSignal;

  /// Observe each HTTP attempt [PostgrestHttpTableExecutor] sends for the
  /// request, for example to record it as a client span.
  ///
  /// The first observer sees the attempt first and the last one is closest
  /// to the wire. An executor adds its observer to the list rather than
  /// replacing it, so that every executor in the chain observes the attempt.
  final List<PostgrestAttemptObserver> attemptObservers;

  /// A copy with the given fields replaced.
  PostgrestRequestOptions copyWith({
    Map<String, String>? headers,
    bool? retryEnabled,
    Duration? requestTimeout,
    Future<void>? abortSignal,
    List<PostgrestAttemptObserver>? attemptObservers,
  }) => PostgrestRequestOptions(
    headers: headers ?? this.headers,
    retryEnabled: retryEnabled ?? this.retryEnabled,
    requestTimeout: requestTimeout ?? this.requestTimeout,
    abortSignal: abortSignal ?? this.abortSignal,
    attemptObservers: attemptObservers ?? this.attemptObservers,
  );
}

/// Everything a typed table builder has collected, ready to be run by a
/// [PostgrestTableExecutor].
///
/// The value is immutable: every builder method returns a copy through
/// [copyWith], and the constructor copies every collection it is given into
/// an unmodifiable list, so a list mutated afterwards does not change the
/// request.
/// [PostgrestHttpTableExecutor] renders it into the PostgREST request the
/// untyped builders would have sent; another executor can run it anywhere
/// else, against a local store for example, because the filters, orderings
/// and payload are still structured values rather than URL text.
@experimental
final class PostgrestTableRequest {
  PostgrestTableRequest({
    required this.table,
    required this.operation,
    this.schema,
    List<PostgrestSelectable<Object?>> columns = const [],
    this.filter,
    List<PostgrestOrdering<Object?>> orderings = const [],
    this.limit,
    this.offset,
    List<PostgrestEmbeddedScope<Object?>> embeddedScopes = const [],
    this.shape = PostgrestResultShape.rows,
    this.countOption,
    this.payload,
    this.readOnly = false,
    List<PostgrestStoredColumn<Object?, Object>>? onConflict,
    this.ignoreDuplicates = false,
    this.returning = false,
    this.maxAffected,
    this.stripNulls = false,
    this.dryRun = false,
    this.explainOptions,
    PostgrestRequestOptions? options,
  }) : options = options ?? PostgrestRequestOptions(),
       columns = List.unmodifiable(columns),
       orderings = List.unmodifiable(orderings),
       embeddedScopes = List.unmodifiable(embeddedScopes),
       onConflict = onConflict == null ? null : List.unmodifiable(onConflict);

  /// The table the request addresses.
  ///
  /// For [PostgrestTableOperation.rpc] it describes the function instead:
  /// its name, and the row type of the rows it returns.
  final PostgrestTable<Object?, Object?, Object?> table;

  /// What the request does to [table].
  final PostgrestTableOperation operation;

  /// The database schema of [table], or `null` for the client default.
  final String? schema;

  /// The `select` list entries to read back, column expressions and
  /// embeds; empty for every column.
  ///
  /// For a mutation these are the columns of the returned rows, and only
  /// apply when [returning] is set.
  final List<PostgrestSelectable<Object?>> columns;

  /// The rows to act on, or `null` for every row.
  final PostgrestFilter<Object?>? filter;

  /// The sort keys, first key first.
  final List<PostgrestOrdering<Object?>> orderings;

  /// The maximum number of rows to return.
  final int? limit;

  /// The number of rows to skip.
  final int? offset;

  /// The filters, sort keys and row windows applied inside embeds, and
  /// which embeds drop the parent rows without a match.
  final List<PostgrestEmbeddedScope<Object?>> embeddedScopes;

  /// The form the result is asked back in.
  final PostgrestResultShape shape;

  /// The count to compute next to the result, or `null` for none.
  ///
  /// For [PostgrestTableOperation.count] this is the count algorithm, and
  /// `null` means exact.
  final CountOption? countOption;

  /// The rows a mutation sends: one JSON object, or a list of them. For
  /// [PostgrestTableOperation.rpc] the arguments of the function call.
  ///
  /// A column left out of some rows of a list gets its database default, and
  /// a column set to `null` is written as `NULL`.
  ///
  /// Kept as the caller passed it, not copied: the builders never modify it
  /// and an executor must not either. An executor that stores a request for
  /// later, an outbox for example, serializes the payload when it takes it.
  final Object? payload;

  /// Whether a [PostgrestTableOperation.rpc] call only reads, so that it can
  /// run in a read-only transaction and be retried like a select.
  ///
  /// [PostgrestHttpTableExecutor] sends such a call as a `GET`, with
  /// [payload] as query parameters, unless one of them is `null`, a list or
  /// a map, or PostgREST would read it as an option of the request or as a
  /// filter.
  final bool readOnly;

  /// The columns of the unique constraint an upsert merges on, or `null` for
  /// the primary key.
  final List<PostgrestStoredColumn<Object?, Object>>? onConflict;

  /// Whether an upsert skips conflicting rows instead of merging them.
  final bool ignoreDuplicates;

  /// Whether a mutation returns the rows it affected, which a trailing
  /// `select` asks for. Without it the response body is empty whatever
  /// [shape] says.
  final bool returning;

  /// The maximum number of rows a mutation may affect.
  final int? maxAffected;

  /// Whether `null` values are omitted from the returned rows.
  final bool stripNulls;

  /// Whether the transaction is rolled back after the request.
  final bool dryRun;

  /// The options of an explain request.
  final PostgrestExplainOptions? explainOptions;

  /// How the request is sent: its headers, retry policy, timeout and abort
  /// signal.
  final PostgrestRequestOptions options;

  /// A copy with the given fields replaced.
  ///
  /// A field that is not given keeps its value, so a nullable field cannot
  /// be cleared here; build a new request for that.
  PostgrestTableRequest copyWith({
    PostgrestTable<Object?, Object?, Object?>? table,
    PostgrestTableOperation? operation,
    String? schema,
    List<PostgrestSelectable<Object?>>? columns,
    PostgrestFilter<Object?>? filter,
    List<PostgrestOrdering<Object?>>? orderings,
    int? limit,
    int? offset,
    List<PostgrestEmbeddedScope<Object?>>? embeddedScopes,
    PostgrestResultShape? shape,
    CountOption? countOption,
    Object? payload,
    bool? readOnly,
    List<PostgrestStoredColumn<Object?, Object>>? onConflict,
    bool? ignoreDuplicates,
    bool? returning,
    int? maxAffected,
    bool? stripNulls,
    bool? dryRun,
    PostgrestExplainOptions? explainOptions,
    PostgrestRequestOptions? options,
  }) => PostgrestTableRequest(
    table: table ?? this.table,
    operation: operation ?? this.operation,
    schema: schema ?? this.schema,
    columns: columns ?? this.columns,
    filter: filter ?? this.filter,
    orderings: orderings ?? this.orderings,
    limit: limit ?? this.limit,
    offset: offset ?? this.offset,
    embeddedScopes: embeddedScopes ?? this.embeddedScopes,
    shape: shape ?? this.shape,
    countOption: countOption ?? this.countOption,
    payload: payload ?? this.payload,
    readOnly: readOnly ?? this.readOnly,
    onConflict: onConflict ?? this.onConflict,
    ignoreDuplicates: ignoreDuplicates ?? this.ignoreDuplicates,
    returning: returning ?? this.returning,
    maxAffected: maxAffected ?? this.maxAffected,
    stripNulls: stripNulls ?? this.stripNulls,
    dryRun: dryRun ?? this.dryRun,
    explainOptions: explainOptions ?? this.explainOptions,
    options: options ?? this.options,
  );
}

/// What a [PostgrestTableExecutor] produced for a [PostgrestTableRequest].
///
/// [data] follows the request's [PostgrestTableRequest.shape]: a
/// `List<Map<String, dynamic>>` for rows, a `Map<String, dynamic>` (or
/// `null`) for a single row, a `String` for csv and explain, a
/// `Map<String, dynamic>` for GeoJSON, and `null` when nothing was asked
/// back. A [PostgrestResultShape.value] request gets the decoded response body
/// as it is. The typed builder converts it into the table's row type.
@experimental
final class PostgrestTableResult {
  const PostgrestTableResult({this.data, this.count});

  /// The decoded result, shaped as described on the class.
  final Object? data;

  /// The row count, when the request asked for one.
  final int? count;
}
