import 'dart:async';
import 'dart:convert';
import 'dart:core';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import 'package:postgrest/src/abortable_timeout.dart';
import 'package:postgrest/src/logger.dart';
import 'package:postgrest/src/postgrest_attempt.dart' show redactPostgrestUrl;
import 'package:postgrest/src/postgrest_typed_builder.dart'
    show
        checkPostgrestHeadArguments,
        checkPostgrestRange,
        postgrestArgumentsFitQuery,
        postgrestJsonToDouble,
        quotePostgrestFilterColumn,
        renderPostgrestQueryValue;
import 'package:meta/meta.dart';
import 'package:postgrest/postgrest.dart';
import 'package:supabase_common/supabase_common.dart';
import 'package:supabase_common/supabase_common.dart' as common show retry;

part 'postgrest_filter_builder.dart';
part 'postgrest_query_builder.dart';
part 'postgrest_rpc_builder.dart';
part 'postgrest_transform_builder.dart';

typedef _Nullable<T> = T?;

/// The immutable request state carried through the builder chain.
///
/// Everything here is independent of the builder's generic types (only the
/// converter depends on them), so the typed builders can share and rewrap a
/// single config instance without re-listing its fields.
@immutable
class _RequestConfig {
  const _RequestConfig({
    required this.url,
    required this.headers,
    this.schema,
    this.method,
    this.body,
    this.httpClient,
    this.jsonCodec,
    this.count,
    this.maybeSingle = false,
    this.stripNulls = false,
    this.functionCall = false,
    required this.autoRetry,
    this.requestTimeout,
    this.abortSignal,
    this.attemptObservers = const [],
  });

  final Uri url;
  final Headers headers;
  final String? schema;
  final HttpMethod? method;
  final Object? body;
  final Client? httpClient;
  final AsyncJsonCodec? jsonCodec;
  final CountOption? count;
  final bool maybeSingle;
  final bool stripNulls;

  /// Whether this request calls a database function, whose [body] holds the
  /// arguments.
  final bool functionCall;
  final bool autoRetry;
  final Duration? requestTimeout;
  final Future<void>? abortSignal;
  final List<PostgrestAttemptObserver> attemptObservers;

  _RequestConfig copyWith({
    Uri? url,
    Headers? headers,
    String? schema,
    HttpMethod? method,
    Object? body,
    Client? httpClient,
    AsyncJsonCodec? jsonCodec,
    CountOption? count,
    bool? maybeSingle,
    bool? stripNulls,
    bool? functionCall,
    bool? autoRetry,
    Duration? requestTimeout,
    Future<void>? abortSignal,
    List<PostgrestAttemptObserver>? attemptObservers,
  }) {
    return _RequestConfig(
      url: url ?? this.url,
      headers: headers ?? this.headers,
      schema: schema ?? this.schema,
      method: method ?? this.method,
      body: body ?? this.body,
      httpClient: httpClient ?? this.httpClient,
      jsonCodec: jsonCodec ?? this.jsonCodec,
      count: count ?? this.count,
      maybeSingle: maybeSingle ?? this.maybeSingle,
      stripNulls: stripNulls ?? this.stripNulls,
      functionCall: functionCall ?? this.functionCall,
      autoRetry: autoRetry ?? this.autoRetry,
      requestTimeout: requestTimeout ?? this.requestTimeout,
      abortSignal: abortSignal ?? this.abortSignal,
      attemptObservers: attemptObservers ?? this.attemptObservers,
    );
  }
}

/// [builder] with [observers] called for each HTTP attempt it sends, the
/// first one outermost.
@internal
PostgrestBuilder<T> withPostgrestAttemptObservers<T>(
  PostgrestBuilder<T> builder,
  List<PostgrestAttemptObserver> observers,
) => PostgrestBuilder._(
  config: builder._config.copyWith(attemptObservers: observers),
  decode: builder._decode,
);

/// PostgREST only honors `nulls=stripped` on its own array and object media
/// types, so a plain JSON request is upgraded to the array media type. Any
/// other media type, such as CSV or a plan, is left untouched.
void _applyStripNulls(Map<String, String> headers) {
  String? existing;
  for (final MapEntry(:key, :value) in headers.entries) {
    if (key.toLowerCase() == 'accept') {
      existing = value;
    }
  }
  final accept = existing ?? HttpMediaType.json.value;
  final separator = accept.indexOf(';');
  final mediaType = separator == -1 ? accept : accept.substring(0, separator);
  final parameters = separator == -1 ? '' : accept.substring(separator);
  final strippable = switch (mediaType.trim()) {
    'application/vnd.pgrst.array+json' => 'application/vnd.pgrst.array+json',
    'application/vnd.pgrst.object+json' => 'application/vnd.pgrst.object+json',
    final other when other == HttpMediaType.json.value =>
      'application/vnd.pgrst.array+json',
    _ => null,
  };
  if (strippable == null || parameters.contains('nulls=stripped')) return;
  headers.removeWhere((name, _) => name.toLowerCase() == 'accept');
  headers[HttpHeader.accept] = '$strippable$parameters;nulls=stripped';
}

