import 'package:supabase_flutter/supabase_flutter.dart';

/// Configuration for the auth client used by `Supabase.instance.client.auth`,
/// extending [AuthClientOptions] with deep link handling.
///
/// The session is persisted by default, to shared preferences unless another
/// [asyncStorage] is passed.
class FlutterAuthClientOptions extends AuthClientOptions {
  const FlutterAuthClientOptions({
    super.authFlowType,
    super.autoRefreshToken,
    super.asyncStorage,
    super.persistSession = true,
    super.storageKey,
    super.appendPkceFlowIdToRedirects,
    super.acceptImplicitTokens,
    super.retryOptions,
    super.requestTimeout,
    this.detectSessionInUri = true,
    this.detectSessionInUriPredicate,
    this.oauthLauncher = const UrlLauncherOAuthLauncher(),
  });

  /// Launches the URL used to complete an OAuth, SSO, or identity-linking
  /// flow.
  ///
  /// Defaults to [UrlLauncherOAuthLauncher], which opens a browser via
  /// `url_launcher`. Provide a different [OAuthLauncher] to change how the
  /// flow is presented, for example the one shipped by the
  /// `supabase_flutter_web_auth` package.
  final OAuthLauncher oauthLauncher;

  /// If true, the client listens for deep links, and on the web reads the URL
  /// of the page, and passes every auth redirect to
  /// [AuthClient.getSessionFromUrl].
  ///
  /// A failure is reported on [AuthClient.onAuthStateChange]. A link with an
  /// `access_token` fails unless [acceptImplicitTokens] is on.
  final bool detectSessionInUri;

  /// An optional predicate that decides whether an incoming deep link is an
  /// auth redirect.
  ///
  /// When null, a link is an auth redirect when its query or fragment holds
  /// `error`, `error_code`, `error_description`, `message`, `code`,
  /// `access_token`, or the `sb` marker the auth server adds to its
  /// redirects. Provide a predicate when your app uses those parameters for
  /// links of its own, such as `myapp://invite?code=X`, for example by
  /// matching the path of your redirect URL.
  final bool Function(Uri uri)? detectSessionInUriPredicate;

  @override
  FlutterAuthClientOptions copyWith({
    AuthFlowType? authFlowType,
    bool? autoRefreshToken,
    AuthAsyncStorage? asyncStorage,
    bool? persistSession,
    String? storageKey,
    bool? appendPkceFlowIdToRedirects,
    bool? acceptImplicitTokens,
    SupabaseRetryOptions? retryOptions,
    Duration? requestTimeout,
    bool? detectSessionInUri,
    bool Function(Uri uri)? detectSessionInUriPredicate,
    OAuthLauncher? oauthLauncher,
  }) {
    return FlutterAuthClientOptions(
      authFlowType: authFlowType ?? this.authFlowType,
      autoRefreshToken: autoRefreshToken ?? this.autoRefreshToken,
      asyncStorage: asyncStorage ?? this.asyncStorage,
      persistSession: persistSession ?? this.persistSession,
      storageKey: storageKey ?? this.storageKey,
      appendPkceFlowIdToRedirects:
          appendPkceFlowIdToRedirects ?? this.appendPkceFlowIdToRedirects,
      acceptImplicitTokens: acceptImplicitTokens ?? this.acceptImplicitTokens,
      retryOptions: retryOptions ?? this.retryOptions,
      requestTimeout: requestTimeout ?? this.requestTimeout,
      detectSessionInUri: detectSessionInUri ?? this.detectSessionInUri,
      detectSessionInUriPredicate:
          detectSessionInUriPredicate ?? this.detectSessionInUriPredicate,
      oauthLauncher: oauthLauncher ?? this.oauthLauncher,
    );
  }
}
