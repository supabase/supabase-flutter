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
    bool autoRetry = true,
    Duration? requestTimeout,
  }) : _config = _RequestConfig(
         url: Uri.parse(url),
         headers: {...?headers},
         schema: schema,
         httpClient: httpClient,
         jsonCodec: jsonCodec,
         autoRetry: autoRetry,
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
  /// as a string. A [DateTime] is sent as its timestamp text the same way.
  PostgrestFilterBuilder<T> rpc<T>([
    Object? params,
    bool get = false,
  ]) {
    final arguments = _jsonValue(params);
    final query = get && postgrestArgumentsFitQuery(arguments);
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

/// [value] with each `NaN` or infinite [double] and each [DateTime] in it, at
/// any depth, replaced by the text Postgres reads it from, `NaN`, `Infinity`,
/// `-Infinity` or the timestamp, since JSON cannot carry them. [value] itself
/// when it holds none.
Object? _jsonValue(Object? value) =>
    _hasUnencodableValue(value) ? _withRenderedValues(value) : value;

bool _hasUnencodableValue(Object? value) => switch (value) {
  double(isFinite: false) || DateTime() => true,
  Map() => value.values.any(_hasUnencodableValue),
  List() when value is! Uint8List => value.any(_hasUnencodableValue),
  _ => false,
};

Object? _withRenderedValues(Object? value) => switch (value) {
  double(isFinite: false) || DateTime() => renderPostgrestQueryValue(value),
  Map() => value.map((key, item) => MapEntry(key, _jsonValue(item))),
  List() => value.map(_jsonValue).toList(),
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