/// Treats an empty `Prefer` value as absent, so every append site can rely on
/// a plain null check instead of separately re-checking for emptiness.
String? _emptyPreferAsNull(String? prefer) =>
    (prefer == null || prefer.isEmpty) ? null : prefer;

/// Returns a copy of [headers] with [key] set to [value]. A `Prefer` value is
/// merged entry by entry with the one [headers] holds, so a preference in
/// [value] replaces only the one with the same name.
@internal
Map<String, String> withPostgrestHeader(
  Map<String, String> headers,
  String key,
  String value,
) {
  final updated = {...headers};
  if (key.toLowerCase() == 'prefer') {
    _mergePrefer(
      updated,
      value
          .split(',')
          .map((preference) => preference.trim())
          .where((preference) => preference.isNotEmpty)
          .toList(),
    );
  } else {
    updated[key] = value;
  }
  return updated;
}

void _mergePrefer(Map<String, String> headers, List<String> preferences) {
  String keyOf(String preference) {
    final separator = preference.indexOf('=');
    final key = separator == -1
        ? preference
        : preference.substring(0, separator);
    return key.trim().toLowerCase();
  }

  String? existing;
  for (final MapEntry(:key, :value) in headers.entries) {
    if (key.toLowerCase() == 'prefer') {
      existing = value;
    }
  }
  headers.removeWhere((name, _) => name.toLowerCase() == 'prefer');

  final deduplicated = {
    for (final preference in preferences) keyOf(preference): preference,
  };
  final replaced = deduplicated.keys.toSet();
  final kept = (_emptyPreferAsNull(existing) ?? '')
      .split(',')
      .map((preference) => preference.trim())
      .where(
        (preference) =>
            preference.isNotEmpty && !replaced.contains(keyOf(preference)),
      );

  final merged = [...kept, ...deduplicated.values];
  if (merged.isNotEmpty) headers[HttpHeader.prefer] = merged.join(',');
}

extension on Uri {
  /// Returns this url with [value] appended to the values of query parameter
  /// [key].
  ///
  /// Uses lists to allow multiple values for the same key.
  Uri appendSearchParameters(String key, String value) => _withSearchParameters(
    {
      ...queryParametersAll,
      key: [...?queryParametersAll[key], value],
    },
  );

  /// Returns this url with the values of query parameter [key] replaced by
  /// [value].
  Uri overrideSearchParameters(String key, String value) =>
      _withSearchParameters({
        ...queryParametersAll,
        key: [value],
      });

  /// Returns this url with [parameters] as its query, each value written as
  /// `key=value`.
  ///
  /// `replace(queryParameters:)` writes an empty value as a bare `key`, which
  /// PostgREST drops, so an empty function argument would never arrive.
  Uri _withSearchParameters(Map<String, List<String>> parameters) => replace(
    query: [
      for (final MapEntry(:key, value: values) in parameters.entries)
        for (final value in values)
          [key, value].map(Uri.encodeQueryComponent).join('='),
    ].join('&'),
  );
}

/// Derives the awaited value of a request from its decoded [body] and the row
/// [count] read from the `Content-Range` header, if there was one.
///
/// Every step that changes what a request resolves to, `select()`, `single()`,
/// `count()`, `withConverter()` and the like, supplies its own decoder. The
/// decoders compose in call order, so the awaited type is a single type
/// parameter on the builder instead of one for the wire shape, one for the
/// converted data and one for the wrapped response.
typedef _ResultDecoder<T> = T Function(Object? body, int? count);

/// The decoder of a request whose result is the response body as is, narrowed
/// to [T] the way PostgREST shapes it.
_ResultDecoder<T> _bodyDecoder<T>() =>
    (body, _) => _bodyAs<T>(body);

