import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'oauth_redirect_stub.dart'
    if (dart.library.js_interop) 'oauth_redirect_web.dart';

/// Runs the OAuth, SSO, and identity-linking flows through a system web
/// authentication session (`ASWebAuthenticationSession` on Apple platforms,
/// Custom Tabs on Android) instead of a plain browser launch. On Linux and
/// Windows, which have no equivalent OS session, the flow runs in an
/// embedded webview window instead, with its own separate cookie store.
///
/// The session captures the redirect to [redirectTo], closes itself, and
/// hands the callback URL back, which is exchanged for a session directly —
/// unlike [UrlLauncherOAuthLauncher], this does not rely on `app_links` to
/// observe the callback.
///
/// Only `http` and `https` URLs are opened, and the callback URL is exchanged
/// only when its scheme, host and path match [redirectTo]. Either check
/// failing throws an [AuthException].
///
/// [launch] returns `false` when the user dismisses the session without
/// finishing sign-in. A failed exchange of the callback URL is reported as an
/// [AuthException] error on [AuthClient.onAuthStateChange], the same as a
/// failed deep link callback with the default launcher, and [launch] still
/// returns `true`. After a successful exchange, the session is set by the
/// time [launch] completes.
///
/// Unlike [UrlLauncherOAuthLauncher], this never forces an external browser
/// for Google sign-in on Android: Custom Tabs runs as Chrome's own sandboxed
/// process, not an embedded user-agent under the app's control, so it already
/// satisfies Google's OAuth policy. See
/// https://developers.google.com/identity/protocols/oauth2/resources/best-practices.
class FlutterWebAuth2OAuthLauncher extends OAuthLauncher {
  const FlutterWebAuth2OAuthLauncher();

  static const _canceledCode = 'CANCELED';

  @override
  Future<bool> launch(
    AuthClient client,
    Uri url, {
    required OAuthProvider? provider,
    required Uri? redirectTo,
    required LaunchMode launchMode,
    bool preferEphemeral = false,
  }) async {
    if (url.scheme != 'http' && url.scheme != 'https') {
      throw AuthException(
        'Refusing to open an authorization URL with the scheme '
        '"${url.scheme}". Only http and https URLs are opened.',
      );
    }

    if (kIsWeb) {
      redirectToUrl(url.toString());
      return true;
    }

    if (redirectTo == null) {
      throw const AuthException(
        'redirectTo is required to capture the authentication callback on '
        'this platform.',
      );
    }

    final isHttps = redirectTo.scheme == 'https';
    final String result;
    try {
      result = await FlutterWebAuth2.authenticate(
        url: url.toString(),
        callbackUrlScheme: redirectTo.scheme,
        options: FlutterWebAuth2Options(
          preferEphemeral: preferEphemeral,
          httpsHost: isHttps ? redirectTo.host : null,
          httpsPath: isHttps ? redirectTo.path : null,
        ),
      );
    } on PlatformException catch (error) {
      if (error.code == _canceledCode) return false;
      rethrow;
    }

    final callback = Uri.parse(result);
    if (!_matches(callback, redirectTo)) {
      throw const AuthException(
        'The authentication callback does not match redirectTo.',
      );
    }

    try {
      await client.getSessionFromUrl(callback);
    } on AuthException catch (error, stackTrace) {
      // ignore: invalid_use_of_internal_member
      client.notifyException(error, stackTrace);
    }
    return true;
  }

  static bool _matches(Uri callback, Uri redirectTo) =>
      callback.scheme == redirectTo.scheme &&
      callback.host == redirectTo.host &&
      _normalizedPath(callback) == _normalizedPath(redirectTo);

  static String _normalizedPath(Uri uri) => uri.path.endsWith('/')
      ? uri.path.substring(0, uri.path.length - 1)
      : uri.path;
}
