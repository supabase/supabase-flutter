import 'package:supabase_auth/src/constants.dart';
import 'package:supabase_auth/src/types/error_code.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_common/supabase_common.dart';

/// Thrown when an auth operation fails.
///
/// A plain [AuthException] is a failure the client raised on its own, such as a
/// missing session. A failure the auth service reported is an
/// [AuthApiException].
///
/// Find the full list of error codes in our documentation.
/// https://supabase.com/docs/guides/auth/debugging/error-codes
class AuthException extends SupabaseException {
  const AuthException(
    super.message, {
    super.errorCode,
    super.requestId,
    super.traceId,
  });

  @override
  String get exceptionName => 'AuthException';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is AuthException &&
        other.runtimeType == runtimeType &&
        other.message == message &&
        other.errorCode == errorCode &&
        other.requestId == requestId &&
        other.traceId == traceId;
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, message, errorCode, requestId, traceId);
}

/// Thrown when a PKCE flow deep link is missing the `code` query parameter
/// needed to exchange it for a session.
class AuthPKCEGrantCodeExchangeException extends AuthException {
  const AuthPKCEGrantCodeExchangeException(super.message);

  @override
  String get exceptionName => 'AuthPKCEGrantCodeExchangeException';
}

/// Thrown when required session data is unavailable, such as when no session
/// is active, a required access or refresh token is empty, or a response that
/// should have issued a session came without one.
class AuthSessionMissingException extends AuthException {
  AuthSessionMissingException({
    String? message,
    super.requestId,
    super.traceId,
  }) : super(
         message ?? 'Auth session missing!',
         errorCode: ErrorCode.sessionMissing.code,
       );

  @override
  String get exceptionName => 'AuthSessionMissingException';
}

/// Thrown by `AuthClient.signOut` with [SignOutScope.global] or
/// [SignOutScope.others] when the server rejected the refresh token needed to
/// revoke the sessions.
///
/// This device is signed out, the other sessions were not revoked. Sign in
/// again to revoke them.
class AuthSessionsNotRevokedException extends AuthException {
  AuthSessionsNotRevokedException({required this.scope, required this.cause})
    : super(
        'Signed out on this device, but the other sessions were not revoked '
        'because the refresh token was rejected. Sign in again to revoke '
        'them.',
        errorCode: cause.errorCode,
        requestId: cause.requestId,
        traceId: cause.traceId,
      );

  /// The scope the sign out was asked for.
  final SignOutScope scope;

  /// The error the server rejected the refresh token with.
  final AuthException cause;

  @override
  String get exceptionName => 'AuthSessionsNotRevokedException';

  @override
  bool operator ==(Object other) =>
      other is AuthSessionsNotRevokedException &&
      super == other &&
      other.scope == scope &&
      other.cause == cause;

  @override
  int get hashCode => Object.hash(super.hashCode, scope, cause);

  @override
  String toString() =>
      '$exceptionName(message: $message, errorCode: $errorCode, '
      'requestId: $requestId, traceId: $traceId, scope: ${scope.name}, '
      'cause: $cause)';
}

/// Thrown when an auth request failed in a way that is worth retrying.
///
/// A request that never reached the service is an
/// [AuthRetryableFetchException], and a 5xx the service answered is an
/// [AuthRetryableApiException]. Catch this type to cover both.
abstract class AuthRetryableException extends AuthException {
  const AuthRetryableException({
    required String message,
    super.requestId,
    super.traceId,
  }) : super(message);
}

/// Thrown when a request never reached the auth service, for example on a
/// network failure, or when its response could not be decoded, as when a
/// proxy answers in the service's place.
class AuthRetryableFetchException extends AuthRetryableException
    with SupabaseTransportException {
  AuthRetryableFetchException({
    super.message = 'AuthRetryableFetchException',
    super.requestId,
    super.traceId,
    this.cause,
  });

  @override
  final Object? cause;

  @override
  String get exceptionName => 'AuthRetryableFetchException';
}

/// Thrown when the auth service answered with a 5xx status, which is worth
/// retrying.
class AuthRetryableApiException extends AuthRetryableException
    with SupabaseApiException {
  AuthRetryableApiException({
    required super.message,
    required this.statusCode,
    super.requestId,
    super.traceId,
    this.headers = const {},
    this.body,
  });
  @override
  final int statusCode;

  @override
  final Map<String, String> headers;

  @override
  final String? body;

  /// How long the auth service asked the client to wait before trying again,
  /// read from the `Retry-After` header of the response.
  Duration? get retryAfter => parseRetryAfter(headers);

  @override
  String get exceptionName => 'AuthRetryableApiException';

  @override
  bool operator ==(Object other) =>
      other is AuthRetryableApiException &&
      super == other &&
      other.statusCode == statusCode;

  @override
  int get hashCode => Object.hash(super.hashCode, statusCode);
}

/// Thrown when the auth service answered with an error.
class AuthApiException extends AuthException with SupabaseApiException {
  const AuthApiException(
    super.message, {
    required this.statusCode,
    super.errorCode,
    super.requestId,
    super.traceId,
    this.headers = const {},
    this.body,
  });
  @override
  final int statusCode;

  @override
  final Map<String, String> headers;

  @override
  final String? body;

  @override
  String get exceptionName => 'AuthApiException';

  @override
  bool operator ==(Object other) =>
      other is AuthApiException &&
      super == other &&
      other.statusCode == statusCode;

  @override
  int get hashCode => Object.hash(super.hashCode, statusCode);
}

/// Thrown when a response could not be interpreted as an auth error, either
/// because it carried no body or because the body was not JSON.
///
/// It reports no status code of its own; read it from [originalError] when that
/// is a response.
class AuthUnknownException extends AuthException {
  AuthUnknownException({
    required String message,
    required this.originalError,
    super.requestId,
    super.traceId,
  }) : super(message);

  /// May contain a non 2xx [http.Response] object or the original thrown error.
  final Object originalError;

  @override
  String get exceptionName => 'AuthUnknownException';

  @override
  String toString() =>
      '$exceptionName(message: $message, errorCode: $errorCode, '
      'requestId: $requestId, traceId: $traceId, '
      'originalError: $originalError)';
}

/// Thrown when a password fails the project's strength requirements.
class AuthWeakPasswordException extends AuthApiException {
  AuthWeakPasswordException({
    required String message,
    required super.statusCode,
    required this.reasons,
    super.requestId,
    super.traceId,
    super.headers,
    super.body,
  }) : super(message, errorCode: ErrorCode.weakPassword.code);

  /// Why the password was rejected, for example `'characters'`.
  final List<String> reasons;

  @override
  String get exceptionName => 'AuthWeakPasswordException';

  @override
  String toString() =>
      '$exceptionName(message: $message, statusCode: $statusCode, '
      'errorCode: $errorCode, requestId: $requestId, traceId: $traceId, '
      'reasons: $reasons)';
}

/// Thrown when a JWT could not be parsed or verified, for example by
/// `AuthClient.getClaims`.
class AuthInvalidJwtException extends AuthException {
  const AuthInvalidJwtException(super.message)
    : super(errorCode: 'invalid_jwt');

  @override
  String get exceptionName => 'AuthInvalidJwtException';
}