/// Narrows a decoded JSON [body] to [T].
///
/// The JSON decoders produce `List<dynamic>` and `Map<String, dynamic>`, so a
/// request typed as [PostgrestList], [PostgrestMap] or a list of scalars, such
/// as the `List<int>` of a function that returns `setof int`, or a nullable
/// form of one of these, needs its elements re-typed, which a plain cast
/// cannot do.
T _bodyAs<T>(Object? body) {
  if (body == null) return body as T;
  final decode = _bodyDecoders[T];
  return (decode == null ? body : decode(body)) as T;
}

final Map<Type, Object Function(Object body)> _bodyDecoders = {
  ..._decodersOf((json) => json as PostgrestMap),
  PostgrestMap: (body) => PostgrestMap.from(body as Map),
  _Nullable<PostgrestMap>: (body) => PostgrestMap.from(body as Map),
  ..._decodersOf(postgrestJsonToDouble),
  ..._decodersOf(
    (json) => json is num ? json : postgrestJsonToDouble(json),
  ),
  ..._decodersOf((json) => json as int),
  ..._decodersOf((json) => json as String),
  ..._decodersOf((json) => json as bool),
};

/// The decoders of [E], a list of it, and the nullable forms of both.
Map<Type, Object Function(Object body)> _decodersOf<E extends Object>(
  E Function(Object json) element,
) {
  List<E> list(Object body) => [
    for (final json in body as Iterable) element(json as Object),
  ];
  List<E?> listOfNullable(Object body) => [
    for (final json in body as Iterable) json == null ? null : element(json),
  ];
  return {
    E: element,
    _Nullable<E>: element,
    List<E>: list,
    _Nullable<List<E>>: list,
    List<E?>: listOfNullable,
    _Nullable<List<E?>>: listOfNullable,
  };
}

/// The decoder of a `HEAD` request that only asks for the row count.
int _rowCountDecoder(Object? body, int? count) => _reportedCount(count);

/// [count], or a [PostgrestException] when the response reported none.
int _reportedCount(int? count) =>
    count ??
    (throw const PostgrestException(
      'The response reported no row count in its Content-Range header',
    ));

/// Wraps [config] in the executable transform phase once a table operation
/// that has no rows to filter, such as an insert, has been chosen, decoding
/// the response body as [P].
PostgrestTransformBuilder<P> _transformBuilder<P>(_RequestConfig config) =>
    PostgrestTransformBuilder(
      PostgrestBuilder._(config: config, decode: _bodyDecoder<P>()),
    );

/// Wraps [config] in the executable filter phase once a table operation or
/// function call has been chosen, decoding the response body as [P] unless
/// the operation resolves to something else and passes its own [decode].
PostgrestFilterBuilder<P> _filterBuilder<P>(
  _RequestConfig config, {
  _ResultDecoder<P>? decode,
}) => PostgrestFilterBuilder(
  PostgrestBuilder._(config: config, decode: decode ?? _bodyDecoder<P>()),
);

/// Convert list filter to query parameters string
String _cleanFilterList(List<dynamic> filter) {
  if (filter.every((element) => element is num)) {
    return filter.map((s) => '$s').join(',');
  }
  return filter
      .map((s) => _quoteListItem(renderPostgrestQueryValue(s)))
      .join(',');
}

String _quoteListItem(String item) =>
    '"${item.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

/// An executable PostgREST request that resolves to [T] when awaited.
///
/// The request itself, its URL, headers and body, is fixed by the time a
/// builder of this type is reached. What remains configurable is how the
/// request is sent, through [retry], [requestTimeout], [abortSignal] and
/// [setHeader], and how its result is shaped, through [withConverter] and
/// [count].
@immutable
class PostgrestBuilder<T> implements Future<T> {
  PostgrestBuilder({
    required Uri url,
    required Headers headers,
    String? schema,
    HttpMethod? method,
    Object? body,
    Client? httpClient,
    AsyncJsonCodec? jsonCodec,
    bool maybeSingle = false,
    bool autoRetry = true,
    Duration? requestTimeout,
    Future<void>? abortSignal,
  }) : _decode = _bodyDecoder<T>(),
       _config = _RequestConfig(
         url: url,
         headers: headers,
         schema: schema,
         method: method,
         body: body,
         httpClient: httpClient,
         jsonCodec: jsonCodec,
         maybeSingle: maybeSingle,
         autoRetry: autoRetry,
         requestTimeout: requestTimeout,
         abortSignal: abortSignal,
       );

  /// Rewraps an existing [config] under a possibly different [decode] (and
  /// therefore possibly different awaited type). This is what lets the typed
  /// builders share a single config instance without re-listing its fields.
  const PostgrestBuilder._({
    required _RequestConfig config,
    required _ResultDecoder<T> decode,
  }) : _config = config,
       _decode = decode;
  final _RequestConfig _config;
  final _ResultDecoder<T> _decode;

