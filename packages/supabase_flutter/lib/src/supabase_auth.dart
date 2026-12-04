import 'dart:async';
import 'dart:convert';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/src/logger.dart';
import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'clear_auth_url_parameters_stub.dart'
    if (dart.library.js_interop) 'clear_auth_url_parameters_web.dart';

/// Integrates Supabase Auth with the Flutter application lifecycle.
///
/// [SupabaseAuth] acts as the bridge between the Flutter widget tree and the
/// underlying [AuthClient]. It is an internal singleton managed by [Supabase]
/// and should not be instantiated directly by application code — use
/// `Supabase.instance.client.auth` for auth operations.
///
/// **Responsibilities:**
/// - Subscribes to deep links right away, but holds them back until the
///   [AuthClient] has restored the persisted session, so a link cannot be
///   exchanged over a session that is still being read.
/// - Observes deep links (universal links / custom URL schemes) and exchanges
///   auth codes or tokens found in those links for a valid session, supporting
///   both PKCE and Implicit OAuth flows.
/// - Forwards Flutter `AppLifecycleState` changes (via
///   `WidgetsBindingObserver`) to the auth client so that token refresh
///   resumes correctly after the app
///   returns to the foreground.
///
/// **Key collaborators:**
/// - [AuthClient] (`Supabase.instance.client.auth`) — the underlying auth
///   client that [SupabaseAuth] coordinates with.
/// - `AppLinks` — provides the incoming deep link stream and the initial link
///   that launched the app.
///
/// **Lifecycle:**
/// 1. Created lazily when [Supabase.initialize] runs.
/// 2. [initialize] registers the deep link observer, waits for the persisted
///    session to be restored, adds this instance as a
///    `WidgetsBindingObserver`, and schedules the exchange of the link the
///    app was launched with.
/// 3. [dispose] cancels all subscriptions, removes the binding observer, and
///    stops deep link monitoring.
///
/// **Platform notes:**
/// - On web (`kIsWeb`), the continuous deep link stream is not listened to;
///   only the URL the app was loaded with is inspected once at startup,
///   since browser navigation triggers a full page load rather than a
///   stream event.
/// - On every platform the link the app was launched with is exchanged
///   right after [Supabase.initialize] completes.
@internal
class SupabaseAuth with WidgetsBindingObserver {
  static WidgetsBinding get _widgetsBindingInstance => WidgetsBinding.instance;

  /// Whether to automatically refresh the token
  late bool _autoRefreshToken;

  late AuthFlowType _authFlowType;

  /// Optional custom predicate to decide whether a deep link is an auth
  /// callback. When null, [_defaultIsAuthCallbackDeeplink] is used.
  bool Function(Uri uri)? _detectSessionInUriPredicate;

  /// **ATTENTION**: `getInitialLink`/`getInitialUri` should be handled
  /// ONLY ONCE in your app's lifetime, since it is not meant to change
  /// throughout your app's life.
  static bool _initialDeeplinkIsHandled = false;

  StreamSubscription<Uri?>? _deeplinkSubscription;

  final _appLinks = AppLinks();

  /// Set by [dispose] so that a lifecycle callback that is delivered after
  /// teardown does not touch the disposed [Supabase] instance.
  bool _isDisposed = false;

  /// Links received before the persisted session is restored, held back so
  /// that none of them is exchanged over a session that is still being read.
  /// Null once they have been handled.
  List<Uri>? _pendingDeeplinks;

  /// The link the app was launched with, once it has been exchanged. The
  /// link stream delivers it as well when this is its first listener, right
  /// after the subscription and so before the session is restored, so the
  /// first matching link held back is dropped instead of being exchanged
  /// twice.
  Uri? _exchangedInitialDeeplink;

  /// - Subscribes to incoming deep links, holding them back until the
  ///   persisted session is restored
  /// - Waits for the auth client to restore the persisted session
  /// - Schedules the exchange of the link the app was launched with and of
  ///   any link received in the meantime
  Future<void> initialize({
    required FlutterAuthClientOptions options,
  }) async {
    _autoRefreshToken = options.autoRefreshToken;
    _authFlowType = options.authFlowType;
    _detectSessionInUriPredicate = options.detectSessionInUriPredicate;

    if (options.detectSessionInUri) {
      _handleIncomingLinks();
    }

    await Supabase.instance.client.auth.initialized;
    if (_isDisposed) return;
    _widgetsBindingInstance.addObserver(this);

    if (options.detectSessionInUri) {
      // Exchanged after [Supabase.initialize] completes, so that a listener
      // subscribing to `onAuthStateChange` right after it gets the outcome.
      unawaited(Future(_handleLaunchDeeplinks));
    }
  }

