import 'dart:convert';

import 'package:http/http.dart';
import 'package:supabase_common/src/http_header.dart';

/// Sending a request over a caller-provided transport.
extension SendWith on BaseRequest {
  /// Sends this request over [httpClient], or over a one-off [Client] when
  /// [httpClient] is `null`.
  ///
  /// Every Supabase client takes an optional [Client] so callers can plug in
  /// their own transport, and falls back to the default one otherwise.
  ///
  /// A response that a custom [Client] returns without its request gets this
  /// request, so its headers, such as the `traceparent`, can still be read.
  Future<StreamedResponse> sendWith(Client? httpClient) async {
    final response = await (httpClient?.send(this) ?? send());
    if (response.request != null) {
      return response;
    }
    return StreamedResponse(
      response.stream,
      response.statusCode,
      contentLength: response.contentLength,
      request: this,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }
}

/// Reading, merging and logging a map of HTTP headers.
///
/// [BaseRequest.headers] already compares its keys case insensitively, so
/// [header], [mediaType] and [withDefaults] are only needed for plain maps,
/// such as [BaseResponse.headers] and the headers a caller passes to a
/// client.
extension HeaderMap on Map<String, String> {
  /// The value of the [name] header, matched case insensitively.
  ///
  /// HTTP header names are case insensitive, and while the `package:http`
  /// clients lowercase the names of the headers they receive, a client written
  /// against [BaseClient] can hand back any casing.
  String? header(String name) {
    final lowerCaseName = name.toLowerCase();
    for (final MapEntry(:key, :value) in entries) {
      if (key.toLowerCase() == lowerCaseName) {
        return value;
      }
    }
    return null;
  }

  /// These headers on top of [defaults], leaving out every default that one
  /// of these headers already sets in another casing.
  Map<String, String> withDefaults(Map<String, String> defaults) => {
    for (final MapEntry(:key, :value) in defaults.entries)
      if (header(key) == null) key: value,
    ...this,
  };

  /// The media type, lowercased and without any parameters, so
  /// `Content-Type: application/json; charset=utf-8` becomes
  /// `application/json`.
  ///
  /// Returns `null` when there is no content type.
  ///
  /// `MediaType.parse` from `package:http_parser` is not used because it throws
  /// on a malformed value, and a proxy or gateway in front of a service can
  /// answer with anything at all.
  String? get mediaType =>
      header(HttpHeader.contentType)?.split(';').first.trim().toLowerCase();

  /// The identifier the gateway assigned to the request.
  ///
  /// The Supabase gateway sends it as `sb-request-id`. `x-request-id` is the
  /// fallback for a self-hosted stack behind a reverse proxy that assigns its
  /// own. Returns `null` when the response carries neither.
  String? get requestId => header('sb-request-id') ?? header('x-request-id');

  /// The trace id of the `traceparent` header, the W3C trace context a
  /// request was sent with.
  ///
  /// Returns `null` when there is no `traceparent` or its trace id field is
  /// not 32 hexadecimal digits.
  String? get traceId {
    final parts = header('traceparent')?.split('-');
    if (parts == null || parts.length < 4) {
      return null;
    }
    final id = parts[1];
    return _traceIdPattern.hasMatch(id) ? id : null;
  }
}

final _traceIdPattern = RegExp(r'^[0-9a-f]{32}$');

/// Decodes [body] as a JSON object, or returns `null` when it is empty, is not
/// valid JSON, or is valid JSON that is not an object.
///
/// Error responses are the main use: a service is expected to describe the
/// failure in a JSON object, but a proxy or gateway in front of it can return
/// anything at all, so decoding must not throw.
Map<String, dynamic>? tryDecodeJsonObject(String body) {
  try {
    final decoded = json.decode(body);
    return decoded is Map<String, dynamic> ? decoded : null;
  } on FormatException {
    return null;
  }
}