  Object? get _body => _config.body;
  Headers get _headers => _config.headers;
  bool get _maybeSingle => _config.maybeSingle;

  /// Whether [_maybeSingle] counts the rows on the client, as it does for a
  /// read and for a function call, instead of leaving it to PostgREST.
  bool get _countsMaybeSingleOnClient =>
      _method == HttpMethod.get ||
      _method == HttpMethod.head ||
      _config.functionCall;
  bool get _stripNulls => _config.stripNulls;
  HttpMethod? get _method => _config.method;
  String? get _schema => _config.schema;
  Uri get _url => _config.url;
  Client? get _httpClient => _config.httpClient;
  AsyncJsonCodec? get _jsonCodec => _config.jsonCodec;
  CountOption? get _count => _config.count;
  Duration? get _requestTimeout => _config.requestTimeout;
  Future<void>? get _abortSignal => _config.abortSignal;

  PostgrestBuilder<T> _copyWith({
    Uri? url,
    Headers? headers,
    String? schema,
    HttpMethod? method,
    Object? body,
    Client? httpClient,
    AsyncJsonCodec? jsonCodec,
    CountOption? count,
    bool? maybeSingle,
    bool? stripNulls,
    bool? autoRetry,
    Duration? requestTimeout,
    Future<void>? abortSignal,
  }) => PostgrestBuilder._(
    config: _config.copyWith(
      url: url,
      headers: headers,
      schema: schema,
      method: method,
      body: body,
      httpClient: httpClient,
      jsonCodec: jsonCodec,
      count: count,
      maybeSingle: maybeSingle,
      stripNulls: stripNulls,
      autoRetry: autoRetry,
      requestTimeout: requestTimeout,
      abortSignal: abortSignal,
    ),
    decode: _decode,
  );

  /// Converts the value this request resolves to into [U].
  ///
  /// [converter] runs on the awaited value once the response has been decoded,
  /// so it receives whatever the request resolved to at this point in the
  /// chain, and the request resolves to its result from here on:
  ///
  /// ```dart
  /// List<User> users = await postgrest
  ///     .from('users')
  ///     .select()
  ///     .withConverter((users) => users.map(User.fromJson).toList());
  /// ```
  ///
  /// Combined with [count], the order of the two calls decides what the
  /// converter sees. Converting first and counting after keeps the converter
  /// on the data:
  ///
  /// ```dart
  /// final response = await postgrest
  ///     .from('users')
  ///     .select()
  ///     .withConverter((users) => users.map(User.fromJson).toList())
  ///     .count(CountOption.exact);
  /// List<User> users = response.data;
  /// int count = response.count;
  /// ```
  PostgrestBuilder<U> withConverter<U>(PostgrestConverter<U, T> converter) =>
      PostgrestBuilder._(
        config: _config,
        decode: (body, count) => converter(_decode(body, count)),
      );

  /// Performs additionally to the query a count query.
  ///
  /// It's used to retrieve the total number of rows that satisfy the
  /// query. The value for count respects any filters (e.g. eq, gt), but ignores
  /// modifiers (e.g. limit, range).
  ///
  /// This wraps what the request resolves to in a [PostgrestResponse] carrying
  /// both the data and the count.
  ///
  /// Throws a [PostgrestException] when the response reports no row count.
  ///
  /// ```dart
  /// final response = await postgrest
  ///    .from('users')
  ///    .select()
  ///    .count(CountOption.exact);
  /// final users = response.data;
  /// int count = response.count;
  /// ```
  PostgrestBuilder<PostgrestResponse<T>> count([
    CountOption count = CountOption.exact,
  ]) => PostgrestBuilder._(
    config: _config.copyWith(count: count),
    decode: (body, rowCount) => PostgrestResponse(
      data: _decode(body, rowCount),
      count: _reportedCount(rowCount),
    ),
  );

  /// Turns the automatic retry on or off for this request, overriding
  /// [PostgrestClient.autoRetry].
  ///
  /// {@template postgrest_auto_retry}
  /// A GET or HEAD request that fails with a network error or answers with
  /// one of [PostgrestClient.retryableStatusCodes] is sent up to 3 more times.
  /// The n-th retry carries an `X-Retry-Count: n` header and waits a random
  /// delay of up to 1, 2 and 4 seconds, or what a `Retry-After` header of up
  /// to 30 seconds asks for. A longer `Retry-After` ends the retries. No other
  /// request is retried, since a write could take effect twice.
  /// {@endtemplate}
  PostgrestBuilder<T> retry({bool enabled = true}) =>
      _copyWith(autoRetry: enabled);

