// The interceptor seam is @experimental.
// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart';
import 'package:meta/meta.dart' show experimental;
import 'package:supabase/supabase.dart';
import 'package:supabase_common/supabase_common.dart'
    show Base64Url, CaseInsensitiveMap;
import 'package:supabase_flutter/src/auth_async_resumable_upload_storage.dart';
import 'package:supabase_flutter/src/supabase_flutter_constants.dart';
import 'package:supabase_flutter/src/flutter_auth_client_options.dart';
import 'package:supabase_flutter/src/shared_preferences_auth_async_storage.dart';
import 'package:supabase_flutter/src/logger.dart';
import 'package:supabase_flutter/src/oauth_launcher.dart';
import 'package:supabase_flutter/src/realtime_lifecycle_options.dart';
import 'package:supabase_flutter/src/supabase_auth.dart';

import 'hot_restart_cleanup_stub.dart'
    if (dart.library.js_interop) 'hot_restart_cleanup_web.dart';
import 'version.dart';

/// Supabase instance.
///
/// It must be initialized before used, otherwise an error is thrown.
///
/// ```dart
/// await Supabase.initialize(...)
/// ```
///
/// Use it:
///
/// ```dart
/// final instance = Supabase.instance;
/// ```
///
/// See also:
///
///   * [SupabaseAuth]
class Supabase {
  Supabase._();

  /// Gets the current supabase instance.
  ///
  /// When assertions are enabled, as in debug builds, an [AssertionError] is
  /// thrown if supabase isn't initialized yet. Profile and release builds
  /// return the instance anyway, and [client] throws a [StateError] when it
  /// is used. Call [Supabase.initialize] to
  /// initialize it.
  static Supabase get instance {
    assert(
      _instance._isInitialized,
      'You must initialize the supabase instance before calling '
      'Supabase.instance',
    );
    return _instance;
  }