  Future<void> _handleLaunchDeeplinks() async {
    await _handleInitialUri();
    await _handlePendingDeeplinks();
  }

  /// Dispose the instance to free up resources
  void dispose() {
    _isDisposed = true;
    if (isRunningInFlutterTest) {
      _initialDeeplinkIsHandled = false;
    }
    _stopDeeplinkObserver();
    _widgetsBindingInstance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) {
      return;
    }

    switch (state) {
      case AppLifecycleState.resumed:
        if (_autoRefreshToken) {
          Supabase.instance.client.auth.startAutoRefresh();
        }
      case AppLifecycleState.detached:
      case AppLifecycleState.paused:
        if (kIsWeb ||
            defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS) {
          Supabase.instance.client.auth.stopAutoRefresh();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
    }
  }

  /// Decides whether an incoming deep link should be exchanged for a session.
  ///
  /// Uses the custom predicate supplied via
  /// [FlutterAuthClientOptions.detectSessionInUriPredicate] when available,
  /// otherwise falls back to [_defaultIsAuthCallbackDeeplink].
  Future<bool> _isAuthCallbackDeeplink(Uri uri) async {
    final predicate = _detectSessionInUriPredicate;
    if (predicate != null) {
      return predicate(uri);
    }
    return _defaultIsAuthCallbackDeeplink(uri);
  }

  /// Claims only the links the auth server redirects to, read from the query
  /// and the fragment:
  ///
  /// - an `access_token`, when this client uses the implicit flow
  /// - a `code`, when it carries the flow id this client appends to its
  ///   redirects or a PKCE flow of this client is waiting for its code
  /// - at least two of `error`, `error_code` and `error_description`, which
  ///   every error redirect of the auth server carries
  Future<bool> _defaultIsAuthCallbackDeeplink(Uri uri) async {
    final parameters = {
      ...uri.queryParameters,
      ...Uri.splitQueryString(uri.fragment),
    };

    if (parameters.containsKey('access_token')) {
      if (_authFlowType == AuthFlowType.implicit) return true;
      flutterLogger.info(
        'A client using the pkce flow does not accept the access_token of a '
        'deeplink',
      );
    }
    final errorParameters = [
      'error',
      'error_code',
      'error_description',
    ].where(parameters.containsKey);
    if (errorParameters.length >= 2) {
      return true;
    }
    if (!parameters.containsKey('code')) {
      return false;
    }
    if (parameters.containsKey(pkceFlowIdParam)) {
      return true;
    }
    // ignore: invalid_use_of_internal_member
    return Supabase.instance.client.auth.hasPendingPkceFlow();
  }

  /// Stop deep link observer
  ///
  /// Automatically called on dispose().
  void _stopDeeplinkObserver() {
    if (_deeplinkSubscription != null) {
      flutterLogger.fine('Stopping deeplink observer');
      unawaited(_deeplinkSubscription?.cancel());
    }
  }

  /// Handle incoming links - the ones that the app will receive from the OS
  /// while already started.
  ///
  /// `app_links` sends the link the app was launched with only to the first
  /// listener of its link stream, so this subscribes as early as possible.
  /// [_handleInitialUri] reads that link explicitly for the case where the
  /// app subscribed first.
  void _handleIncomingLinks() {
    if (!kIsWeb) {
      flutterLogger.fine('Starting deeplink observer');
      _pendingDeeplinks = [];
      // It will handle app links while the app is already started - be it in
      // the foreground or in the background.
      _deeplinkSubscription = _appLinks.uriLinkStream.listen(
        _onDeeplink,
        onError: (Object err, StackTrace stackTrace) {
          _onErrorReceivingDeeplink(err, stackTrace);
        },
      );
    }
  }

  void _onDeeplink(Uri uri) {
    final pendingDeeplinks = _pendingDeeplinks;
    if (pendingDeeplinks != null) {
      pendingDeeplinks.add(uri);
    } else {
      unawaited(_handleDeeplink(uri));
    }
  }