  /// Bounds how long a single attempt of this request may go without
  /// progress, overriding the timeout configured on [PostgrestClient].
  ///
  /// The timer restarts whenever a chunk of the request body is sent or a
  /// chunk of the response arrives, so a large transfer that keeps moving is
  /// not cut short. A timed-out attempt is cancelled and throws a
  /// [PostgrestTransportException] whose cause is a [TimeoutException], unless
  /// it is a GET or HEAD request with retries left, which is retried instead.
  /// See [retry].
  /// Use [PostgrestBuilder.timeout] to bound the whole request, or
  /// [abortSignal] to cancel the request outright, which both stop retrying
  /// immediately.
  PostgrestBuilder<T> requestTimeout(Duration timeout) =>
      _copyWith(requestTimeout: timeout);

  /// Allows manually triggering request abortion by completing the provided
  /// [Future].
  ///
  /// [abortSignal] must not complete with an error.
  ///
  /// On abort, a [RequestAbortedException] will be thrown.
  /// This is useful for setting a timeout for the request.
  ///
  /// Aborting a request will also stop any retries.
  ///
  /// ## Examples:
  /// ### Event based:
  ///
  /// ```dart
  /// final abortSignal = Completer<void>();
  ///
  /// abortSignal.complete(); // Call in some event handler to abort the request
  ///
  /// try {
  ///   final response = await client
  ///   .from('table')
  ///   .select()
  ///   .abortSignal(abortSignal.future);
  /// } on RequestAbortedException catch (error) {
  ///  print('Request was aborted: $error');
  /// }
  /// ```
  ///
  /// ### Timer based:
  ///
  /// ```dart
  /// try {
  ///   final response = await client
  ///   .from('table')
  ///   .select()
  ///   .abortSignal(Future.delayed(Duration(seconds: 5)));
  /// } on RequestAbortedException catch (error) {
  ///  print('Request was aborted: $error');
  /// }
  /// ```
  PostgrestBuilder<T> abortSignal(Future<void> abortSignal) {
    return _copyWith(abortSignal: abortSignal);
  }

  /// Returns a copy of this request with [key] set to [value] in its headers.
  ///
  /// A `Prefer` header is merged with the one the request already carries
  /// instead of replacing it, so the preferences the SDK built, such as
  /// `return=representation` or `resolution=merge-duplicates`, are kept. A
  /// preference in [value] wins over one with the same name.
  PostgrestBuilder<T> setHeader(String key, String value) {
    return _copyWith(headers: withPostgrestHeader(_headers, key, value));
  }

  /// Returns a copy of this request that sends [token] as
  /// `Authorization: Bearer <token>`, instead of the token of the client.
  PostgrestBuilder<T> accessToken(String token) =>
      setHeader('Authorization', 'Bearer $token');

  /// Returns a copy of this request whose `X-Client-Info` header also lists
  /// [features], see [withClientInfoFeatures].
  @internal
  PostgrestBuilder<T> addClientInfoFeatures(Set<String> features) {
    return _copyWith(headers: withClientInfoFeatures(_headers, features));
  }