  /// Initialize the current supabase instance
  ///
  /// This should only be called once. A second call while the instance is
  /// initializing or initialized returns the same instance once it is fully
  /// initialized, and its other arguments are ignored. It throws a
  /// [StateError] when its [url] or [publishableKey] differ from the first
  /// call. Call [dispose] first to initialize with another configuration.
  ///
  /// The returned future completes once the persisted session is restored.
  /// When the app was opened by an auth callback deep link, such as a magic
  /// link, a password recovery link or the redirect of an OAuth sign-in, the
  /// link is exchanged for a session right after that, on every platform.
  /// Subscribe to `onAuthStateChange` as soon as the future completes to get
  /// the outcome, for example [AuthChangeEvent.passwordRecovery]. Set
  /// [FlutterAuthClientOptions.detectSessionInUri] to false to handle the
  /// links yourself.
  ///
  /// [url] and [publishableKey] can be found on your Supabase dashboard.
  /// Use the publishable key or the legacy anon key here. A key shipped in an
  /// app can be extracted from it, so this throws an [ArgumentError] for a
  /// secret key or a legacy `service_role` key, which bypass row level
  /// security. Use those only on a server, through [SupabaseClient].
  ///
  /// [url] must use `https`, or `http` with a loopback host such as
  /// `localhost`. Set [allowInsecureHttp] to use `http` with any other host,
  /// for example `http://10.0.2.2:54321` to reach a local Supabase stack from
  /// the Android emulator, or a self-hosted instance on a network you trust.
  /// `http` sends the publishable key and the session of the user in clear
  /// text, so `allowInsecureHttp: kDebugMode` keeps `http` to a host that is
  /// not loopback out of release builds.
  ///
  /// Default headers can be overridden by specifying [headers].
  ///
  /// [clientInfoParameters] lets a library built on this SDK identify itself
  /// in the `X-Client-Info` header without replacing the value of the SDK.
  /// See [SupabaseClient] for details.
  ///
  /// Custom http client can be used by passing [httpClient] parameter. Without
  /// one the client creates its own transport, which on `dart:io` platforms
  /// keeps idle connections open for 60 seconds, and closes it when the client
  /// is disposed.
  ///
  /// The client follows a redirect only within the origin of the request and
  /// returns a redirect to another origin as an error. It asks [httpClient]
  /// not to follow redirects itself, so an [httpClient] that ignores
  /// [BaseRequest.followRedirects] must not follow one to another origin. On
  /// the web, the browser follows every redirect.
  ///
  /// Pass [jsonCodec] to encode and decode the JSON of the rest and functions
  /// clients some other way, for example through a native parser. A codec
  /// passed here is owned by the caller, so it is not disposed together with
  /// the client. One is created internally when this is omitted.
  ///
  /// [realtimeOptions], [postgrestOptions], and [storageOptions]
  /// configure their respective underlying clients, for example
  /// `storageOptions.retryOptions` configures how an upload to Supabase
  /// storage that failed due to a network interruption is retried. The
  /// records that let a resumable upload continue after a restart are kept
  /// in the storage of the session unless
  /// `storageOptions.resumableUploadOptions.storage` names another.
  ///
  /// [requestTimeout] bounds how long a request to the database, auth,
  /// storage or functions service may go without progress, unless the options
  /// of that client set their own. See [SupabaseClient] for details.
  ///
  /// [realtimeLifecycleOptions] controls how the realtime socket follows the
  /// app lifecycle. By default it stays open when the app is paused and is
  /// probed when the app returns to the foreground. See
  /// [RealtimeLifecycleOptions] to disconnect it after a pause or to manage the
  /// socket yourself.
  ///
  /// [authOptions] configures authentication behavior. The session and the
  /// pkce code verifiers are stored in shared preferences by default. Pass a
  /// custom [AuthClientOptions.asyncStorage] there to store them elsewhere, or
  /// set [AuthClientOptions.persistSession] to false to keep the session in
  /// memory only.
  ///
  /// Set [AuthClientOptions.authFlowType] on [authOptions] to
  /// [AuthFlowType.implicit] to use the old implicit flow for authentication
  /// involving deep links, together with
  /// [AuthClientOptions.acceptImplicitTokens].
  ///
  /// [interceptors] extend the client from the outside, see
  /// [SupabaseClientInterceptor]. Each interceptor receives
  /// [SupabaseClientInterceptor.resume] whenever the app is resumed and is
  /// disposed together with the client.
  ///
  /// All Supabase packages log through `package:logging` using loggers under
  /// the `supabase` hierarchy (for example `supabase.auth` or
  /// `supabase.realtime`). Nothing is printed by default; attach a listener
  /// in your application to receive the records. See the `Logging` section of
  /// the package README for details.
  static Future<Supabase> initialize({
    required String url,
    required String publishableKey,
    Map<String, String>? headers,
    Map<String, String> clientInfoParameters = const {},
    Client? httpClient,
    RealtimeClientOptions realtimeOptions = const RealtimeClientOptions(),
    RealtimeLifecycleOptions realtimeLifecycleOptions =
        const RealtimeLifecycleOptions(),
    PostgrestClientOptions postgrestOptions = const PostgrestClientOptions(),
    StorageClientOptions storageOptions = const StorageClientOptions(),
    FlutterAuthClientOptions authOptions = const FlutterAuthClientOptions(),
    TracePropagationOptions tracePropagationOptions =
        const TracePropagationOptions(),
    Future<String?> Function()? accessToken,
    AsyncJsonCodec? jsonCodec,
    Duration? requestTimeout,
    bool allowInsecureHttp = false,
    @experimental List<SupabaseClientInterceptor> interceptors = const [],
  }) {
    if (_isSecretKey(publishableKey)) {
      const message =
          'A secret or service_role key bypasses row level security and can '
          'be extracted from a shipped app. Pass the publishable key, and use '
          'the secret key only on a server through SupabaseClient.';
      return Future.error(ArgumentError(message, 'publishableKey'));
    }
    final initialization = _instance._initialization;
    if (initialization != null) {
      if (url != initialization.url ||
          publishableKey != initialization.publishableKey) {
        return Future.error(
          StateError(
            'Supabase is already initialized with another url or publishable '
            'key. Call Supabase.instance.dispose() before initializing it '
            'again.',
          ),
        );
      }
      flutterLogger.fine(
        'Supabase is already initialized or initializing. Returning the same '
        'instance.',
      );
      return initialization.future;
    }

    final future = _initialize(
      url: url,
      publishableKey: publishableKey,
      headers: headers,
      clientInfoParameters: clientInfoParameters,
      httpClient: httpClient,
      realtimeOptions: realtimeOptions,
      realtimeLifecycleOptions: realtimeLifecycleOptions,
      postgrestOptions: postgrestOptions,
      storageOptions: storageOptions,
      authOptions: authOptions,
      tracePropagationOptions: tracePropagationOptions,
      accessToken: accessToken,
      jsonCodec: jsonCodec,
      requestTimeout: requestTimeout,
      allowInsecureHttp: allowInsecureHttp,
      interceptors: interceptors,
    );
    _instance._initialization = (
      future: future,
      url: url,
      publishableKey: publishableKey,
    );
    // A failure before the client exists leaves nothing for dispose to clean
    // up, so the next call may try again.
    unawaited(
      future.then<void>(
        (_) {},
        onError: (Object _) {
          if (_instance._client == null &&
              identical(_instance._initialization?.future, future)) {
            _instance._initialization = null;
          }
        },
      ),
    );
    return future;
  }

