import 'package:meta/meta.dart';
import 'package:supabase_common/src/redaction.dart';

/// Base class for the exceptions thrown by the Supabase client packages.
///
/// A plain [SupabaseException] is a failure the client raised on its own,
/// without or before a request, such as a missing session or an unparsable
/// JWT. A failure a service reported is a [SupabaseApiException], and a
/// request that never received a response is a [SupabaseTransportException].
///
/// The auth, postgrest, storage, functions, realtime and iceberg exceptions
/// all extend this:
///
/// ```dart
/// try {
///   await supabase.from('countries').select();
/// } on SupabaseException catch (error) {
///   print(error.message);
/// }
/// ```
abstract class SupabaseException implements Exception {
  const SupabaseException(
    this.message, {
    this.errorCode,
    this.requestId,
    this.traceId,
  });

  /// Human readable error message associated with the error.
  final String message;

  /// Identifier for the error, for example `weak_password` (auth), `PGRST116`
  /// (postgrest) or `NoSuchKey` (storage).
  ///
  /// `null` when neither the service nor the client named the failure.
  final String? errorCode;

  /// The identifier the Supabase gateway assigned to the request, read from
  /// the `sb-request-id` response header.
  ///
  /// Quote it in a support thread or paste it into the log explorer of the
  /// dashboard to find the server side logs of the failed request.
  ///
  /// `null` when no response was received, or when the response carried no
  /// request id, as one from a self-hosted stack without a gateway does.
  final String? requestId;

  /// The trace id of the W3C `traceparent` the request was sent with.
  ///
  /// It is the trace id of the active trace the `traceContextProvider`
  /// returned, or of the one the client originated when there was none, and
  /// finds the request in the logs of your project and in your own traces.
  ///
  /// `null` when the request was sent without a `traceparent`, or when the
  /// failure was raised before a request was sent.
  final String? traceId;

  /// The class name [toString] starts with.
  ///
  /// Release web builds minify [runtimeType], so every exception of the
  /// Supabase packages returns its name as a literal.
  @protected
  String get exceptionName => '$runtimeType';

  @override
  String toString() =>
      '$exceptionName(message: $message, errorCode: $errorCode, '
      'requestId: $requestId, traceId: $traceId)';
}

/// Mixed into the exceptions that report a response from a Supabase service.
///
/// Catch it to handle a failure any service answered with:
///
/// ```dart
/// try {
///   await supabase.from('countries').select();
/// } on SupabaseApiException catch (error) {
///   print('${error.statusCode}: ${error.message}');
/// }
/// ```
mixin SupabaseApiException on SupabaseException {
  /// HTTP status code of the response that caused the error.
  int get statusCode;

  /// The headers of the response that caused the error.
  ///
  /// Empty when the exception was built without a response, as a test or a
  /// client-side check does.
  Map<String, String> get headers;

  /// The body of the response that caused the error, as text.
  ///
  /// `null` when the exception was built without a response. The body is kept
  /// as the service sent it, so a decoded form of it, where the exception
  /// offers one, is found in a field of its own.
  String? get body;

  @override
  String toString() =>
      '$exceptionName(message: $message, statusCode: $statusCode, '
      'errorCode: $errorCode, requestId: $requestId, traceId: $traceId)';
}

/// Mixed into the exceptions thrown when a request never received a response,
/// because the connection failed or the request timed out.
///
/// The request may still have reached the service, so the outcome of an
/// operation that is not idempotent is unknown. Catch it to handle an offline
/// client for every service at once:
///
/// ```dart
/// try {
///   await supabase.from('countries').select();
/// } on SupabaseTransportException catch (error) {
///   print('No response: ${error.cause}');
/// }
/// ```
mixin SupabaseTransportException on SupabaseException {
  /// The error that failed the request, such as a `ClientException` from the
  /// HTTP client or a `TimeoutException`.
  ///
  /// Its own text can quote the request URL with its query, which [message]
  /// and [toString] leave out.
  ///
  /// `null` when the exception was built without one.
  Object? get cause;

  @override
  String toString() =>
      '$exceptionName(message: $message, errorCode: $errorCode, '
      'requestId: $requestId, traceId: $traceId, '
      'cause: ${loggableErrorText(cause)})';
}

/// Thrown when the `accessToken` callback a client was created with fails.
///
/// The request is not sent and not retried. An exception the callback throws
/// that is already a [SupabaseException], such as an `AuthException` from a
/// failed session refresh, is thrown as is instead.
///
/// ```dart
/// try {
///   await supabase.from('countries').select();
/// } on AccessTokenException catch (error) {
///   print('Could not get a token: ${error.cause}');
/// }
/// ```
class AccessTokenException extends SupabaseException {
  AccessTokenException(this.cause)
    : super(
        'Failed to resolve the access token: ${loggableErrorText(cause)}',
      );

  /// The error the `accessToken` callback threw.
  final Object cause;

  @override
  String get exceptionName => 'AccessTokenException';

  @override
  String toString() =>
      '$exceptionName(message: $message, errorCode: $errorCode, '
      'requestId: $requestId, cause: ${loggableErrorText(cause)})';
}
