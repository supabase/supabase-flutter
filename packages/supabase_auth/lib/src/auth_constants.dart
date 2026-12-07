import 'package:supabase_auth/src/version.dart';
import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';

@internal
class AuthConstants {
  static const String defaultAuthUrl = 'http://localhost:9999';
  static final Map<String, String> defaultHeaders = {
    HttpHeader.clientInfo: buildClientInfoHeader('gotrue-dart', version),
  };

  /// The prefix code verifiers were stored under before they were keyed by
  /// `AuthClient.storageKey`. Still read so a flow started before the change
  /// can complete.
  static const String legacyStorageKey = 'supabase.auth.token';

  /// The key supabase_flutter v2 exported as `supabasePersistSessionKey`, for
  /// apps that kept the session in their own storage. A session found under
  /// it is moved to `AuthClient.storageKey` when it is restored.
  static const String legacySessionStorageKey = 'SUPABASE_PERSIST_SESSION_KEY';

  /// Maximum number of PKCE code verifiers kept in storage at once. Starting
  /// another flow beyond this evicts the oldest pending verifier.
  static const int pkceMaxConcurrentFlows = 5;

  /// How long after it started a pending PKCE flow can still be completed.
  static const pkceFlowLifetime = Duration(hours: 1);

  /// The margin to use when checking if a token is expired.
  static const expiryMargin = Duration(seconds: 30);

  /// How far the `exp` claim of an access token may lie before the expiry
  /// computed from the time the session was received, and still be taken as
  /// the expiry. A larger difference is the device clock differing from the
  /// server's.
  static const clockSkewTolerance = Duration(seconds: 60);

  /// Current session will be checked for refresh at this interval.
  static const autoRefreshTickDuration = Duration(seconds: 10);

  /// How long a local sign out waits for the session to be revoked on the
  /// server.
  static const signOutRevokeTimeout = Duration(seconds: 10);

  /// A token refresh will be attempted this many ticks before the current
  /// session expires.
  static const autoRefreshTickThreshold = 3;

  /// The name of the header that contains API version.
  static const apiVersionHeaderName = 'x-supabase-api-version';

  /// The API version this client speaks, sent on every request.
  static const apiVersion = '2024-01-01';

  /// The TTL for the JWKS cache.
  static const jwksTtl = Duration(minutes: 10);

  /// The wait before the JWKS is fetched again after a fetch forced by an
  /// unknown key ID did not resolve it. It doubles with every further failure.
  static const jwksMinRefetchBackoff = Duration(seconds: 1);

  /// The longest wait between JWKS fetches forced by an unknown key ID.
  static const jwksMaxRefetchBackoff = Duration(seconds: 16);

  /// How far ahead of the local clock a locally verified JWT's `nbf` claim may
  /// be, so a device clock that runs behind Auth's still accepts a new token.
  static const jwtNotBeforeLeeway = Duration(seconds: 60);
}