  Future<T> _execute() async {
    final HttpMethod? method = _method;
    final execHeaders = {..._headers};

    if (_stripNulls) _applyStripNulls(execHeaders);

    final count = _count;
    if (count != null) {
      _mergePrefer(execHeaders, [
        'count=${count.name}',
      ]);
    }

    if (method == null) {
      throw ArgumentError(
        'Missing table operation: select, insert, update or delete',
      );
    }

    final schema = _schema;
    if (schema == null) {
    } else if (method == HttpMethod.get || method == HttpMethod.head) {
      execHeaders[HttpHeader.acceptProfile] = schema;
    } else {
      execHeaders[HttpHeader.contentProfile] = schema;
    }
    if (method != HttpMethod.get && method != HttpMethod.head) {
      execHeaders[HttpHeader.contentType] = HttpMediaType.json.value;
    }
    final bodyBytes = switch (method) {
      HttpMethod.post ||
      HttpMethod.put ||
      HttpMethod.patch => await _encodeBody(),
      HttpMethod.get || HttpMethod.head || HttpMethod.delete => null,
    };
    postgrestLogger.finest(() => "Request: ${method.value} ${_url.loggable}");

    final requestTimeout = _requestTimeout;

    Future<http.Response> send(Map<String, String> extraHeaders) async {
      final idleTimeout = IdleTimeout(requestTimeout);
      final request = idleTimeout.request(
        method.value,
        _url,
        abortSignal: _abortSignal,
      );
      request.headers.addAll(execHeaders);
      for (final MapEntry(:key, :value) in extraHeaders.entries) {
        request.headers.putIfAbsent(key, () => value);
      }
      switch (method) {
        case HttpMethod.post || HttpMethod.put || HttpMethod.patch:
          request.bodyBytes = bodyBytes!;
        case HttpMethod.get || HttpMethod.head || HttpMethod.delete:
          break;
      }
      try {
        final streamResponse = await idleTimeout.send(request, _httpClient);
        try {
          return await http.Response.fromStream(streamResponse);
        } on RequestAbortedException {
          rethrow;
        } on Exception catch (error) {
          if (isSuccessStatusCode(streamResponse.statusCode) ||
              error is TimeoutException) {
            rethrow;
          }
          throw PostgrestApiException(
            message: 'Failed to read the response: ${loggableErrorText(error)}',
            statusCode: streamResponse.statusCode,
            requestId: streamResponse.headers.requestId,
            traceId: request.headers.traceId,
            headers: streamResponse.headers,
            details: error,
          );
        }
      } on RequestAbortedException {
        rethrow;
      } on SupabaseException {
        rethrow;
      } on TimeoutException catch (error) {
        throw PostgrestTransportException(
          'Request timed out',
          traceId: request.headers.traceId,
          cause: error,
        );
      } on Exception catch (error) {
        throw PostgrestTransportException(
          'Request failed: ${loggableErrorText(error)}',
          traceId: request.headers.traceId,
          cause: error,
        );
      }
    }

    Future<http.Response> sendAttempt(int resendCount) {
      final observers = _config.attemptObservers;
      if (observers.isEmpty) return send(const {});
      final attempt = PostgrestAttempt(
        method: method,
        url: redactPostgrestUrl(_url),
        resendCount: resendCount,
      );
      var sendObserved = send;
      for (final observer in observers.reversed) {
        final inner = sendObserved;
        sendObserved = (headers) => _observeAttempt(
          observer,
          attempt,
          (added) => inner({...headers, ...added}),
        );
      }
      return sendObserved(const {});
    }

    final response = await _executeWithRetry(sendAttempt, method, execHeaders);
    return await _parseResponse(response, method);
  }