  static Future<Supabase> _initialize({
    required String url,
    required String publishableKey,
    required Map<String, String>? headers,
    required Map<String, String> clientInfoParameters,
    required Client? httpClient,
    required RealtimeClientOptions realtimeOptions,
    required RealtimeLifecycleOptions realtimeLifecycleOptions,
    required PostgrestClientOptions postgrestOptions,
    required StorageClientOptions storageOptions,
    required FlutterAuthClientOptions authOptions,
    required TracePropagationOptions tracePropagationOptions,
    required Future<String?> Function()? accessToken,
    required AsyncJsonCodec? jsonCodec,
    required Duration? requestTimeout,
    required bool allowInsecureHttp,
    required List<SupabaseClientInterceptor> interceptors,
  }) async {
    flutterLogger.config('Initialize Supabase v$version');

    WidgetsFlutterBinding.ensureInitialized();

    if (authOptions.asyncStorage == null) {
      authOptions = authOptions.copyWith(
        asyncStorage: SharedPreferencesAuthAsyncStorage(),
      );
    }
    if (storageOptions.resumableUploadOptions.storage == null) {
      storageOptions = storageOptions.copyWith(
        resumableUploadOptions: storageOptions.resumableUploadOptions.copyWith(
          storage: AuthAsyncResumableUploadStorage(authOptions.asyncStorage!),
        ),
      );
    }
    _instance._oauthLauncher = authOptions.oauthLauncher;
    _instance._init(
      url,
      publishableKey,
      httpClient: httpClient,
      customHeaders: headers,
      clientInfoParameters: clientInfoParameters,
      realtimeOptions: realtimeOptions,
      realtimeLifecycleOptions: realtimeLifecycleOptions,
      authOptions: authOptions,
      postgrestOptions: postgrestOptions,
      storageOptions: storageOptions,
      tracePropagationOptions: tracePropagationOptions,
      accessToken: accessToken,
      jsonCodec: jsonCodec,
      requestTimeout: requestTimeout,
      allowInsecureHttp: allowInsecureHttp,
      interceptors: interceptors,
    );

    if (accessToken == null) {
      final supabaseAuth = SupabaseAuth();
      _instance._supabaseAuth = supabaseAuth;
      await supabaseAuth.initialize(options: authOptions);
      final currentInitialization = _instance._initialization;
      if (!identical(_instance._supabaseAuth, supabaseAuth) &&
          currentInitialization != null) {
        return currentInitialization.future;
      }
    }

    flutterLogger.fine('Supabase initialization completed');

    return _instance;
  }

  static final Supabase _instance = Supabase._();

  bool _isInitialized = false;

  /// The pending or completed [initialize] call, shared with every call that
  /// arrives before [dispose].
  ({Future<Supabase> future, String url, String publishableKey})?
  _initialization;

  /// Whether [initialize] was called and the instance has not been disposed
  /// since, including while the initialization is still pending.
  @internal
  static bool get isInitializingOrInitialized =>
      _instance._initialization != null;

  /// Whether the Supabase instance has been initialized. Useful for debugging.
  bool get isInitialized => _isInitialized;

  SupabaseClient? _client;

  /// The supabase client for this instance
  ///
  /// Throws a [StateError] if [Supabase.initialize] was not called, or if the
  /// instance has since been disposed.
  SupabaseClient get client {
    final currentClient = _client;
    if (currentClient == null) {
      throw StateError(
        'You must initialize the supabase instance before calling '
        'Supabase.instance.client',
      );
    }
    return currentClient;
  }

