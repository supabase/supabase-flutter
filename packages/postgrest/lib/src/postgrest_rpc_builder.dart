part of 'postgrest_builder.dart';

/// Builds a stored procedure call.
///
/// Like [PostgrestQueryBuilder] it is not executable itself: [rpc] has to be
/// called to obtain an executable builder.
@immutable
class PostgrestRpcBuilder {
  PostgrestRpcBuilder(
    String url, {
    Map<String, String>? headers,
    String? schema,
    Client? httpClient,
    required AsyncJsonCodec jsonCodec,
    SupabaseRetryOptions retryOptions = const SupabaseRetryOptions(),
    Duration? requestTimeout,
  }) : _config = _RequestConfig(
         url: Uri.parse(url),
         headers: {...?headers},
         schema: schema,
         httpClient: httpClient,
         jsonCodec: jsonCodec,
         retry: retryOptions,
         requestTimeout: requestTimeout,
       );
  final _RequestConfig _config;

  /// Performs a database function call.
  ///
  /// [params] is an optional object to pass as arguments to the function call.
  ///
  /// When [get] is set to `true`, [params] must be a [Map] or `null`, and the
  /// function is called with a `GET` request in read-only access mode, with
  /// [params] as query parameters. A call with an argument PostgREST would
  /// read as an option of the request, such as `limit`, a `null` value, a
  /// list or map value, or a value it would read as a filter, such as
  /// `eq.foo` or `not.available`, is sent as a `POST` instead, which is
  /// neither read-only nor retried.
  ///
  /// JSON has no `NaN` or infinity, so a non-finite [double] in [params] is
  /// sent as the text `NaN`, `Infinity` or `-Infinity`. A numeric argument
  /// reads it back as the number, while a `json` or `jsonb` argument holds it
  /// as a string.
  PostgrestFilterBuilder<T> rpc<T>([
    Object? params,
    bool get = false,
  ]) {
    final arguments = _nonFiniteNumbersAsText(params);
    final query =
        get &&
        postgrestArgumentsFitQuery(arguments) &&
        !_hasJsonValue(arguments);
    return _filterBuilder(
      _config.copyWith(
        method: query ? HttpMethod.get : HttpMethod.post,
        url: query ? _appendArguments(_config.url, arguments) : null,
        body: get && !query ? _jsonArguments(arguments! as Map) : arguments,
        functionCall: true,
      ),
    );
  }
}

/// Whether one of [params] is a JSON array or object. A query parameter
/// carries it as text whose form depends on the parameter's type, `{1,2}` for
/// an `int[]` and `[1,2]` for a `jsonb`, while a `POST` body suits both.
bool _hasJsonValue(Object? params) =>
    params is Map &&
    params.values.any(
      (value) => value is Map || (value is List && value is! Uint8List),
    );

/// [value] with each `NaN` or infinite [double] in it, at any depth, replaced
/// by the text Postgres reads it from, `NaN`, `Infinity` or `-Infinity`,
/// since JSON cannot carry them. [value] itself when it holds none.
Object? _nonFiniteNumbersAsText(Object? value) =>
    _hasNonFiniteNumber(value) ? _withNonFiniteNumbersAsText(value) : value;

bool _hasNonFiniteNumber(Object? value) => switch (value) {
  double(isFinite: false) => true,
  Map() => value.values.any(_hasNonFiniteNumber),
  List() when value is! Uint8List => value.any(_hasNonFiniteNumber),
  _ => false,
};

Object? _withNonFiniteNumbersAsText(Object? value) => switch (value) {
  double(isFinite: false) => value.toString(),
  Map() => value.map(
    (key, item) => MapEntry(key, _nonFiniteNumbersAsText(item)),
  ),
  List() => value.map(_nonFiniteNumbersAsText).toList(),
  _ => value,
};

/// [arguments] with each value that JSON cannot carry, such as a [DateTime],
/// rendered the way [_appendArguments] renders it, for a read-only call sent
/// as a `POST`.
Map<Object?, Object?> _jsonArguments(Map<Object?, Object?> arguments) =>
    arguments.map((name, value) => MapEntry(name, _jsonArgument(value)));

Object? _jsonArgument(Object? value) => switch (value) {
  null || String() || num() || bool() || Map() => value,
  Uint8List() => renderPostgrestQueryValue(value),
  List() => value.map(_jsonArgument).toList(),
  _ => renderPostgrestQueryValue(value),
};

/// [url] with each of the function arguments in [params] appended as a query
/// parameter, for a call sent without a body.
Uri _appendArguments(Uri url, Object? params) {
  if (params == null) return url;
  if (params is! Map) {
    throw ArgumentError.value(params, 'params', 'argument must be a Map');
  }
  var withArguments = url;
  for (final entry in params.entries) {
    assert(
      entry.key is String,
      "RPC params map keys must be of type String",
    );
    withArguments = withArguments.appendSearchParameters(
      entry.key.toString(),
      renderPostgrestQueryValue(entry.value),
    );
  }
  return withArguments;
}