  /// Sends one attempt through [observer] and completes with what the
  /// attempt produced as soon as it settles, without waiting for the
  /// observer.
  ///
  /// An observer that has not sent the attempt by the time it returns, or
  /// that throws before sending it, is logged and the attempt is sent
  /// without it, so a pending observer never holds the request back.
  static Future<http.Response> _observeAttempt(
    PostgrestAttemptObserver observer,
    PostgrestAttempt attempt,
    Future<http.Response> Function(Map<String, String> headers) send,
  ) {
    Future<http.Response>? sent;
    var reserved = false;
    bool reserve() {
      if (reserved) return false;
      reserved = true;
      return true;
    }

    Object? sendError;
    Future<void> observed;
    try {
      observed = observer(attempt, ({headers = const {}}) async {
        if (!reserve()) throw StateError('An attempt is sent once');
        final response = sent = send(headers);
        try {
          return (await response).statusCode;
        } catch (error) {
          sendError = error;
          rethrow;
        }
      });
    } catch (error, stackTrace) {
      observed = Future.error(error, stackTrace);
    }
    if (reserve()) {
      sent = send(const {});
      postgrestLogger.warning(
        'The attempt observer did not send the attempt before returning',
      );
    }
    unawaited(
      observed.then(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          if (!identical(error, sendError)) {
            postgrestLogger.warning(
              'The attempt observer failed',
              error,
              stackTrace,
            );
          }
        },
      ),
    );
    return sent!;
  }

  static const _retryPolicy = FullJitterRetryPolicy(
    count: 3,
    initialDelay: Duration(seconds: 1),
    maxDelay: Duration(seconds: 30),
  );

  Future<http.Response> _executeWithRetry(
    Future<http.Response> Function(int resendCount) send,
    HttpMethod method,
    Map<String, String> execHeaders,
  ) {
    final isRetryableMethod =
        method == HttpMethod.get || method == HttpMethod.head;
    if (!isRetryableMethod || !_config.autoRetry) {
      return send(0);
    }

    var attempt = 0;
    return common.retry(
      () {
        if (attempt > 0) {
          execHeaders[HttpHeader.retryCount] = attempt.toString();
        }
        return send(attempt++);
      },
      options: _retryPolicy,
      retryIf: (error) =>
          error is PostgrestTransportException ||
          (error is PostgrestApiException &&
              PostgrestClient.retryableStatusCodes.contains(error.statusCode)),
      retryIfResult: (response) =>
          PostgrestClient.retryableStatusCodes.contains(response.statusCode),
      retryAfter: (outcome) => switch (outcome) {
        http.Response(:final headers) ||
        PostgrestApiException(:final headers) => parseRetryAfter(headers),
        _ => null,
      },
      abortSignal: _abortSignal,
    );
  }

  /// Encodes the request body, on the codec when there is one so that a large
  /// payload, a bulk insert for example, does not block the calling isolate.
  Future<Uint8List> _encodeBody() async {
    final jsonCodec = _jsonCodec;
    if (jsonCodec == null) {
      return JsonUtf8Encoder().convert(_body) as Uint8List;
    }
    return jsonCodec.encodeBytes(_body);
  }

  /// Parse request response to json object if possible
  Future<T> _parseResponse(http.Response response, HttpMethod method) async {
    final requestId = response.headers.requestId;
    final traceId = response.request?.headers.traceId;
    if (isSuccessStatusCode(response.statusCode)) {
      Object? body;
      int? count;

      if (response.request!.method != HttpMethod.head.value) {
        if (response.bodyBytes.isEmpty) {
          body = null;
        } else if (response.request!.headers[HttpHeader.accept] == 'text/csv') {
          body = response.body;
        } else if (_headers[HttpHeader.accept] != null &&
            _headers[HttpHeader.accept]!.contains(
              'application/vnd.pgrst.plan',
            )) {
          body = response.body;
        } else {
          try {
            final jsonCodec = _jsonCodec;
            if (jsonCodec != null) {
              body = await jsonCodec.decodeBytes(response.bodyBytes);
            } else {
              body = jsonDecode(utf8.decode(response.bodyBytes));
            }
          } on FormatException catch (_) {
            throw PostgrestApiException(
              message: response.body,
              statusCode: response.statusCode,
              requestId: requestId,
              traceId: traceId,
              headers: response.headers,
              body: response.body,
              details: response.reasonPhrase,
            );
          }
        }
      }

      final contentRange = response.headers['content-range'];

      if (_maybeSingle && _countsMaybeSingleOnClient) {
        final rowCount = _rowCount(contentRange, body);
        if (rowCount > 1) {
          final exception = PostgrestApiException(
            statusCode: 406,
            errorCode: 'PGRST116',
            requestId: requestId,
            traceId: traceId,
            headers: response.headers,
            body: response.body,
            details:
                'Results contain $rowCount rows, application/vnd.pgrst.object+json requires 1 row',
            hint: null,
            message: 'JSON object requested, multiple (or no) rows returned',
          );

          postgrestLogger.finest(
            () =>
                'PGRST116 (${exception.statusCode}) for request '
                '${_url.loggable}',
          );
          throw exception;
        } else if (rowCount == 0) {
          body = null;
        } else if (body is List && body.length == 1) {
          body = body.first;
        }
        if (body != null && body is! Map) {
          throw StateError(
            'maybeSingle() resolves to a row object, but ${_url.loggable} '
            'returned a ${body.runtimeType}. Call the function without '
            'maybeSingle(), or through client.rpc.value, to read the value.',
          );
        }
      }

      if (contentRange != null && contentRange.length > 1) {
        count = int.tryParse(contentRange.split('/').last);
      }

      return _decode(body, count);
    }
    PostgrestApiException error;
    if (response.request!.method != HttpMethod.head.value) {
      final errorJson = tryDecodeJsonObject(response.body);
      if (errorJson == null) {
        error = PostgrestApiException(
          message: response.body,
          statusCode: response.statusCode,
          requestId: requestId,
          traceId: traceId,
          headers: response.headers,
          body: response.body,
          details: response.reasonPhrase,
        );
      } else {
        error = PostgrestApiException.fromJson(
          errorJson,
          message: response.body,
          statusCode: response.statusCode,
          details: response.reasonPhrase,
          requestId: requestId,
          traceId: traceId,
          headers: response.headers,
          body: response.body,
        );
      }
    } else {
      error = PostgrestApiException(
        statusCode: response.statusCode,
        message: response.body,
        requestId: requestId,
        traceId: traceId,
        headers: response.headers,
        body: response.body,
        details: 'Error in Postgrest response for method HEAD',
        hint: response.reasonPhrase,
      );
    }

    if (_maybeSingle &&
        error.errorCode == 'PGRST116' &&
        _zeroRows.hasMatch('${error.details}')) {
      return _decode(null, 0);
    }

    postgrestLogger.fine(
      () =>
          '${error.runtimeType} (${error.statusCode}, ${error.errorCode}) from '
          'request: ${method.value} ${_url.loggable}',
    );

    throw error;
  }

  /// A broadcast stream of the one result. The request is sent when
  /// [asStream] is called. The result is delivered to the first listener and
  /// to every other listener subscribed at that moment; a listener added
  /// after it was delivered only receives the done event.
  @override
  Stream<T> asStream() => then((value) => value).asStream().asBroadcastStream();

  @override
  Future<T> catchError(Function onError, {bool Function(Object error)? test}) {
    return then((value) => value).catchError(onError, test: test);
  }

  @override
  Future<U> then<U>(
    FutureOr<U> Function(T value) onValue, {
    Function? onError,
  }) {
    if (onError != null &&
        onError is! Function(Object, StackTrace) &&
        onError is! Function(Object)) {
      return Future.error(
        ArgumentError.value(
          onError,
          "onError",
          "Error handler must accept one Object or one Object and a StackTrace "
              "as arguments, and return a value of the returned future's type",
        ),
      );
    }

    final callerTrace = StackTrace.current;

    StackTrace enrichStack(StackTrace stackTrace) =>
        StackTrace.fromString('$stackTrace\n<async call site>\n$callerTrace');

    if (onError == null) {
      return _execute().then(
        onValue,
        onError: (Object error, StackTrace stackTrace) {
          Error.throwWithStackTrace(error, enrichStack(stackTrace));
        },
      );
    }

    return _execute().then(
      onValue,
      onError: (Object error, StackTrace stackTrace) async {
        final enrichedStack = enrichStack(stackTrace);
        final Object? result;
        if (onError is Function(Object, StackTrace)) {
          result = onError(error, enrichedStack);
        } else if (onError is Function(Object)) {
          try {
            result = onError(error);
          } catch (rethrown) {
            if (identical(rethrown, error)) {
              Error.throwWithStackTrace(rethrown, enrichedStack);
            }
            rethrow;
          }
        } else {
          throw ArgumentError.value(
            onError,
            "onError",
            "Error handler must accept one Object or one Object and a "
                "StackTrace as arguments, and return a value of the returned "
                "future's type",
          );
        }
        if (result is! FutureOr<U>) {
          throw ArgumentError(
            "The error handler of Future.then must return a value of the "
                "returned future's type",
            "onError",
          );
        }
        return result;
      },
    );
  }

  /// Completes like [Future.timeout], and also cancels the request when
  /// [timeLimit] passes, including any retry that has not been sent yet.
  ///
  /// [timeLimit] bounds the whole request, while [requestTimeout] bounds each
  /// attempt.
  @override
  Future<T> timeout(Duration timeLimit, {FutureOr<T> Function()? onTimeout}) {
    return abortableTimeout(
      timeLimit,
      onTimeout,
      abortSignal: _abortSignal,
      run: (abortSignal) =>
          _copyWith(abortSignal: abortSignal).then((value) => value),
    );
  }

  @override
  Future<T> whenComplete(FutureOr<void> Function() action) async {
    try {
      return await this;
    } finally {
      await action();
    }
  }
}

