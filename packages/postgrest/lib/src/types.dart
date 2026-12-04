import 'dart:convert';

import 'package:supabase_common/supabase_common.dart';

/// HTTP request or response headers.
typedef Headers = Map<String, String>;

/// Converts a decoded response body to the value a query resolves to.
typedef PostgrestConverter<S, T> = S Function(T data);

/// A list of rows, as decoded from a JSON array response body.
typedef PostgrestList = List<PostgrestMap>;

/// A single row, as decoded from a JSON object response body.
typedef PostgrestMap = Map<String, dynamic>;

/// A [PostgrestResponse] whose data is a [PostgrestList].
typedef PostgrestListResponse = PostgrestResponse<PostgrestList>;

/// A [PostgrestResponse] whose data is a [PostgrestMap].
typedef PostgrestMapResponse = PostgrestResponse<PostgrestMap>;

/// Thrown when a PostgREST request fails.
///
/// A plain [PostgrestException] is a failure the client raised on its own. A
/// failure PostgREST reported is a [PostgrestApiException], and a request
/// that never received a response is a [PostgrestTransportException].
class PostgrestException extends SupabaseException {
  const PostgrestException(
    super.message, {
    super.errorCode,
    super.requestId,
    super.traceId,
  });

  @override
  String get exceptionName => 'PostgrestException';
}

/// Thrown when a request never received a response from PostgREST, because
/// the connection failed or the request timed out.
///
/// A client with retries enabled throws this only once every attempt has
/// failed. A request aborted through its abort signal is not wrapped and
/// surfaces as a `RequestAbortedException`.
class PostgrestTransportException extends PostgrestException
    with SupabaseTransportException {
  const PostgrestTransportException(super.message, {super.traceId, this.cause});

  @override
  final Object? cause;

  @override
  String get exceptionName => 'PostgrestTransportException';
}

/// Thrown when PostgREST answered with an error.
///
/// [errorCode] holds the code reported by PostgREST or PostgreSQL, for example
/// `PGRST116` or the SQLSTATE `23505`. It is unrelated to [statusCode], which
/// is the HTTP status of the response.
class PostgrestApiException extends PostgrestException
    with SupabaseApiException {
  const PostgrestApiException({
    required String message,
    required this.statusCode,
    super.errorCode,
    super.requestId,
    super.traceId,
    this.headers = const {},
    this.body,
    this.details,
    this.hint,
  }) : super(message);

  /// Builds an exception from an error response body.
  ///
  /// A JSON object is no guarantee that its fields carry the types PostgREST
  /// documents, since a proxy or gateway in front of it can answer with a shape
  /// of its own, so every field is read defensively. [message] is used when the
  /// body reports none.
  factory PostgrestApiException.fromJson(
    Map<String, dynamic> json, {
    required int statusCode,
    String? message,
    Object? details,
    String? requestId,
    String? traceId,
    Map<String, String> headers = const {},
    String? body,
  }) {
    final reportedMessage = json['message'];
    return PostgrestApiException(
      message: reportedMessage is String
          ? reportedMessage
          : (message ?? json.toString()),
      statusCode: statusCode,
      errorCode: json['code']?.toString(),
      requestId: requestId,
      traceId: traceId,
      headers: headers,
      body: body,
      details: json['details'] ?? details,
      hint: json['hint']?.toString(),
    );
  }
  @override
  final int statusCode;

  @override
  final Map<String, String> headers;

  @override
  final String? body;

  /// Additional details PostgREST or PostgreSQL reported about the error.
  final Object? details;

  /// A hint for resolving the error, if PostgREST or PostgreSQL reported one.
  final String? hint;

  /// A JSON encodable map of this exception.
  ///
  /// The error body fields use the keys [PostgrestApiException.fromJson]
  /// reads, so passing the map back with the response context rebuilds the
  /// exception. A value in [details] that is not JSON is written as text, and
  /// credential headers such as `set-cookie` are written as `<redacted>`.
  Map<String, dynamic> toJson() => {
    'message': message,
    'code': errorCode,
    'details': jsonDecode(jsonEncode(details, toEncodable: loggableErrorText)),
    'hint': hint,
    'statusCode': statusCode,
    'requestId': requestId,
    'traceId': traceId,
    'headers': headers.redacted,
    'body': body,
  };

  Object? get _loggableDetails => switch (details) {
    null || String() || num() || bool() || List() || Map() => details,
    final other => loggableErrorText(other),
  };

  @override
  String get exceptionName => 'PostgrestApiException';

  @override
  String toString() {
    return '$exceptionName(message: $message, statusCode: $statusCode, '
        'errorCode: $errorCode, requestId: $requestId, traceId: $traceId, '
        'details: $_loggableDetails, hint: $hint)';
  }
}

/// A Postgrest response
class PostgrestResponse<T> {
  factory PostgrestResponse.fromJson(Map<String, dynamic> json) {
    final countValue = json['count'];
    if (countValue is! num) {
      throw FormatException(
        'Expected count to be a number, got ${countValue.runtimeType}',
        json.toString(),
      );
    }
    return PostgrestResponse<T>(
      data: json['data'] as T,
      count: countValue.toInt(),
    );
  }
  const PostgrestResponse({
    required this.data,
    required this.count,
  });

  /// The decoded response body.
  final T data;

  /// The total row count reported by PostgREST.
  final int count;

  Map<String, dynamic> toJson() => {
    'data': data,
    'count': count,
  };

  @override
  String toString() {
    return 'PostgrestResponse(data: $data, count: $count)';
  }
}

/// Returns count as part of the response when specified.
enum CountOption {
  /// Exact but slow count algorithm. Performs a `COUNT(*)` under the hood.
  exact,

  /// Approximated but fast count algorithm. Uses the Postgres statistics under
  /// the hood.
  planned,

  /// Uses exact count for low numbers and planned count for high numbers.
  estimated,
}

/// The format of the plan returned by `PostgrestTransformBuilder.explain`.
enum ExplainFormat {
  /// PostgreSQL's default, human-readable plan format.
  text,

  /// A machine-readable plan format.
  json,
}

/// The type of tsquery conversion to use on [query].
enum TextSearchType {
  /// Uses PostgreSQL's plainto_tsquery function.
  plain,

  /// Uses PostgreSQL's phraseto_tsquery function.
  phrase,

  /// Uses PostgreSQL's websearch_to_tsquery function. This function will never
  /// raise syntax errors, which makes it possible to use raw user-supplied
  /// input for search, and can be used with advanced operators.
  websearch,
}