  /// Exchanges the links held back while the session was restored, in the
  /// order they arrived.
  Future<void> _handlePendingDeeplinks() async {
    final pendingDeeplinks = _pendingDeeplinks;
    if (pendingDeeplinks == null) return;

    while (pendingDeeplinks.isNotEmpty && !_isDisposed) {
      final uri = pendingDeeplinks.removeAt(0);
      if (uri == _exchangedInitialDeeplink) {
        _exchangedInitialDeeplink = null;
      } else {
        await _handleDeeplink(uri);
      }
    }
    _pendingDeeplinks = null;
    _exchangedInitialDeeplink = null;
  }

  /// Handle the initial Uri - the one the app was started with
  ///
  /// **ATTENTION**: `getInitialLink`/`getInitialUri` should be handled
  /// ONLY ONCE in your app's lifetime, since it is not meant to change
  /// throughout your app's life.
  ///
  /// Every exception is caught, so a failing platform call is only logged.
  Future<void> _handleInitialUri() async {
    if (_isDisposed || _initialDeeplinkIsHandled) return;
    _initialDeeplinkIsHandled = true;

    try {
      final Uri? uri = await _appLinks.getInitialLink();
      if (uri != null && !_isDisposed) {
        _exchangedInitialDeeplink = uri;
        await _handleDeeplink(uri);
      }
    } on PlatformException catch (err, stackTrace) {
      _onErrorReceivingDeeplink(err.message ?? err, stackTrace);
      // Platform messages may fail but we ignore the exception
    } on FormatException catch (err, stackTrace) {
      _onErrorReceivingDeeplink(err.message, stackTrace);
    } catch (err, stackTrace) {
      _onErrorReceivingDeeplink(err, stackTrace);
    }
  }

  /// Callback when deeplink receiving succeeds
  Future<void> _handleDeeplink(Uri uri) async {
    if (_isDisposed) return;
    try {
      if (!await _isAuthCallbackDeeplink(uri)) return;
    } on FormatException catch (error, stackTrace) {
      flutterLogger.warning(
        'Ignoring deeplink that is not valid percent-encoded UTF-8',
        error,
        stackTrace,
      );
      return;
    } catch (error, stackTrace) {
      flutterLogger.warning(
        'Ignoring deeplink that could not be checked for an auth redirect',
        error,
        stackTrace,
      );
      return;
    }
    if (_isDisposed) return;

    flutterLogger.finest(() => 'handle deeplink uri: ${uri.loggable}');
    flutterLogger.fine('handle deeplink uri');

    try {
      await Supabase.instance.client.auth.getSessionFromUrl(uri);
    } on AuthException catch (error, stackTrace) {
      // ignore: invalid_use_of_internal_member
      Supabase.instance.client.auth.notifyException(error, stackTrace);
    } catch (error, stackTrace) {
      flutterLogger.warning('Error while getSessionFromUrl', error, stackTrace);
    } finally {
      if (kIsWeb) {
        _clearAuthUrlParameters();
      }
    }
  }

  void _clearAuthUrlParameters() {
    try {
      clearAuthUrlParameters();
    } catch (error, stackTrace) {
      flutterLogger.warning(
        'Error while clearing the auth parameters from the URL',
        error,
        stackTrace,
      );
    }
  }

  /// Callback when deeplink receiving throw error
  void _onErrorReceivingDeeplink(Object error, StackTrace stackTrace) {
    flutterLogger.warning('Error while receiving deeplink', error, stackTrace);
  }
}

/// Sign-in methods that open a browser or webview, such as OAuth and SSO.
extension AuthClientSignInProvider on AuthClient {
  /// Signs the user in using a third party providers.
  ///
  /// ```dart
  /// await supabase.auth.signInWithOAuth(
  ///   OAuthProvider.google,
  ///   // Use deep link to bring the user back to the app
  ///   redirectTo: 'my-scheme://my-host/callback-path',
  /// );
  /// ```
  ///
  /// The return value of this method is not the auth result, and whether the
  /// OAuth sign-in has succeeded or not should be observed by setting a
  /// listener on [AuthClient.onAuthStateChange].
  ///
  /// To obtain the OAuth URL without launching a browser, use
  /// [getOAuthSignInUrl] instead.
  ///
  /// [preferEphemeral] is ignored by the default [OAuthLauncher]; it is used
  /// by launchers that support it, such as the one in
  /// `supabase_flutter_web_auth`.
  ///
  /// See also:
  ///
  ///   * <https://supabase.io/docs/guides/auth#third-party-logins>
  Future<bool> signInWithOAuth(
    OAuthProvider provider, {
    String? redirectTo,
    String? scopes,
    LaunchMode authScreenLaunchMode = LaunchMode.platformDefault,
    Map<String, String>? queryParameters,
    bool preferEphemeral = false,
  }) async {
    final response = await getOAuthSignInUrl(
      provider: provider,
      redirectTo: redirectTo,
      scopes: scopes,
      queryParameters: queryParameters,
    );
    return _launch(
      response.url,
      provider: provider,
      redirectTo: redirectTo == null ? null : Uri.parse(redirectTo),
      launchMode: authScreenLaunchMode,
      preferEphemeral: preferEphemeral,
    );
  }