final _whitespace = RegExp(r'\s');

final _zeroRows = RegExp(r'\b0 rows\b');

/// The number of rows in a response, from the range before the `/` in its
/// [contentRange], or from [body] when there is no such range. A function
/// returning an array is one row whose body is a JSON array.
int _rowCount(String? contentRange, Object? body) {
  final range = contentRange?.split('/').first;
  if (range == '*') return 0;
  final bounds = range?.split('-');
  if (bounds != null && bounds.length == 2) {
    final first = int.tryParse(bounds.first);
    final last = int.tryParse(bounds.last);
    if (first != null && last != null) return last - first + 1;
  }
  return body is List ? body.length : 1;
}

/// [columns] without the whitespace outside double quotes. Inside quotes a
/// backslash escapes the next character, as PostgREST reads it.
String _removeUnquotedWhitespace(String columns) {
  final cleaned = StringBuffer();
  var quoted = false;
  var escaped = false;
  for (final character in columns.split('')) {
    if (escaped) {
      escaped = false;
    } else if (quoted && character == r'\') {
      escaped = true;
    } else if (character == '"') {
      quoted = !quoted;
    } else if (!quoted && _whitespace.hasMatch(character)) {
      continue;
    }
    cleaned.write(character);
  }
  return cleaned.toString();
}
