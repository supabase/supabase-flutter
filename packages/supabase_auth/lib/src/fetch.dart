import 'dart:convert';

import 'package:clock/clock.dart';

import 'package:supabase_auth/src/auth_constants.dart';
import 'package:supabase_auth/src/types/auth_exception.dart';
import 'package:supabase_auth/src/types/error_code.dart';
import 'package:supabase_auth/src/types/fetch_options.dart';
import 'package:http/http.dart';
import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';

@internal
class AuthFetch {
  const AuthFetch([this.httpClient, this.requestTimeout]);
  final Client? httpClient;

  /// How long a request may go without progress, `null` for no limit.
  final Duration? requestTimeout;

  String _getErrorMessage(dynamic error) {
    if (error is Map) {
      for (final key in const ['msg', 'message', 'error_description']) {
        if (error[key] case final String message) {
          return message;
        }
      }
      if (error['error'] case final Object description) {
        return description.toString();
      }
    }

    return error.toString();
  }

  List<String> _getWeakPasswordReasons(dynamic error) => switch (error) {
    {'weak_password': {'reasons': final List<dynamic> reasons}} =>
      reasons.whereType<String>().toList(),
    _ => [],
  };

  String? _getErrorCode(dynamic error) {
    if (error is Map) {
      final dynamic errorCode = error['code'];
      if (errorCode is String) {
        return errorCode;
      }
    }
    return null;
  }

  /// Message to use when a response body carries no usable error description.
  ///
  /// Falls back to the reason phrase, which HTTP/2 responses don't have, and
  /// then to a message synthesized from the status code.
  String _getStatusMessage(Response response) {
    final reasonPhrase = response.reasonPhrase;
    if (reasonPhrase != null && reasonPhrase.isNotEmpty) {
      return reasonPhrase;
    }
    return 'HTTP ${response.statusCode}';
  }

  AuthException _handleError(Response response, {String? traceId}) {
    final requestId = response.headers.requestId;

    // If the status is 500 or above, it's likely a server error,
    // and can be retried.
    final isRetryable = response.statusCode >= 500;

    final dynamic data;

    // Catch this case as trying to decode it will throw a misleading
    // [FormatException]
    if (response.body.isEmpty) {
      if (isRetryable) {
        throw AuthRetryableApiException(
          message: _getStatusMessage(response),
          statusCode: response.statusCode,
          requestId: requestId,
          traceId: traceId,
          headers: response.headers,
          body: response.body,
        );
      }
      throw AuthUnknownException(
        message:
            'Received an empty response with status code '
            '${response.statusCode}',
        originalError: response,
        requestId: requestId,
        traceId: traceId,
      );
    }
    try {
      data = jsonDecode(response.body);
    } catch (error) {
      if (isRetryable) {
        throw AuthRetryableApiException(
          message: _getStatusMessage(response),
          statusCode: response.statusCode,
          requestId: requestId,
          traceId: traceId,
          headers: response.headers,
          body: response.body,
        );
      }
      throw AuthUnknownException(
        message: 'Failed to decode error response',
        originalError: error,
        requestId: requestId,
        traceId: traceId,
      );
    }

    if (isRetryable) {
      throw AuthRetryableApiException(
        message: _getErrorMessage(data),
        statusCode: response.statusCode,
        requestId: requestId,
        traceId: traceId,
        headers: response.headers,
        body: response.body,
      );
    }

    final errorCode = _getErrorCode(data);

    if (errorCode == ErrorCode.weakPassword.code) {
      throw AuthWeakPasswordException(
        message: _getErrorMessage(data),
        statusCode: response.statusCode,
        reasons: _getWeakPasswordReasons(data),
        requestId: requestId,
        traceId: traceId,
        headers: response.headers,
        body: response.body,
      );
    }

    throw AuthApiException(
      _getErrorMessage(data),
      statusCode: response.statusCode,
      errorCode: errorCode,
      requestId: requestId,
      traceId: traceId,
      headers: response.headers,
      body: response.body,
    );
  }

  Future<dynamic> request(
    String url,
    HttpMethod method, {
    AuthRequestOptions? options,
  }) async {
    final result = await requestWithResponse(url, method, options: options);
    return result.body;
  }

  /// Performs the request and returns the body, which must be a JSON object.
  ///
  /// Throws a [FormatException] for any other body.
  Future<Map<String, dynamic>> requestObject(
    String url,
    HttpMethod method, {
    AuthRequestOptions? options,
  }) async {
    final body = await request(url, method, options: options);
    return jsonObject(body, description: 'the response body');
  }

  /// Performs the request and returns the resolved [body] alongside the raw
  /// [response], for callers that need to read response headers, and the
  /// time the request was sent as `sentAt`.
  ///
  /// Use [request] unless you need the headers.
  @internal
  Future<({dynamic body, Response response, DateTime sentAt})>
  requestWithResponse(
    String url,
    HttpMethod method, {
    AuthRequestOptions? options,
  }) async {
    // Copy the maps before mutating them. Callers pass the client's shared
    // header/query maps by reference, so writing `Authorization`, the API
    // version or `redirect_to` directly would leak into every later request.
    final headers = {...?options?.headers};

    // Pin the API version rather than letting a caller override it. This client
    // only understands the error shape of [AuthConstants.apiVersion], so
    // asking the server for an older one would produce responses it cannot
    // parse.
    headers[AuthConstants.apiVersionHeaderName] = AuthConstants.apiVersion;

    if (options?.jwt != null) {
      headers[HttpHeader.authorization] = 'Bearer ${options!.jwt}';
    }

    final queryParameters = {...?options?.query};
    if (options?.redirectTo != null) {
      queryParameters['redirect_to'] = options!.redirectTo!;
    }
    Uri uri = Uri.parse(url);
    uri = uri.replace(
      queryParameters: {...uri.queryParameters, ...queryParameters},
    );

    final sentAt = clock.now();
    final response = await _handleRequest(
      method: method,
      uri: uri,
      options: options,
      headers: headers,
    );

    return (
      body: _resolveBody(response, options),
      response: response,
      sentAt: sentAt,
    );
  }

  dynamic _resolveBody(Response response, AuthRequestOptions? options) {
    if (options?.noResolveJson == true) {
      return response.body;
    }

    try {
      final bodyString = utf8.decode(response.bodyBytes);
      if (bodyString.isEmpty) {
        return <String, dynamic>{};
      }
      return json.decode(bodyString);
    } catch (error) {
      throw AuthRetryableFetchException(
        message: error.toString(),
        requestId: response.headers.requestId,
        traceId: response.request?.headers.traceId,
        cause: error,
      );
    }
  }

  Future<Response> _handleRequest({
    required HttpMethod method,
    required Uri uri,
    required AuthRequestOptions? options,
    required Map<String, String> headers,
  }) async {
    final idleTimeout = IdleTimeout(requestTimeout);
    final request = idleTimeout.request(method.value, uri)
      ..headers.addAll(headers);
    if (method != HttpMethod.get && method != HttpMethod.head) {
      request
        ..headers[HttpHeader.contentType] = HttpMediaType.json.value
        ..body = json.encode(options?.body ?? {});
    }
    Response response;
    try {
      response = await Response.fromStream(
        await idleTimeout.send(request, httpClient),
      );
    } catch (error) {
      // fetch failed, likely due to a network or CORS error, or it timed out
      throw AuthRetryableFetchException(
        message: loggableErrorText(error),
        traceId: request.headers.traceId,
        cause: error,
      );
    }

    if (!isSuccessStatusCode(response.statusCode)) {
      throw _handleError(response, traceId: request.headers.traceId);
    }

    return response;
  }
}