  OAuthLauncher? _oauthLauncher;

  /// The [OAuthLauncher] configured via
  /// [FlutterAuthClientOptions.oauthLauncher], used by
  /// `signInWithOAuth`/`signInWithSSO`/`linkIdentity` to open the sign-in URL.
  ///
  /// Throws a [StateError] if [Supabase.initialize] was not called, or if the
  /// instance has since been disposed.
  OAuthLauncher get oauthLauncher {
    final currentLauncher = _oauthLauncher;
    if (currentLauncher == null) {
      throw StateError(
        'You must initialize the supabase instance before calling '
        'Supabase.instance.oauthLauncher',
      );
    }
    return currentLauncher;
  }

  SupabaseAuth? _supabaseAuth;

  // Listener for app lifecycle events to handle Realtime reconnection.
  AppLifecycleListener? _lifecycleListener;

  RealtimeLifecycleOptions _realtimeLifecycleOptions =
      const RealtimeLifecycleOptions();

  /// Counts down [RealtimeLifecycleOptions.disconnectAfterPause] while the
  /// app is paused. Cancelled when the app is resumed or detached first.
  Timer? _pendingPause;

  /// When [_pendingPause] started. The operating system may freeze the app
  /// before the timer fires, so on resume the elapsed wall-clock time decides
  /// whether the pause counts as expired.
  DateTime? _pausedAt;

  /// Whether the app was hidden since it was last resumed, so that the resume
  /// brings it back to the foreground.
  bool _hiddenSinceResume = false;

  /// [RealtimeClient.disconnectCount] once the lifecycle handling closed the
  /// realtime socket. A resume only reopens a disconnected socket while no
  /// other disconnect, such as one by the app, has followed.
  int? _lifecycleDisconnects;

  /// Serial queue for lifecycle operations (connect/disconnect). Each event
  /// appends via `.then()` so operations never overlap. Null while no
  /// operation is in flight, so [dispose] has nothing to await.
  Future<void>? _pendingLifecycleOperation;

  /// The resume work of each interceptor, one chain per interceptor so the
  /// resumes of one interceptor never overlap and run in the order of the
  /// lifecycle events. [dispose] waits for the chains before disposing
  /// the client.
  final _interceptorResumes = <SupabaseClientInterceptor, Future<void>>{};

  /// The most recently requested lifecycle state. Checked inside
  /// [_processLifecycle] after each `await` to skip stale operations
  /// (e.g. abort a reconnect if the app went back to background).
  AppLifecycleState? _targetLifecycleState;

  /// Dispose the instance to free up resources.
  ///
  /// Calling this on an instance that is not initialized does nothing, so it
  /// is safe to call more than once.
  Future<void> dispose() async {
    final currentClient = _client;
    if (currentClient == null) return;

    final supabaseAuth = _supabaseAuth;
    final lifecycleListener = _lifecycleListener;
    final pendingLifecycleOperation = _pendingLifecycleOperation;
    final interceptorResumes = _interceptorResumes.values.toList();
    _interceptorResumes.clear();

    _client = null;
    _supabaseAuth = null;
    _oauthLauncher = null;
    _lifecycleListener = null;
    _isInitialized = false;
    _initialization = null;

    _targetLifecycleState = null;
    _hiddenSinceResume = false;
    _lifecycleDisconnects = null;
    _cancelPendingPause();
    lifecycleListener?.dispose();

    // The lifecycle observer is removed before the client is disposed, so a
    // lifecycle event cannot reach a client that is already torn down.
    await _disposeAll([
      () => supabaseAuth?.dispose(),
      if (pendingLifecycleOperation != null) () => pendingLifecycleOperation,
      () => Future.wait(interceptorResumes),
      currentClient.dispose,
    ]);
  }

  /// Runs every step, then rethrows the first error any of them threw.
  static Future<void> _disposeAll(List<FutureOr<void> Function()> steps) async {
    Object? firstError;
    StackTrace? firstStackTrace;

    for (final step in steps) {
      try {
        await step();
      } catch (error, stackTrace) {
        flutterLogger.warning(
          'Error while disposing Supabase',
          error,
          stackTrace,
        );
        firstError ??= error;
        firstStackTrace ??= stackTrace;
      }
    }

    if (firstError != null) {
      Error.throwWithStackTrace(firstError, firstStackTrace!);
    }
  }