  /// Attempts a single-sign on using an enterprise Identity Provider. A
  /// successful SSO attempt will redirect the current page to the identity
  /// provider authorization page. The redirect URL is implementation and SSO
  /// protocol specific.
  ///
  /// You can use it by providing a SSO domain. Typically you can extract this
  /// domain by asking users for their email address. If this domain is
  /// registered on the Auth instance the redirect will use that organization's
  /// currently active SSO Identity Provider for the login.
  ///
  /// If you have built an organization-specific login page, you can use the
  /// organization's SSO Identity Provider UUID directly instead.
  ///
  /// Returns true if the URL was launched successfully, otherwise either
  /// returns false or throws a [PlatformException] depending on the launchUrl
  /// failure.
  ///
  /// [preferEphemeral] is ignored by the default [OAuthLauncher]; it is used
  /// by launchers that support it, such as the one in
  /// `supabase_flutter_web_auth`.
  ///
  /// ```dart
  /// await supabase.auth.signInWithSSO(
  ///   domain: 'company.com',
  /// );
  /// ```
  Future<bool> signInWithSSO({
    String? providerId,
    String? domain,
    String? redirectTo,
    String? captchaToken,
    LaunchMode authScreenLaunchMode = LaunchMode.platformDefault,
    bool preferEphemeral = false,
  }) async {
    final response = await getSSOSignInUrl(
      providerId: providerId,
      domain: domain,
      redirectTo: redirectTo,
      captchaToken: captchaToken,
    );
    return _launch(
      response.url,
      provider: null,
      redirectTo: redirectTo == null ? null : Uri.parse(redirectTo),
      launchMode: authScreenLaunchMode,
      preferEphemeral: preferEphemeral,
    );
  }

  /// Generates a random nonce. Hash it and pass the hash to the native
  /// sign-in SDK, then pass this raw nonce as `nonce` to `signInWithIdToken`,
  /// which hashes it again to compare against the value in the ID token.
  String generateRawNonce() => base64Url.encode(randomBytes(16));

  /// Links an oauth identity to an existing user.
  /// This method supports the PKCE flow.
  ///
  /// [preferEphemeral] is ignored by the default [OAuthLauncher]; it is used
  /// by launchers that support it, such as the one in
  /// `supabase_flutter_web_auth`.
  Future<bool> linkIdentity(
    OAuthProvider provider, {
    String? redirectTo,
    String? scopes,
    LaunchMode authScreenLaunchMode = LaunchMode.platformDefault,
    Map<String, String>? queryParameters,
    bool preferEphemeral = false,
  }) async {
    final response = await getLinkIdentityUrl(
      provider,
      redirectTo: redirectTo,
      scopes: scopes,
      queryParameters: queryParameters,
    );
    return _launch(
      response.url,
      provider: provider,
      redirectTo: redirectTo == null ? null : Uri.parse(redirectTo),
      launchMode: authScreenLaunchMode,
      preferEphemeral: preferEphemeral,
    );
  }

  Future<bool> _launch(
    Uri url, {
    required OAuthProvider? provider,
    required Uri? redirectTo,
    required LaunchMode launchMode,
    required bool preferEphemeral,
  }) {
    if (url.scheme != 'http' && url.scheme != 'https') {
      throw AuthException(
        'Refusing to open an authorization URL with the scheme '
        '"${url.scheme}". Only http and https URLs are opened.',
      );
    }
    return Supabase.instance.oauthLauncher.launch(
      this,
      url,
      provider: provider,
      redirectTo: redirectTo,
      launchMode: launchMode,
      preferEphemeral: preferEphemeral,
    );
  }
}