  void _init(
    String supabaseUrl,
    String supabaseKey, {
    Client? httpClient,
    Map<String, String>? customHeaders,
    required Map<String, String> clientInfoParameters,
    required RealtimeClientOptions realtimeOptions,
    required RealtimeLifecycleOptions realtimeLifecycleOptions,
    required PostgrestClientOptions postgrestOptions,
    required StorageClientOptions storageOptions,
    required AuthClientOptions authOptions,
    required TracePropagationOptions tracePropagationOptions,
    required Future<String?> Function()? accessToken,
    required AsyncJsonCodec? jsonCodec,
    required Duration? requestTimeout,
    required bool allowInsecureHttp,
    required List<SupabaseClientInterceptor> interceptors,
  }) {
    _realtimeLifecycleOptions = realtimeLifecycleOptions;
    final headers = CaseInsensitiveMap.from(
      SupabaseFlutterConstants.defaultHeaders,
    )..addAll({...?customHeaders});
    // Close any previous realtime client that may still be connected due to
    // flutter web hot-restart, even when the new configuration is rejected.
    if (kDebugMode) {
      disposePreviousClient();
    }
    final newClient = _client = SupabaseClient(
      supabaseUrl,
      supabaseKey,
      httpClient: httpClient,
      headers: headers,
      clientInfoParameters: clientInfoParameters,
      realtimeOptions: realtimeOptions,
      postgrestOptions: postgrestOptions,
      storageOptions: storageOptions,
      authOptions: authOptions,
      tracePropagationOptions: tracePropagationOptions,
      accessToken: accessToken,
      jsonCodec: jsonCodec,
      requestTimeout: requestTimeout,
      allowInsecureHttp: allowInsecureHttp,
      interceptors: interceptors,
    );

    if (kDebugMode) {
      markClientToDispose(newClient);
    }

    _setupLifecycleListener();

    _isInitialized = true;
  }

  void _setupLifecycleListener() {
    _lifecycleListener = AppLifecycleListener(
      onStateChange: (state) {
        switch (state) {
          case AppLifecycleState.resumed:
            _resumeInterceptors();
            final pauseExpired = _pendingPauseExpired();
            final returnedToForeground = _hiddenSinceResume;
            _hiddenSinceResume = false;
            _cancelPendingPause();
            _enqueueLifecycle(
              state,
              replaceConnection: pauseExpired,
              probeConnection: returnedToForeground,
            );
          case AppLifecycleState.detached:
            _cancelPendingPause();
            _enqueueLifecycle(state);
          case AppLifecycleState.paused:
            switch (_realtimeLifecycleOptions.disconnectAfterPause) {
              case null:
                break;
              case Duration.zero:
                _enqueueLifecycle(state);
              case final delay:
                _cancelPendingPause();
                _pausedAt = clock.now();
                _pendingPause = Timer(delay, () {
                  _cancelPendingPause();
                  _enqueueLifecycle(AppLifecycleState.paused);
                });
            }
          case AppLifecycleState.hidden:
            _hiddenSinceResume = true;
          case AppLifecycleState.inactive:
            break;
        }
      },
    );
  }

  /// Appends a resume to the chain of each interceptor of the client, so
  /// that a slow or failing interceptor delays or breaks neither the others
  /// nor the realtime lifecycle.
  void _resumeInterceptors() {
    final currentClient = _client;
    if (currentClient == null) return;
    for (final interceptor in currentClient.interceptors) {
      final previous = _interceptorResumes[interceptor] ?? Future<void>.value();
      _interceptorResumes[interceptor] = previous
          .then((_) => Future.sync(interceptor.resume))
          .catchError((Object error, StackTrace stackTrace) {
            flutterLogger.warning(
              'Interceptor ${interceptor.runtimeType} failed to resume',
              error,
              stackTrace,
            );
          });
    }
  }

  void _enqueueLifecycle(
    AppLifecycleState state, {
    bool replaceConnection = false,
    bool probeConnection = false,
  }) {
    _targetLifecycleState = state;
    final previous = _pendingLifecycleOperation ?? Future<void>.value();
    final operation = previous
        .then(
          (_) => _processLifecycle(
            state,
            replaceConnection: replaceConnection,
            probeConnection: probeConnection,
          ),
        )
        .catchError((_) {});
    _pendingLifecycleOperation = operation;
    unawaited(
      operation.whenComplete(() {
        if (identical(_pendingLifecycleOperation, operation)) {
          _pendingLifecycleOperation = null;
        }
      }),
    );
  }

  bool _pendingPauseExpired() {
    final pausedAt = _pausedAt;
    final delay = _realtimeLifecycleOptions.disconnectAfterPause;
    if (_pendingPause == null || pausedAt == null || delay == null) {
      return false;
    }
    return clock.now().difference(pausedAt) >= delay;
  }

  void _cancelPendingPause() {
    _pendingPause?.cancel();
    _pendingPause = null;
    _pausedAt = null;
  }

  /// Processes a lifecycle state change. Operations are serialized via
  /// [_pendingLifecycleOp] so that disconnect and connect never overlap.
  ///
  /// [captured] is the lifecycle state at the time the event was enqueued.
  /// If a newer event has arrived since, this one is skipped (stale).
  ///
  /// [replaceConnection] closes an open socket before reconnecting, for a
  /// resume after a pause that outlasted its grace period while the app was
  /// frozen, since the socket may be dead by then.
  ///
  /// [probeConnection] checks with [RealtimeClient.probeConnection] that a
  /// socket kept open through the pause still reaches the server.
  Future<void> _processLifecycle(
    AppLifecycleState captured, {
    bool replaceConnection = false,
    bool probeConnection = false,
  }) async {
    if (captured != _targetLifecycleState) return;

    final currentClient = _client;
    if (currentClient == null) return;
    final realtime = currentClient.realtime;

    if (captured == AppLifecycleState.resumed) {
      if (!_realtimeLifecycleOptions.managed) return;

      if (probeConnection && !replaceConnection && realtime.isConnected) {
        realtime.probeConnection();
        return;
      }

      // No channels subscribed — nothing to reconnect.
      if (realtime.channels.isEmpty) return;

      if (replaceConnection && realtime.isConnected) {
        await _disconnectRealtime(realtime);
        if (_targetLifecycleState != AppLifecycleState.resumed) return;
      }

      // Already connected (e.g. coming from [AppLifecycleState.inactive]
      // where no disconnect happened).
      if (realtime.isConnected) return;

      // A socket the app closed with [RealtimeClient.disconnect] stays
      // closed. One that dropped is reconnected right away instead of
      // waiting for the backoff of the client.
      final closedByApp = switch (realtime.connectionState) {
        SocketState.disconnecting || SocketState.disconnected =>
          // ignore: invalid_use_of_internal_member
          _lifecycleDisconnects != realtime.disconnectCount,
        SocketState.connecting ||
        SocketState.open ||
        SocketState.closed ||
        null => false,
      };
      if (closedByApp) return;

      // The client rejoins the channels the disconnect left behind once the
      // connection opens.
      // ignore: invalid_use_of_internal_member
      await realtime.connect();
    } else {
      if (!_realtimeLifecycleOptions.managed) return;

      // Paused or detached, states that are not triggered on web. A dropped
      // socket is disconnected too, so that its armed backoff does not
      // reconnect it in the background.
      if (realtime.connectionState
          case SocketState.open ||
              SocketState.connecting ||
              SocketState.closed) {
        await _disconnectRealtime(realtime);
      }
    }
  }

  Future<void> _disconnectRealtime(RealtimeClient realtime) {
    final disconnecting = realtime.disconnect();
    // ignore: invalid_use_of_internal_member
    _lifecycleDisconnects = realtime.disconnectCount;
    return disconnecting;
  }
}

bool _isSecretKey(String key) {
  final trimmedKey = key.trim();
  if (trimmedKey.startsWith('sb_secret_')) {
    return true;
  }
  final parts = trimmedKey.split('.');
  if (parts.length != 3) {
    return false;
  }
  try {
    return switch (json.decode(Base64Url.decodeToString(parts[1]))) {
      {'role': 'service_role'} => true,
      _ => false,
    };
  } on FormatException {
    return false;
  }
}
