import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:supabase_auth/src/auth_constants.dart';
import 'package:supabase_auth/src/broadcast_channel.dart';
import 'package:supabase_auth/src/fetch.dart';
import 'package:supabase_auth/src/helper.dart';
import 'package:supabase_auth/src/pkce_verifier_store.dart';
import 'package:supabase_auth/src/types/fetch_options.dart';
import 'package:http/http.dart';
import 'package:supabase_auth/src/logger.dart';
import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';

import 'broadcast_stub.dart'
    if (dart.library.js_interop) './broadcast_web.dart'
    as web;
import 'version.dart';

part 'auth_oauth_api.dart';
part 'auth_mfa_api.dart';
part 'auth_mfa_recovery_codes_api.dart';
part 'auth_passkey_api.dart';

/// What [AuthFetch.requestWithResponse] resolves to.
typedef _FetchResult = ({dynamic body, Response response, DateTime sentAt});

/// Holds the current session and a [version] that changes whenever the
/// stored session stops being the one a pending request started from.
///
/// A write that keeps the access and refresh token, such as a user update,
/// keeps the version: the session it stores is still redeemed with the same
/// refresh token.
class _SessionState {
  Session? _session;
  int version = 0;

  Session? get session => _session;
  set session(Session? value) {
    if (!_holdSameTokens(_session, value)) version++;
    _session = value;
  }
}

/// Whether [a] and [b] are both sessions with the same access and refresh
/// token.
bool _holdSameTokens(Session? a, Session? b) =>
    a != null &&
    b != null &&
    a.accessToken == b.accessToken &&
    a.refreshToken == b.refreshToken;

/// Whether [current] is the server session [session] came from: it holds the
/// same tokens, or the same `session_id` claim, which a refresh keeps and a
/// new sign-in changes.
bool _isSameServerSession(Session session, Session? current) {
  if (current == null) return false;
  if (_holdSameTokens(session, current)) return true;
  final sessionId = _sessionIdOf(session);
  return sessionId != null && sessionId == _sessionIdOf(current);
}

/// How long a refresh waits for the persisted session before it goes on with
/// the refresh token held in memory.
const _persistedSessionReadTimeout = Duration(seconds: 2);

String? _sessionIdOf(Session session) {
  try {
    final claims = decodeJwtPayload(session.accessToken).claims;
    return switch (claims['session_id']) {
      final String id => id,
      _ => null,
    };
  } on AuthInvalidJwtException {
    return null;
  }
}

/// {@template auth_client}
/// API client to interact with the Supabase Auth server.
///
/// [url] URL of the Supabase Auth instance
///
/// [autoRefreshToken] whether to refresh the token automatically or not.
/// Defaults to true.
///
/// [httpClient] custom http client.
///
/// [asyncStorage] storage for the session and the pkce code verifiers.
/// Required when using the pkce flow or persisting the session, the
/// constructor throws an [ArgumentError] otherwise. Pass a
/// [MemoryAuthAsyncStorage] when neither needs to outlive the process.
///
/// [persistSession] whether the session is written to [asyncStorage] whenever
/// it changes and restored from there when the client is created, so that it
/// outlives the process. Await [initialized] to know when the restore is done.
/// On web a persisted session is also kept in sync across the tabs of the same
/// project through a `BroadcastChannel`, so a sign-in or sign-out in one tab
/// reaches the others. A tab only applies an event that matches the session
/// persisted in [asyncStorage], so this needs a storage the tabs share, such
/// as `localStorage`. Defaults to false: a client that keeps its own session,
/// such as one created with the service role key next to the user's client,
/// must not be signed in by another tab. `supabase_flutter` defaults it to
/// true.
///
/// [storageKey] the key the session is stored under in [asyncStorage]. It also
/// prefixes the keys of the pkce code verifiers and names the channel that
/// keeps the tabs in sync, so clients for different projects can share one
/// storage. Defaults to the key the other Supabase client libraries derive
/// from the project URL, so a session written by one of them is found by the
/// others.
///
/// Set [flowType] to [AuthFlowType.implicit] to perform old implicit auth flow.
///
/// Set [AuthClient.acceptImplicitTokens] to let [getSessionFromUrl] store the
/// tokens of a link that carries an `access_token`.
///
/// Set [AuthClient.appendPkceFlowIdToRedirects] to name the flow a pkce
/// callback belongs to in its URL, instead of trying the pending flows.
///
/// [retryOptions] configures how a token refresh that never reached the
/// service, or that the service answered with a 5xx, is retried. Another
/// failure that keeps the session, such as a rate limit, is only retried
/// within the tick when its `Retry-After` header asks for it. A refresh also
/// stops retrying once the longest the next backoff could be would fall after
/// the next refresh tick, so the count only caps how many attempts a short
/// backoff can squeeze into that window.
///
/// [requestTimeout] bounds how long a request to the auth service may go
/// without progress. A timed-out request is cancelled and throws an
/// [AuthRetryableFetchException] caused by a `TimeoutException`.
/// {@endtemplate}
class AuthClient {
  /// {@macro auth_client}
  AuthClient({
    String? url,
    Map<String, String>? headers,
    bool? autoRefreshToken,
    Client? httpClient,
    AuthAsyncStorage? asyncStorage,
    bool persistSession = false,
    String? storageKey,
    AuthFlowType flowType = AuthFlowType.pkce,
    this.appendPkceFlowIdToRedirects = false,
    this.acceptImplicitTokens = false,
    this.retryOptions = const SupabaseRetryOptions(count: 8),
    Duration? requestTimeout,
  }) : _url = url ?? AuthConstants.defaultAuthUrl,
       _headers = CaseInsensitiveMap.from(AuthConstants.defaultHeaders)
         ..addAll({...?headers}),
       _httpClient = httpClient,
       _requestTimeout = requestTimeout,
       _asyncStorage = asyncStorage,
       _persistSession = persistSession,
       _storageKey =
           storageKey ??
           defaultPersistSessionKey(url ?? AuthConstants.defaultAuthUrl),
       _flowType = flowType {
    if (flowType == AuthFlowType.pkce && asyncStorage == null) {
      throw ArgumentError(
        'The pkce flow needs an asyncStorage to keep its code verifiers in. '
        'Pass one, such as a MemoryAuthAsyncStorage when the verifiers do not '
        'need to outlive the process, or use AuthFlowType.implicit.',
      );
    }
    if (persistSession && asyncStorage == null) {
      throw ArgumentError(
        'persistSession needs an asyncStorage to persist the session in.',
      );
    }
    _pkceVerifierStore = asyncStorage == null
        ? null
        : PKCEVerifierStore(asyncStorage, storageKey: _storageKey);
    _autoRefreshToken = autoRefreshToken ?? true;

    final authUrl = url ?? AuthConstants.defaultAuthUrl;
    authLogger.config(
      'Initialize AuthClient v$version with url: '
      '${Uri.parse(_url).loggable}, autoRefreshToken: '
      '$_autoRefreshToken, persistSession: $_persistSession, flowType: '
      '${_flowType.name}, tickDuration: '
      '${AuthConstants.autoRefreshTickDuration}, tickThreshold: '
      '${AuthConstants.autoRefreshTickThreshold}',
    );
    authLogger.finest('Initialize with headers: ${_headers.loggableNames}');
    admin = AuthAdminApi(
      authUrl,
      headers: _headers,
      httpClient: httpClient,
      requestTimeout: requestTimeout,
    );
    oauth = AuthOAuthApi(client: this, fetch: _fetch);
    mfa = AuthMFAApi(client: this, fetch: _fetch);
    passkey = AuthPasskeyApi(client: this, fetch: _fetch);
    if (_autoRefreshToken) {
      startAutoRefresh();
    }

    _mayStartBroadcastChannel();
    unawaited(_restoreSession());
  }

  /// Namespace for the Supabase Auth admin API methods. These can be used for
  /// example to get a user from a JWT in a server environment or reset a
  /// user's password.
  late final AuthAdminApi admin;

  /// Namespace for the Supabase Auth MFA API methods.
  late final AuthMFAApi mfa;

  /// Namespace for the Supabase Auth OAuth methods.
  late final AuthOAuthApi oauth;

  /// Namespace for the passkey (WebAuthn) API methods.
  ///
  /// {@macro auth_passkey_api}
  @experimental
  late final AuthPasskeyApi passkey;

  final _sessionState = _SessionState();

  Session? get _currentSession => _sessionState.session;
  set _currentSession(Session? value) => _sessionState.session = value;
  int get _sessionVersion => _sessionState.version;

  final String _url;
  final Map<String, String> _headers;
  final Client? _httpClient;
  final Duration? _requestTimeout;
  late final AuthFetch _fetch = AuthFetch(_httpClient, _requestTimeout);

  late bool _autoRefreshToken;

  Timer? _autoRefreshTicker;

  /// Until when the auto refresh ticks skip refreshing, because a failed
  /// refresh asked to wait through its `Retry-After` header.
  DateTime? _autoRefreshPausedUntil;

  /// Tracks all pending (in-flight) refreshes keyed by token.
  /// Concurrent calls with the same token return the existing
  /// [Completer.future] instead of starting a duplicate request.
  final Map<String, Completer<Session>> _pendingRefreshes = {};

  /// Set by [dispose] to prevent [_doRefresh] from mutating state, to stop
  /// requests that complete afterwards from emitting events on the closed
  /// stream controllers, and to stop [startAutoRefresh] from installing a
  /// timer that nothing would cancel.
  bool _isDisposed = false;

  JWKSet? _jwks;
  DateTime? _jwksCachedAt;
  Future<JWKSet>? _pendingJwksFetch;
  int _jwksRefetchFailures = 0;
  DateTime? _jwksRefetchAllowedAt;

  /// When the JWKS used by [getClaims] was last fetched.
  @internal
  @visibleForTesting
  DateTime? get jwksCachedAt => _jwksCachedAt;

  @internal
  @visibleForTesting
  set jwksCachedAt(DateTime? value) => _jwksCachedAt = value;

  final _onAuthStateChangeController = StreamController<AuthState>.broadcast();
  final _onAuthStateChangeControllerSync =
      StreamController<AuthState>.broadcast(
        sync: true,
      );

  /// Keeps one code verifier per pending pkce flow. Null when no
  /// [AuthAsyncStorage] was provided, in which case the pkce flow cannot run.
  late final PKCEVerifierStore? _pkceVerifierStore;

  /// How many times every pending PKCE verifier was removed, so a search
  /// through the pending flows notices a sign out that happened during it.
  int _pkceVerifierRemovals = 0;

  /// Holds the session while it is persisted and the pkce code verifiers.
  final AuthAsyncStorage? _asyncStorage;

  /// The key the session is stored under, see [storageKey].
  final String _storageKey;

  /// The key the session is stored under in the storage.
  ///
  /// It also prefixes the keys of the pkce code verifiers and names the
  /// channel that keeps the tabs of a web app in sync.
  String get storageKey => _storageKey;

  final _initialized = Completer<void>();

  /// Completes once the session persisted by an earlier run has been restored.
  ///
  /// From then on [currentSession] holds the restored session, and
  /// subscribers of [onAuthStateChange] receive their initial event. A
  /// restored session that has expired is refreshed in the background, which
  /// [onAuthStateChange] reports like any other refresh. Without
  /// `autoRefreshToken` it is kept as is and refreshed by [getSession] when
  /// it is next needed. Completes right away when the session is not
  /// persisted.
  Future<void> get initialized => _initialized.future;

  /// How often the session changed through the restore, or through an email
  /// change link that waited for it. A link still waiting for [initialized]
  /// does not count these as newer than its own session.
  int _restoreSessionChanges = 0;

  /// How often [signOut] removed the session from this device. A redirect
  /// that started before one of them does not store its session.
  int _signOuts = 0;

  /// The outcomes of the latest redirects that carried a code or tokens, by
  /// that value, so a redirect delivered twice is handled once.
  final _redirectOutcomes = <String, Future<AuthSessionUrlResponse>>{};

  static const _redirectOutcomesKept = 8;

  /// The storage writes that have not completed yet, run one after the other
  /// so a later state cannot be overtaken by an earlier write.
  Future<void> _storageWrites = Future.value();

  /// How many of [_storageWrites] have not completed yet.
  int _pendingStorageWrites = 0;

  /// The zone the client was created in, which runs [_storageWrites], so that
  /// [dispose] can await them when a widget test queued them in its fake
  /// async zone.
  final Zone _zone = Zone.current;

  /// Whether the reserved `sb_flow_id` query parameter is appended to the
  /// redirect URL of pkce flows, so a callback can be matched to the flow that
  /// started it.
  ///
  /// Without it a callback is exchanged by trying the verifiers of the pending
  /// flows newest first, which costs a request per newer pending flow. The
  /// parameter only matters for flows that hand back no flow id, such as
  /// email OTP, password recovery and email change. Elsewhere pass the
  /// [OAuthResponse.flowId] of [getOAuthSignInUrl] or [getLinkIdentityUrl], or
  /// the [SSOResponse.flowId] of [getSSOSignInUrl], to [exchangeCodeForSession]
  /// instead.
  ///
  /// Defaults to false, because the [redirect URL allow
  /// list](https://supabase.com/docs/guides/auth/redirect-urls) is matched
  /// against the full URL: an entry without a wildcard stops matching once the
  /// parameter is appended, and the redirect falls back to your Site URL.
  final bool appendPkceFlowIdToRedirects;

  /// Whether [getSessionFromUrl] stores the session of a URL that carries an
  /// `access_token`, whatever the [AuthFlowType] of this client.
  ///
  /// The server sends these tokens for a flow that started without a code
  /// challenge, such as the implicit flow, an invite, or a link generated
  /// through the admin API. Nothing ties them to a flow started on this
  /// device, so anyone can send the user a link with the tokens of their own
  /// account and sign the app in to it. Defaults to false, which makes
  /// [getSessionFromUrl] throw for such a URL. Turn it on with
  /// [AuthFlowType.implicit], or when the app receives such links.
  final bool acceptImplicitTokens;

  /// Receive a notification every time an auth event happens.
  ///
  /// Every subscriber first receives an [AuthChangeEvent.initialSession] with
  /// the session at that moment, or `null` when there is none, once the
  /// session persisted by an earlier run has been restored. Earlier events are
  /// not replayed.
  ///
  /// Network errors (e.g. when the device is offline) are emitted as stream
  /// errors. You **must** supply an `onError` handler when calling `.listen()`,
  /// otherwise Dart will rethrow the error as an unhandled zone exception and
  /// crash the app.
  ///
  /// When the user is signed out because the session could not be recovered
  /// (e.g. an invalid or expired refresh token), an [AuthChangeEvent.signedOut]
  /// event is emitted as an [AuthSignedOut] whose `reason` is the matching
  /// [SignOutReason], so you can tell it apart from an explicit [signOut]
  /// without relying on the `onError` handler.
  ///
  /// ```dart
  /// supabase.auth.onAuthStateChange.listen(
  ///   (state) {
  ///     switch (state) {
  ///       case AuthSignedIn(:final session):
  ///         showHome(session.user);
  ///       case AuthSignedOut(:final reason):
  ///         showLogin(expired: reason == SignOutReason.sessionExpired);
  ///       default:
  ///         // The other events, see [AuthState] for the full list.
  ///     }
  ///   },
  ///   onError: (error, stackTrace) {
  ///     // Handle or log network / auth errors here.
  ///     // Omitting this handler causes an unhandled exception when the
  ///     // device has no connectivity and a token refresh is attempted.
  ///   },
  /// );
  /// ```
  Stream<AuthState> get onAuthStateChange =>
      _withInitialSession(_onAuthStateChangeController.stream, sync: false);

  /// Don't use this, it's for internal use only.
  @internal
  Stream<AuthState> get onAuthStateChangeSync =>
      _withInitialSession(_onAuthStateChangeControllerSync.stream, sync: true);

  /// Wraps [events] so that every subscriber first receives an
  /// [AuthChangeEvent.initialSession] with the session at that moment.
  ///
  /// The initial event waits for [initialized], so a subscriber that arrives
  /// while the persisted session is still being read gets the restored session
  /// rather than a null that is about to change. Events that fire in the
  /// meantime are held back until then, so the initial event stays first.
  Stream<AuthState> _withInitialSession(
    Stream<AuthState> events, {
    required bool sync,
  }) {
    return Stream.multi((controller) {
      var initialSent = false;
      final held = <void Function()>[];

      void forward(void Function() deliver) {
        if (initialSent) {
          deliver();
        } else {
          held.add(deliver);
        }
      }

      final subscription = events.listen(
        (state) => forward(() => controller.addSync(state)),
        onError: (Object error, StackTrace stackTrace) =>
            forward(() => controller.addErrorSync(error, stackTrace)),
        onDone: () => forward(controller.closeSync),
      );
      controller.onCancel = subscription.cancel;

      void sendInitial() {
        if (controller.isClosed) {
          return;
        }
        initialSent = true;
        controller.addSync(AuthInitialSession(currentSession));
        for (final deliver in held) {
          deliver();
        }
        held.clear();
      }

      // A completed future runs its callbacks in the zone it was created in,
      // which is not the subscriber's zone under a fake async clock, so the
      // initial event is scheduled directly once the restore is done.
      if (!_initialized.isCompleted) {
        unawaited(_initialized.future.then((_) => sendInitial()));
      } else if (sync) {
        sendInitial();
      } else {
        scheduleMicrotask(sendInitial);
      }
    }, isBroadcast: true);
  }

  final AuthFlowType _flowType;

  final bool _persistSession;

  /// Configures how a token refresh that never reached the service is retried.
  final SupabaseRetryOptions retryOptions;

  /// Proxy to the web BroadcastChannel API. Should be null on non-web
  /// platforms.
  BroadcastChannel? _broadcastChannel;

  StreamSubscription<dynamic>? _broadcastChannelSubscription;

  /// The headers sent with every request, as an unmodifiable view.
  ///
  /// Pass headers to the constructor instead of mutating them here. A client
  /// managed by a `SupabaseClient` gets its headers replaced through the
  /// internal [replaceHeaders] when `SupabaseClient.headers` is assigned.
  Map<String, String> get headers => Map.unmodifiable(_headers);

  /// Sets an HTTP header for subsequent requests.
  ///
  /// The header is shared with [admin], so its requests carry it as well.
  /// Returns this for method chaining. On a client managed by a
  /// `SupabaseClient`, assign `SupabaseClient.headers` instead, so that every
  /// client gets the header.
  ///
  /// ```dart
  /// auth.setHeader('x-custom-header', 'value');
  /// ```
  AuthClient setHeader(String key, String value) {
    _headers[key] = value;
    return this;
  }

  /// Replaces the request headers with [newHeaders].
  ///
  /// The map is shared with [admin], so its requests pick up the new headers
  /// as well.
  @internal
  void replaceHeaders(Map<String, String> newHeaders) {
    _headers
      ..clear()
      ..addAll(newHeaders);
  }

  /// Returns the current logged in user, associated to [currentSession] if any;
  User? get currentUser => _currentSession?.user;

  /// Returns the current session, if any;
  Session? get currentSession => _currentSession;

  /// Returns the current session, refreshing it on demand when the access
  /// token has expired.
  ///
  /// Where the synchronous [currentSession] getter returns whatever session is
  /// stored, even one whose access token has already expired, this returns a
  /// session whose access token is guaranteed to be valid when it resolves: a
  /// still-valid session is returned as-is, while an expired one is refreshed
  /// first. If a refresh is already in flight, the expired session waits for it
  /// to settle instead of starting another one.
  ///
  /// Returns `null` when there is no session. Throws an [AuthException] when an
  /// expired session cannot be refreshed, unless its access token is still
  /// within its real validity window, in which case the still-valid session is
  /// returned. An expired session without a refresh token is signed out and
  /// throws an [AuthSessionMissingException].
  Future<Session?> getSession() async {
    final session = _currentSession;
    if (session == null) {
      return null;
    }

    if (!session.isExpired) {
      return session;
    }

    final refreshToken = session.refreshToken;
    if (refreshToken == null) {
      if (!session.isExpiredWithoutMargin) {
        return session;
      }
      _removeSession();
      notifyAllSubscribers(
        AuthChangeEvent.signedOut,
        signOutReason: SignOutReason.sessionExpired,
      );
      throw AuthSessionMissingException(
        message: 'The session has expired and has no refresh token.',
      );
    }

    try {
      // Concurrent callers share a single refresh through the same
      // de-duplication used by [refreshSession], so an expired session's
      // refresh token is only spent once.
      return await _callRefreshToken(refreshToken);
    } on AuthException {
      final current = _currentSession;
      if (current != null && !current.isExpiredWithoutMargin) {
        return current;
      }
      rethrow;
    }
  }

  /// Returns the session [getSession] resolves to, for a request made on
  /// behalf of the signed in user.
  ///
  /// Throws an [AuthSessionMissingException] when nobody is signed in.
  Future<Session> _userSession() async {
    final session = await getSession();
    if (session == null) {
      throw AuthSessionMissingException();
    }
    return session;
  }

  Future<String> _userAccessToken() async => (await _userSession()).accessToken;

  /// Whether the current session is [sentFor] or a refresh of it. Without a
  /// `session_id` claim on either access token, a refresh can only be told
  /// apart from a new sign-in by the user, so the same user counts as the
  /// same session.
  bool _isSessionIssuedForCurrent(Session sentFor) {
    final current = currentSession;
    if (_isSameServerSession(sentFor, current)) return true;
    return current != null &&
        _sessionIdOf(sentFor) == null &&
        _sessionIdOf(current) == null &&
        sentFor.user.id == current.user.id;
  }

  Session _saveSessionIssuedFor(
    Session sentFor,
    Session issued,
    AuthChangeEvent event,
  ) {
    if (!_isSessionIssuedForCurrent(sentFor)) {
      throw AuthSessionMissingException(
        message:
            'The request succeeded, but its session was not stored because '
            'the signed in session changed while it was in flight',
      );
    }
    _saveSession(issued);
    notifyAllSubscribers(event);
    return issued;
  }

  /// Creates a new anonymous user.
  ///
  /// Returns the new session, whose access token carries an `is_anonymous`
  /// claim set to true.
  Future<Session> signInAnonymously({
    Map<String, dynamic>? data,
    String? captchaToken,
  }) async {
    final response = await _fetch.requestWithResponse(
      '$_url/signup',
      HttpMethod.post,
      options: AuthRequestOptions(
        headers: _headers,
        body: {
          'data': data ?? {},
          'gotrue_meta_security': {'captcha_token': captchaToken},
        },
      ),
    );

    final session = _sessionFromResponse(response);
    _saveSession(session);
    notifyAllSubscribers(AuthChangeEvent.signedIn);
    return session;
  }

  /// Creates a new user.
  ///
  /// Be aware that if a user account exists in the system you may get back an
  /// error message that attempts to hide this information from the user. This
  /// method has support for PKCE via email signups. The PKCE flow cannot be
  /// used when autoconfirm is enabled.
  ///
  /// Returns a logged-in session if the server has "autoconfirm" ON, but only a
  /// user if the server has "autoconfirm" OFF
  ///
  /// [email] is the user's email address
  ///
  /// [phone] is the user's phone number WITH international prefix
  ///
  /// [password] is the password of the user
  ///
  /// [data] sets [User.userMetadata] without an extra call to [updateUser]
  ///
  /// [channel] Messaging channel to use (e.g. whatsapp or sms). When it is
  /// left out, Auth sends an SMS.
  Future<AuthResponse> signUp({
    String? email,
    String? phone,
    required String password,
    String? emailRedirectTo,
    Map<String, dynamic>? data,
    String? captchaToken,
    OtpChannel? channel,
  }) async {
    assert(
      (email != null && phone == null) || (email == null && phone != null),
      'You must provide either an email or phone number',
    );

    final Map<String, dynamic> response;
    final sentAt = clock.now();
    final pkceFlow = email != null ? await _startPKCEFlow() : null;

    if (email != null) {
      final body = await _sendPKCEFlowRequest(
        pkceFlow?.flowId,
        () => _fetch.request(
          '$_url/signup',
          HttpMethod.post,
          options: AuthRequestOptions(
            headers: _headers,
            redirectTo: _maybeAppendFlowIdToRedirect(
              emailRedirectTo,
              pkceFlow?.flowId,
            ),
            body: {
              'email': email,
              'password': password,
              'data': data,
              'gotrue_meta_security': {'captcha_token': captchaToken},
              'code_challenge': pkceFlow?.codeChallenge,
              'code_challenge_method': pkceFlow != null ? 's256' : null,
            },
          ),
        ),
      );
      response = jsonObject(body, description: 'the response body');
    } else if (phone != null) {
      final body = {
        'phone': phone,
        'password': password,
        'data': data,
        'gotrue_meta_security': {'captcha_token': captchaToken},
        'channel': ?channel?.name,
      };
      final fetchOptions = AuthRequestOptions(headers: _headers, body: body);
      response = await _fetch.requestObject(
        '$_url/signup',
        HttpMethod.post,
        options: fetchOptions,
      );
    } else {
      throw AuthException(
        'You must provide either an email or phone number and a password',
      );
    }

    final authResponse = AuthResponse.fromJson(response, receivedAt: sentAt);

    final session = authResponse.session;
    if (session != null) {
      _saveSession(session);
      notifyAllSubscribers(AuthChangeEvent.signedIn);
      if (pkceFlow != null) {
        await _discardPKCEFlow(pkceFlow.flowId);
      }
    }

    return authResponse;
  }

  /// Log in an existing user with an email and password or phone and password.
  ///
  /// Returns the new session.
  Future<Session> signInWithPassword({
    String? email,
    String? phone,
    required String password,
    String? captchaToken,
  }) async {
    final ({dynamic body, Response response, DateTime sentAt}) response;

    if (email != null) {
      response = await _fetch.requestWithResponse(
        '$_url/token',
        HttpMethod.post,
        options: AuthRequestOptions(
          headers: _headers,
          body: {
            'email': email,
            'password': password,
            'gotrue_meta_security': {'captcha_token': captchaToken},
          },
          query: {'grant_type': 'password'},
        ),
      );
    } else if (phone != null) {
      response = await _fetch.requestWithResponse(
        '$_url/token',
        HttpMethod.post,
        options: AuthRequestOptions(
          headers: _headers,
          body: {
            'phone': phone,
            'password': password,
            'gotrue_meta_security': {'captcha_token': captchaToken},
          },
          query: {'grant_type': 'password'},
        ),
      );
    } else {
      throw AuthException(
        'You must provide either an email, phone number, a third-party '
        'provider or OpenID Connect.',
      );
    }

    final session = _sessionFromResponse(response);
    _saveSession(session);
    notifyAllSubscribers(AuthChangeEvent.signedIn);
    return session;
  }

  /// Generates a link to log in an user via a third-party provider.
  Future<OAuthResponse> getOAuthSignInUrl({
    required OAuthProvider provider,
    String? redirectTo,
    String? scopes,
    Map<String, String>? queryParameters,
  }) async {
    final urlResponse = await _getUrlForProvider(
      provider,
      url: '$_url/authorize',
      redirectTo: redirectTo,
      scopes: scopes,
      queryParameters: queryParameters,
    );
    return OAuthResponse(
      provider: provider,
      url: urlResponse.url,
      flowId: urlResponse.flowId,
    );
  }

  /// Verifies the PKCE code verifier and retrieves a session.
  ///
  /// Emits [AuthChangeEvent.signedIn], unless the code was issued by
  /// [resetPasswordForEmail], which emits [AuthChangeEvent.passwordRecovery],
  /// or by an email change through [updateUser] or an identity link through
  /// [getLinkIdentityUrl], which emit [AuthChangeEvent.userUpdated] when this
  /// client already held a session of that user, and
  /// [AuthChangeEvent.signedIn] otherwise.
  ///
  /// An email change or identity link code waits for [initialized] before its
  /// session is stored. When the client signs in or out during that wait,
  /// this throws an [AuthException] and the session is not stored.
  ///
  /// Without a [flowId] the verifiers of the pending PKCE flows are tried
  /// newest first, moving on while the server answers that the verifier does
  /// not match the code. A flow expires an hour after it started.
  ///
  /// With a [flowId] only the verifier of that flow is used, and this throws
  /// when it is gone, because it expired, was evicted, already used, or created
  /// on another device. [getOAuthSignInUrl] and [getLinkIdentityUrl] return it
  /// as [OAuthResponse.flowId], [getSSOSignInUrl] as [SSOResponse.flowId], and
  /// with [appendPkceFlowIdToRedirects] enabled it also arrives on the callback
  /// URL as the reserved `sb_flow_id` query parameter, which
  /// [getSessionFromUrl] reads for you. The flow is removed when the server
  /// reports that it expired or that its verifier does not match. Any other
  /// failure keeps it so the exchange can be retried.
  Future<AuthSessionUrlResponse> exchangeCodeForSession(
    String authCode, {
    String? flowId,
  }) => _exchangeCodeForSession(authCode, flowId: flowId);

  Future<AuthSessionUrlResponse> _exchangeCodeForSession(
    String authCode, {
    String? flowId,
    bool storeSession = true,
  }) async {
    final signOutsBefore = _signOuts;
    final pkceVerifierStore = _pkceVerifierStore;
    if (pkceVerifierStore == null) {
      throw AuthException(
        'Exchanging a code needs the asyncStorage the pkce flow keeps its '
        'code verifiers in.',
      );
    }

    final requestedFlowId = PKCEVerifierStore.validateFlowId(flowId);
    if (flowId != null && requestedFlowId == null) {
      // Told apart from a missing verifier so the message points at the
      // callback URL rather than at storage. Bounded because the id comes
      // from that URL.
      throw AuthException(
        'PKCE flow id is not a valid flow id: ${_bounded(flowId)}',
      );
    }

    final (:flow, :response) = requestedFlowId == null
        ? await _exchangeWithPendingFlows(pkceVerifierStore, authCode)
        : await _exchangeWithFlow(
            pkceVerifierStore,
            authCode,
            flowId: requestedFlowId,
          );
    final redirectType = flow.purpose;

    final session = _sessionFromResponse(response);
    if (storeSession) {
      await _storeRedirectSession(redirectType, session, signOutsBefore);
    }

    return AuthSessionUrlResponse(session: session, redirectType: redirectType);
  }

  /// Exchanges [authCode] with the verifier of the pending flow [flowId] and
  /// removes the flow when the exchange succeeds or the server rejects the
  /// flow.
  Future<({PendingPKCEFlow flow, _FetchResult response})> _exchangeWithFlow(
    PKCEVerifierStore pkceVerifierStore,
    String authCode, {
    required String flowId,
  }) async {
    final flow = await pkceVerifierStore.retrieve(flowId);
    if (flow == null) {
      throw AuthException('Code verifier could not be found in local storage.');
    }
    final _FetchResult response;
    try {
      response = await _requestPKCESession(authCode, flow.verifier);
    } on AuthApiException catch (error) {
      if (_rejectsFlow(error)) {
        await _discardPKCEFlow(flowId);
      }
      rethrow;
    }
    await pkceVerifierStore.remove(flow);
    return (flow: flow, response: response);
  }

  /// Exchanges [authCode] with the verifiers of the pending flows, newest
  /// first, moving on to the next older flow while the server rejects the
  /// verifier with [ErrorCode.badCodeVerifier]. The server keeps the code
  /// until an exchange succeeds, so a wrong verifier does not spend it.
  ///
  /// Removes the flow that succeeds. A failure removes none of them.
  Future<({PendingPKCEFlow flow, _FetchResult response})>
  _exchangeWithPendingFlows(
    PKCEVerifierStore pkceVerifierStore,
    String authCode,
  ) async {
    final flows = await pkceVerifierStore.pending();
    if (flows.isEmpty) {
      throw AuthException('Code verifier could not be found in local storage.');
    }
    final removalsBefore = _pkceVerifierRemovals;
    late AuthApiException rejection;
    late StackTrace rejectionStackTrace;
    for (final flow in flows) {
      // A sign out during the search removed every pending flow, so the
      // verifiers read before it must not complete one of them.
      if (_pkceVerifierRemovals != removalsBefore) {
        break;
      }
      try {
        final response = await _requestPKCESession(authCode, flow.verifier);
        await pkceVerifierStore.remove(flow);
        return (flow: flow, response: response);
      } on AuthApiException catch (error, stackTrace) {
        if (error.statusCode != 400 ||
            error.errorCode != ErrorCode.badCodeVerifier.code) {
          rethrow;
        }
        rejection = error;
        rejectionStackTrace = stackTrace;
      }
    }
    Error.throwWithStackTrace(rejection, rejectionStackTrace);
  }

  Future<_FetchResult> _requestPKCESession(
    String authCode,
    String codeVerifier,
  ) => _fetch.requestWithResponse(
    '$_url/token',
    HttpMethod.post,
    options: AuthRequestOptions(
      headers: _headers,
      body: {'auth_code': authCode, 'code_verifier': codeVerifier},
      query: {'grant_type': 'pkce'},
    ),
  );

  /// Starts a PKCE flow by generating a code verifier and persisting it in a
  /// slot of its own, and returns the derived code challenge together with the
  /// id of the flow it belongs to.
  ///
  /// Returns `null` when the client is not using the PKCE flow. The [purpose]
  /// is stored with the verifier and decides the event the flow emits once
  /// [exchangeCodeForSession] completes it.
  Future<({String codeChallenge, String flowId})?> _startPKCEFlow({
    AuthRedirectType purpose = AuthRedirectType.signIn,
  }) async {
    if (_flowType != AuthFlowType.pkce) {
      return null;
    }
    final codeVerifier = generatePKCEVerifier();
    final flowId = PKCEVerifierStore.generateFlowId();
    final evicted = await _pkceVerifierStore!.store(
      flowId: flowId,
      verifier: codeVerifier,
      purpose: purpose,
    );
    for (final evictedFlowId in evicted) {
      authLogger.warning(
        'Evicted the oldest pending PKCE verifier to start a new flow, '
        'flow id: $evictedFlowId',
      );
    }
    return (codeChallenge: generatePKCEChallenge(codeVerifier), flowId: flowId);
  }

  /// Sends [request], the request that hands the code challenge of the PKCE
  /// flow [flowId] to the server, and discards the flow's verifier when it
  /// fails.
  ///
  /// Without that, a failed request, a rate limited second email for example,
  /// would leave its verifier as the most recent flow and break the link of
  /// an earlier email that was sent. When the request never got an answer,
  /// or a 5xx that a gateway may have sent after the server sent the email,
  /// the verifier is kept unless [sendsEmail] is false, in which case nothing
  /// could ever use it.
  Future<T> _sendPKCEFlowRequest<T>(
    String? flowId,
    Future<T> Function() request, {
    bool sendsEmail = true,
  }) async {
    try {
      return await request();
    } catch (error) {
      if (flowId != null && (!sendsEmail || error is! AuthRetryableException)) {
        await _discardPKCEFlow(flowId);
      }
      rethrow;
    }
  }

  /// Discards the verifier of the PKCE flow [flowId], which no redirect will
  /// complete, logging instead of throwing when the storage fails.
  Future<void> _discardPKCEFlow(String flowId) async {
    try {
      await _pkceVerifierStore!.discard(flowId);
    } catch (error, stackTrace) {
      authLogger.warning(
        'Could not discard the PKCE verifier of flow $flowId',
        error,
        stackTrace,
      );
    }
  }

  /// Whether [error] shows that the server matched the auth code to a flow
  /// that can no longer complete.
  static bool _rejectsFlow(AuthApiException error) =>
      error.errorCode == ErrorCode.flowStateExpired.code ||
      error.errorCode == ErrorCode.badCodeVerifier.code;

  /// Stores [session] from a [redirectType] link and emits its event.
  ///
  /// An email change or identity link waits for [initialized] first, so its
  /// event is decided against the session restored from storage rather than
  /// against none. A sign-in or sign-out during that wait is newer than
  /// [session], which is then not stored, and this throws. The restore, and
  /// other such links that waited for it, do not count as newer.
  ///
  /// When [signOut] removed the session since [signOutsBefore], the user
  /// signed out after the link was opened, so this throws instead.
  Future<void> _storeRedirectSession(
    AuthRedirectType redirectType,
    Session session,
    int signOutsBefore,
  ) async {
    _throwIfSignedOutSince(signOutsBefore, session);
    if (!_changesUser(redirectType) || _initialized.isCompleted) {
      final event = _eventOf(redirectType, session);
      _saveSession(session);
      notifyAllSubscribers(event);
      return;
    }
    final versionBeforeWait = _sessionVersion;
    final restoreChangesBeforeWait = _restoreSessionChanges;
    await initialized;
    if (_isDisposed) throw AuthException('Disposed');
    _throwIfSignedOutSince(signOutsBefore, session);
    final newerChanges =
        _sessionVersion -
        versionBeforeWait -
        (_restoreSessionChanges - restoreChangesBeforeWait);
    if (newerChanges != 0) {
      throw AuthException(
        'The client signed in or out while the link waited for the restored '
        'session, so the session of the link was not stored.',
      );
    }
    final event = _eventOf(redirectType, session);
    _countAsRestoreChange(() => _saveSession(session));
    notifyAllSubscribers(event);
  }

  /// Throws when [signOut] removed the session since [signOutsBefore],
  /// revoking [session], which the user then signed out of, in the
  /// background, unless a later delivery of the link stored it.
  void _throwIfSignedOutSince(int signOutsBefore, Session session) {
    if (_signOuts != signOutsBefore) {
      if (_currentSession?.accessToken != session.accessToken) {
        unawaited(_revokeRemovedSessionOrLog(session));
      }
      throw AuthException(
        'The user signed out after the link was opened, so the session of '
        'the link was not stored.',
      );
    }
  }

  /// Cancels the redirects in flight, after [signOut] removed the session
  /// from this device.
  void _cancelRedirects() {
    _signOuts++;
  }

  /// Returns the kept outcome of the redirect [key], or runs [handle] and
  /// keeps its outcome when it stores the session, forgetting the oldest
  /// outcome beyond [_redirectOutcomesKept].
  Future<AuthSessionUrlResponse> _redirectOutcome(
    String key,
    Future<AuthSessionUrlResponse> Function() handle, {
    required bool storeSession,
  }) {
    final kept = _redirectOutcomes[key];
    if (kept != null) return kept;
    if (!storeSession) return handle();
    final outcome = handle();
    _redirectOutcomes[key] = outcome;
    if (_redirectOutcomes.length > _redirectOutcomesKept) {
      final oldest = _redirectOutcomes.keys.first;
      _redirectOutcomes.removeWhere((existing, _) => existing == oldest);
    }
    return outcome;
  }

  /// Runs [change], counting the session changes it makes in
  /// [_restoreSessionChanges].
  T _countAsRestoreChange<T>(T Function() change) {
    final versionBefore = _sessionVersion;
    final result = change();
    _restoreSessionChanges += _sessionVersion - versionBefore;
    return result;
  }

  /// The event that saving [session] from a [redirectType] link emits, read
  /// before [session] replaces the current one.
  ///
  /// An email change or identity link updates the user only on a client that
  /// already held a session of that user. On a client without one, or with
  /// another user's, the link signs [session] in.
  AuthChangeEvent _eventOf(AuthRedirectType redirectType, Session session) =>
      switch (redirectType) {
        AuthRedirectType.signIn => AuthChangeEvent.signedIn,
        AuthRedirectType.passwordRecovery => AuthChangeEvent.passwordRecovery,
        AuthRedirectType.emailChange || AuthRedirectType.linkIdentity =>
          _currentSession?.user.id == session.user.id
              ? AuthChangeEvent.userUpdated
              : AuthChangeEvent.signedIn,
      };

  static bool _changesUser(AuthRedirectType redirectType) =>
      redirectType == AuthRedirectType.emailChange ||
      redirectType == AuthRedirectType.linkIdentity;

  /// Caps untrusted input echoed back in an exception message to the longest
  /// flow id the store accepts.
  static String _bounded(String value) =>
      value.length <= 64 ? value : '${value.substring(0, 64)}...';

  /// Appends the flow id to [redirectTo] so the callback can be matched to the
  /// verifier stored for its flow, when [appendPkceFlowIdToRedirects] allows
  /// it.
  String? _maybeAppendFlowIdToRedirect(String? redirectTo, String? flowId) {
    if (redirectTo == null || flowId == null || !appendPkceFlowIdToRedirects) {
      return redirectTo;
    }
    return appendPKCEFlowIdToRedirect(redirectTo, flowId);
  }

  /// Allows signing in with an ID token issued by supported providers. Common
  /// supported providers include Apple, Google, Facebook, Kakao, and Keycloak.
  /// The [idToken] is verified for validity and a new session is established.
  ///
  /// If the ID token contains an `at_hash` claim, then [accessToken] must be
  /// provided to compare its hash with the value in the ID token.
  ///
  /// If the ID token contains a `nonce` claim, then [nonce] must be
  /// provided to compare its hash with the value in the ID token.
  ///
  /// [captchaToken] is the verification token received when the user
  /// completes the captcha on the app.
  Future<Session> signInWithIdToken({
    required OAuthProvider provider,
    required String idToken,
    String? accessToken,
    String? nonce,
    String? captchaToken,
  }) async {
    final response = await _fetch.requestWithResponse(
      '$_url/token',
      HttpMethod.post,
      options: AuthRequestOptions(
        headers: _headers,
        body: {
          'provider': provider.name,
          'id_token': idToken,
          'nonce': nonce,
          'gotrue_meta_security': {'captcha_token': captchaToken},
          'access_token': accessToken,
        },
        query: {'grant_type': 'id_token'},
      ),
    );

    final session = _sessionFromResponse(response);
    _saveSession(session);
    notifyAllSubscribers(AuthChangeEvent.signedIn);
    return session;
  }

  /// Signs in a user by verifying a message signed with their Web3 wallet.
  ///
  /// Supports Ethereum (Sign-In with Ethereum) and Solana (Sign-In with
  /// Solana), both of which derive from the EIP-4361 standard.
  ///
  /// Wallet interaction and message signing are performed by the caller using
  /// their wallet library of choice. Provide the signed [message] together with
  /// its [signature]. For [Web3Chain.ethereum] the signature is a hex encoded
  /// string, for [Web3Chain.solana] it is a base64url encoded string.
  ///
  /// [captchaToken] is the verification token received when the user
  /// completes the captcha on the app.
  ///
  /// See also https://eips.ethereum.org/EIPS/eip-4361
  Future<Session> signInWithWeb3({
    required Web3Chain chain,
    required String message,
    required String signature,
    String? captchaToken,
  }) async {
    final response = await _fetch.requestWithResponse(
      '$_url/token',
      HttpMethod.post,
      options: AuthRequestOptions(
        headers: _headers,
        body: {
          'chain': chain.name,
          'message': message,
          'signature': signature,
          if (captchaToken != null)
            'gotrue_meta_security': {'captcha_token': captchaToken},
        },
        query: {'grant_type': 'web3'},
      ),
    );

    final session = _sessionFromResponse(response);
    _saveSession(session);
    notifyAllSubscribers(AuthChangeEvent.signedIn);
    return session;
  }

  /// Log in a user using magiclink or a one-time password (OTP).
  ///
  /// If the `{{ .ConfirmationURL }}` variable is specified in the email
  /// template, a magiclink will be sent.
  ///
  /// If the `{{ .Token }}` variable is specified in the email template, an OTP
  /// will be sent.
  ///
  /// If you're using phone sign-ins, only an OTP will be sent. You won't be
  /// able to send a magiclink for phone sign-ins.
  ///
  /// If [shouldCreateUser] is set to false, this method will not create a new
  /// user. Defaults to true.
  ///
  /// [emailRedirectTo] can be used to specify the redirect URL embedded in the
  /// email link
  ///
  /// [data] can be used to set the user's metadata, which maps to the
  /// `auth.users.user_metadata` column.
  ///
  /// [captchaToken] Verification token received when the user completes the
  /// captcha on the site.
  ///
  /// [channel] Messaging channel to use (e.g. whatsapp or sms). When it is
  /// left out, Auth sends an SMS.
  ///
  /// For phone sign-ins the returned [SignInWithOtpResponse.messageId] holds
  /// the id of the message the SMS provider sent.
  Future<SignInWithOtpResponse> signInWithOtp({
    String? email,
    String? phone,
    String? emailRedirectTo,
    bool? shouldCreateUser,
    Map<String, dynamic>? data,
    String? captchaToken,
    OtpChannel? channel,
  }) async {
    if (email != null) {
      final pkceFlow = await _startPKCEFlow();
      await _sendPKCEFlowRequest(
        pkceFlow?.flowId,
        () => _fetch.request(
          '$_url/otp',
          HttpMethod.post,
          options: AuthRequestOptions(
            headers: _headers,
            redirectTo: _maybeAppendFlowIdToRedirect(
              emailRedirectTo,
              pkceFlow?.flowId,
            ),
            body: {
              'email': email,
              'data': data ?? {},
              'create_user': shouldCreateUser ?? true,
              'gotrue_meta_security': {'captcha_token': captchaToken},
              'code_challenge': pkceFlow?.codeChallenge,
              'code_challenge_method': pkceFlow != null ? 's256' : null,
            },
          ),
        ),
      );
      return const SignInWithOtpResponse();
    }
    if (phone != null) {
      final body = {
        'phone': phone,
        'data': data ?? {},
        'create_user': shouldCreateUser ?? true,
        'gotrue_meta_security': {'captcha_token': captchaToken},
        'channel': ?channel?.name,
      };
      final fetchOptions = AuthRequestOptions(headers: _headers, body: body);

      final response = await _fetch.request(
        '$_url/otp',
        HttpMethod.post,
        options: fetchOptions,
      );
      return SignInWithOtpResponse(
        messageId: response is Map<String, dynamic>
            ? response.field('message_id')
            : null,
      );
    }
    throw AuthException(
      'You must provide either an email, phone number, a third-party provider '
      'or OpenID Connect.',
    );
  }

  /// Log in a user given a User supplied OTP received via mobile.
  ///
  /// [phone] is the user's phone number WITH international prefix
  ///
  /// [token] is the token that user was sent to their mobile phone
  ///
  /// [tokenHash] is the token used in an email link
  ///
  /// Once a session is issued, [AuthChangeEvent.signedIn] is emitted, except
  /// for [OtpType.recovery], which emits [AuthChangeEvent.passwordRecovery],
  /// and [OtpType.emailChange] and [OtpType.phoneChange], which emit
  /// [AuthChangeEvent.userUpdated].
  Future<AuthResponse> verifyOTP({
    String? email,
    String? phone,
    String? token,
    required OtpType type,
    String? redirectTo,
    String? captchaToken,
    String? tokenHash,
  }) async {
    // For recovery type with tokenHash, only tokenHash and type are required
    final isRecoveryWithTokenHash =
        type == OtpType.recovery && tokenHash != null;

    if (!isRecoveryWithTokenHash) {
      assert(
        ((email != null && phone == null) ||
                (email == null && phone != null)) ||
            (tokenHash != null),
        '`email` or `phone` needs to be specified.',
      );
      assert(
        token != null || tokenHash != null,
        '`token` or `tokenHash` needs to be specified.',
      );
    } else {
      // For recovery with tokenHash, email/phone should not be provided
      assert(
        email == null && phone == null,
        'For recovery type with tokenHash, only tokenHash and type should be '
        'provided.',
      );
    }

    final body = {
      // For recovery type with tokenHash, exclude email/phone
      if (!isRecoveryWithTokenHash && email != null) 'email': email,
      if (!isRecoveryWithTokenHash && phone != null) 'phone': phone,
      'token': ?token,
      'type': type.snakeCase,
      'redirect_to': redirectTo,
      'gotrue_meta_security': {'captcha_token': captchaToken},
      'token_hash': ?tokenHash,
    };
    final fetchOptions = AuthRequestOptions(headers: _headers, body: body);
    final sentAt = clock.now();
    final response = await _fetch.requestObject(
      '$_url/verify',
      HttpMethod.post,
      options: fetchOptions,
    );

    final authResponse = AuthResponse.fromJson(response, receivedAt: sentAt);

    // A secure email or phone change verifies in two steps: the server accepts
    // the first OTP without returning a session and only issues one once the
    // second OTP is verified. In that case there is nothing to persist yet, so
    // return the intermediate response instead of treating it as an error.
    final session = authResponse.session;
    if (session != null) {
      _saveSession(session);
      notifyAllSubscribers(switch (type) {
        OtpType.recovery => AuthChangeEvent.passwordRecovery,
        OtpType.emailChange ||
        OtpType.phoneChange => AuthChangeEvent.userUpdated,
        OtpType.sms ||
        OtpType.signup ||
        OtpType.invite ||
        OtpType.magiclink ||
        OtpType.email => AuthChangeEvent.signedIn,
      });
    }

    return authResponse;
  }

  /// Obtains a URL to perform a single-sign on using an enterprise Identity
  /// Provider. The redirect URL is implementation and SSO protocol specific.
  ///
  /// You can use it by providing a SSO domain. Typically you can extract this
  /// domain by asking users for their email address. If this domain is
  /// registered on the Auth instance the redirect will use that organization's
  /// currently active SSO Identity Provider for the login.
  ///
  /// If you have built an organization-specific login page, you can use the
  /// organization's SSO Identity Provider UUID directly instead.
  ///
  /// Returns the identity provider's authorization URL and the id of the PKCE
  /// flow it started. Open the URL in a browser to continue the flow, or call
  /// `signInWithSSO` from `supabase_flutter` to have the browser launched for
  /// you.
  Future<SSOResponse> getSSOSignInUrl({
    String? providerId,
    String? domain,
    String? redirectTo,
    String? captchaToken,
  }) async {
    assert(
      providerId != null || domain != null,
      'providerId or domain has to be provided.',
    );

    final pkceFlow = await _startPKCEFlow();

    return _sendPKCEFlowRequest(pkceFlow?.flowId, sendsEmail: false, () async {
      final response = await _fetch.request(
        '$_url/sso',
        HttpMethod.post,
        options: AuthRequestOptions(
          body: {
            'provider_id': ?providerId,
            'domain': ?domain,
            'redirect_to': ?_maybeAppendFlowIdToRedirect(
              redirectTo,
              pkceFlow?.flowId,
            ),
            if (captchaToken != null)
              'gotrue_meta_security': {'captcha_token': captchaToken},
            'skip_http_redirect': true,
            'code_challenge': pkceFlow?.codeChallenge,
            'code_challenge_method': pkceFlow != null ? 's256' : null,
          },
          headers: _headers,
        ),
      );
      return SSOResponse(
        url: Uri.parse(_urlFromResponse(response)),
        flowId: pkceFlow?.flowId,
      );
    });
  }

  /// Returns a new session, regardless of expiry status. Takes in an optional
  /// [refreshToken]. If not provided, then refreshSession() will attempt to
  /// retrieve it from the current session. If no refresh token is available
  /// (neither provided nor in current session), an error will be thrown.
  Future<Session> refreshSession([String? refreshToken]) async {
    authLogger.fine('Refresh session');

    final currentSessionRefreshToken =
        refreshToken ?? _currentSession?.refreshToken;

    if (currentSessionRefreshToken == null) {
      authLogger.fine("Can't refresh session, no refresh token found.");
      throw AuthSessionMissingException();
    }

    return await _callRefreshToken(currentSessionRefreshToken);
  }

  /// Sends a reauthentication OTP to the user's email or phone number.
  ///
  /// Requires the user to be signed-in.
  Future<void> reauthenticate() async {
    final options = AuthRequestOptions(
      headers: _headers,
      jwt: await _userAccessToken(),
    );

    await _fetch.request(
      '$_url/reauthenticate',
      HttpMethod.get,
      options: options,
    );
  }

  /// Resends an existing signup confirmation email, email change email, SMS OTP
  /// or phone change OTP.
  ///
  /// For [type] of [OtpType.signup] or [OtpType.emailChange] [email] must be
  /// provided, and for [type] or [OtpType.sms] or [OtpType.phoneChange],
  /// [phone] must be provided
  Future<ResendResponse> resend({
    String? email,
    String? phone,
    required OtpType type,
    String? emailRedirectTo,
    String? captchaToken,
  }) async {
    assert(
      (email != null && phone == null) || (email == null && phone != null),
      '`email` or `phone` needs to be specified.',
    );
    if (email != null) {
      assert(
        [OtpType.signup, OtpType.emailChange].contains(type),
        'email must be provided for type ${type.name}',
      );
    }
    if (phone != null) {
      assert(
        [OtpType.sms, OtpType.phoneChange].contains(type),
        'phone must be provided for type ${type.name}',
      );
    }

    final pkceFlow = email != null
        ? await _startPKCEFlow(
            purpose: type == OtpType.emailChange
                ? AuthRedirectType.emailChange
                : AuthRedirectType.signIn,
          )
        : null;

    final body = {
      'email': ?email,
      'phone': ?phone,
      'type': type.snakeCase,
      'gotrue_meta_security': {'captcha_token': captchaToken},
      if (email != null) ...{
        'code_challenge': pkceFlow?.codeChallenge,
        'code_challenge_method': pkceFlow != null ? 's256' : null,
      },
    };

    final options = AuthRequestOptions(
      headers: _headers,
      body: body,
      redirectTo: _maybeAppendFlowIdToRedirect(
        emailRedirectTo,
        pkceFlow?.flowId,
      ),
    );

    final responseBody = await _sendPKCEFlowRequest(
      pkceFlow?.flowId,
      () => _fetch.request('$_url/resend', HttpMethod.post, options: options),
    );
    final response = jsonObject(responseBody, description: 'the response body');

    return ResendResponse(messageId: response.field('message_id'));
  }

  /// Gets the current user details from current session or custom [jwt]
  Future<UserResponse> getUser([String? jwt]) async {
    final options = AuthRequestOptions(
      headers: _headers,
      jwt: jwt ?? await _userAccessToken(),
    );
    final response = await _fetch.requestObject(
      '$_url/user',
      HttpMethod.get,
      options: options,
    );
    return UserResponse.fromJson(response);
  }

  /// Updates user data, if there is a logged in user.
  Future<UserResponse> updateUser(
    UserAttributes attributes, {
    String? emailRedirectTo,
  }) async {
    final accessToken = await _userAccessToken();

    final pkceFlow = attributes.email != null
        ? await _startPKCEFlow(
            purpose: AuthRedirectType.emailChange,
          )
        : null;

    final body = {
      ...attributes.toJson(),
      if (attributes.email != null) ...{
        'code_challenge': pkceFlow?.codeChallenge,
        'code_challenge_method': pkceFlow != null ? 's256' : null,
      },
    };
    final options = AuthRequestOptions(
      headers: _headers,
      body: body,
      jwt: accessToken,
      redirectTo: _maybeAppendFlowIdToRedirect(
        emailRedirectTo,
        pkceFlow?.flowId,
      ),
    );
    final responseBody = await _sendPKCEFlowRequest(
      pkceFlow?.flowId,
      () => _fetch.request('$_url/user', HttpMethod.put, options: options),
    );
    final userResponse = UserResponse.fromJson(
      jsonObject(responseBody, description: 'the response body'),
    );

    final session = currentSession;
    final user = userResponse.user;
    if (session != null && user != null && session.user.id == user.id) {
      _saveSession(session.copyWith(user: user));
      notifyAllSubscribers(AuthChangeEvent.userUpdated);
    }

    return userResponse;
  }

  /// Sets the session data from [refreshToken] and returns the current session.
  ///
  /// If [accessToken] is provided and not yet expired, the session is restored
  /// directly from the supplied tokens, skipping the `/token` refresh
  /// round-trip.
  Future<Session> setSession(
    String refreshToken, {
    String? accessToken,
  }) async {
    if (refreshToken.isEmpty) {
      throw AuthSessionMissingException(
        message: 'Refresh token cannot be empty',
      );
    }

    if (accessToken == null) {
      return await _callRefreshToken(refreshToken);
    }

    if (accessToken.isEmpty) {
      throw AuthSessionMissingException(
        message: 'Access token cannot be empty',
      );
    }

    final timeNow = clock.now().millisecondsSinceEpoch ~/ 1000;

    // Throws AuthInvalidJwtException if the token is malformed.
    final decoded = decodeJwt(accessToken);
    final expiresAt = decoded.payload.expiresAt;
    final hasExpired =
        expiresAt == null ||
        expiresAt <= timeNow + AuthConstants.expiryMargin.inSeconds;

    if (hasExpired) {
      return await _callRefreshToken(refreshToken);
    }

    final userResponse = await getUser(accessToken);
    final user = userResponse.user;
    if (user == null) {
      throw AuthSessionMissingException();
    }

    final issuedAt = decoded.payload.issuedAt;
    final session = Session(
      accessToken: accessToken,
      refreshToken: refreshToken,
      user: user,
      tokenType: 'bearer',
      expiresIn: (issuedAt != null) ? expiresAt - issuedAt : null,
    );

    _saveSession(session);
    notifyAllSubscribers(AuthChangeEvent.signedIn);

    return session;
  }

  /// Gets the session from an auth redirect URL, such as a magic link or an
  /// OAuth callback.
  ///
  /// The query and the fragment are read as one set of parameters, the
  /// fragment winning, and the first of these that matches decides the
  /// result:
  ///
  /// 1. `error`, `error_code` or `error_description`: throws an
  ///    [AuthException] with `error_code` as its [AuthException.errorCode].
  /// 2. `message`: returns an [AuthSessionUrlEmailChangePending].
  /// 3. `code`: exchanges the code like [exchangeCodeForSession], with the
  ///    `sb_flow_id` parameter as the flow id.
  /// 4. `access_token`: throws unless [acceptImplicitTokens] is on, and
  ///    otherwise stores the session of the tokens.
  /// 5. `sb`, the marker of an auth redirect: throws.
  /// 6. Otherwise returns an [AuthSessionUrlNotAuthRedirect].
  ///
  /// When the session is stored, [AuthChangeEvent.signedIn] is emitted, except
  /// for a password recovery link, which emits
  /// [AuthChangeEvent.passwordRecovery], and an email change confirmation link,
  /// which emits [AuthChangeEvent.userUpdated] when this client already held a
  /// session of that user.
  ///
  /// An email change link waits for [initialized] before its session is
  /// stored. When the client signs in or out during that wait, this throws an
  /// [AuthException] and the session is not stored.
  ///
  /// With [storeSession] set to `false` the session is only returned: it is
  /// not stored and no event is emitted. A `code` is still exchanged, so it
  /// and its code verifier cannot be used again.
  ///
  /// A URL with the `code` or `access_token` of one of the 8 latest such URLs
  /// that stored their session returns that URL's result or throws its error
  /// again, without a request or an event, so a link the platform delivers
  /// twice is handled once. To retry a code after a failure, pass it to
  /// [exchangeCodeForSession].
  ///
  /// A [signOut] that removes the session from this device forgets those
  /// URLs, and a URL still in flight then throws an [AuthException] instead
  /// of storing its session.
  Future<AuthSessionUrlResult> getSessionFromUrl(
    Uri url, {
    bool storeSession = true,
  }) async {
    final Map<String, String> parameters;
    try {
      parameters = {
        ...Uri.splitQueryString(url.query),
        ...Uri.splitQueryString(url.fragment),
      };
    } on FormatException {
      throw AuthException(
        'The callback URL contains a parameter that is not valid '
        'percent-encoded UTF-8.',
      );
    }

    final errorDescription = parameters['error_description'];
    final errorCode = parameters['error_code'];
    final error = parameters['error'];
    if (error != null || errorDescription != null || errorCode != null) {
      throw AuthException(
        errorDescription ??
            error ??
            'Error in URL with unspecified error_description',
        errorCode: errorCode ?? error,
      );
    }

    final message = parameters['message'];
    if (message != null) {
      return AuthSessionUrlEmailChangePending(message: message);
    }

    final authCode = parameters['code'];
    if (authCode != null) {
      return await _redirectOutcome(
        'code:$authCode',
        storeSession: storeSession,
        () => _exchangeCodeForSession(
          authCode,
          flowId: parameters[pkceFlowIdParam],
          storeSession: storeSession,
        ),
      );
    }

    final accessToken = parameters['access_token'];
    if (accessToken != null) {
      return await _redirectOutcome(
        'access_token:$accessToken',
        storeSession: storeSession,
        () => _sessionFromImplicitTokens(
          accessToken,
          parameters,
          storeSession: storeSession,
        ),
      );
    }

    if (parameters.containsKey('sb')) {
      throw AuthException('The auth redirect carries no code and no tokens.');
    }
    return const AuthSessionUrlNotAuthRedirect();
  }

  Future<AuthSessionUrlResponse> _sessionFromImplicitTokens(
    String accessToken,
    Map<String, String> parameters, {
    required bool storeSession,
  }) async {
    final signOutsBefore = _signOuts;
    if (!acceptImplicitTokens) {
      throw AuthException(
        'The URL carries the tokens of an implicit flow, which a client '
        'without acceptImplicitTokens does not accept.',
      );
    }
    final expiresIn = parameters['expires_in'];
    final refreshToken = parameters['refresh_token'];
    final tokenType = parameters['token_type'];

    if (expiresIn == null) {
      throw AuthException('No expires_in detected.');
    }
    if (refreshToken == null) {
      throw AuthException('No refresh_token detected.');
    }
    if (tokenType == null) {
      throw AuthException('No token_type detected.');
    }
    final expiresInSeconds = int.tryParse(expiresIn);
    if (expiresInSeconds == null) {
      throw AuthException('Invalid expires_in detected.');
    }

    final user = (await getUser(accessToken)).user;
    if (user == null) {
      throw AuthException('No user found.');
    }

    final session = Session(
      providerToken: parameters['provider_token'],
      providerRefreshToken: parameters['provider_refresh_token'],
      accessToken: accessToken,
      expiresIn: expiresInSeconds,
      refreshToken: refreshToken,
      tokenType: tokenType,
      user: user,
    );

    final redirectType = switch (parameters['type']) {
      'recovery' => AuthRedirectType.passwordRecovery,
      'email_change' => AuthRedirectType.emailChange,
      _ => AuthRedirectType.signIn,
    };

    if (storeSession) {
      await _storeRedirectSession(redirectType, session, signOutsBefore);
    }

    return AuthSessionUrlResponse(session: session, redirectType: redirectType);
  }

  /// Signs out the current user, if there is a logged in user.
  ///
  /// [scope] determines which sessions should be logged out.
  ///
  /// With [SignOutScope.local] the session is removed from this device and
  /// [AuthChangeEvent.signedOut] is emitted as soon as this is called, so
  /// signing out works offline and the app can navigate away without awaiting
  /// the returned future. The session is then revoked on the server,
  /// refreshing an expired access token before. The future waits for the
  /// revoke for up to 10 seconds, so disposing the client after awaiting it
  /// cannot abort a revoke that finished in time. A revoke still running
  /// after that continues in the background and is logged. When the revoke
  /// fails, this throws, but this device stays signed out. The refresh token
  /// then stays valid on the server until it expires.
  ///
  /// With [SignOutScope.global] and [SignOutScope.others] the sessions are
  /// revoked on the server first, refreshing an expired access token before.
  /// When that fails, this throws and the session is kept, so the call can be
  /// retried. A server that no longer knows the current session can still
  /// hold the other sessions of the user, so that also throws, and
  /// [SignOutScope.local] signs out this device instead. When the server
  /// rejects the refresh with a client error other than a rate limit, nothing
  /// is left to revoke the other sessions with, so this device is signed out
  /// and this throws an [AuthSessionsNotRevokedException]. Sign in again to
  /// revoke them. The
  /// reason is [SignOutReason.userInitiated] with [SignOutScope.global], and
  /// [SignOutReason.sessionExpired] with [SignOutScope.others], which did not
  /// ask to end this session. With [SignOutScope.global] the session is
  /// removed from this device once the server has revoked it, unless another
  /// sign-in or sign-out happened in the meantime.
  ///
  /// If using [SignOutScope.others] scope, no [AuthChangeEvent.signedOut] event
  /// is fired, unless the refresh token was rejected.
  ///
  /// Without a session, [SignOutScope.local] and [SignOutScope.global] clear
  /// what is left on this device, such as the pending PKCE verifiers, and emit
  /// [AuthChangeEvent.signedOut], so the app can rely on the event to show its
  /// signed out state. [SignOutScope.others] throws an
  /// [AuthSessionMissingException].
  Future<void> signOut({SignOutScope scope = SignOutScope.local}) async {
    authLogger.fine('Signing out user with scope: ${scope.name}');

    if (scope == SignOutScope.local) {
      final session = _currentSession;
      await _signOutLocally(SignOutReason.userInitiated);
      if (session != null) await _revokeRemovedSession(session);
      return;
    }

    var session = _currentSession;
    if (session != null && session.isExpired) {
      session = await _refreshForSignOut(session, scope);
    }
    if (session == null) {
      if (scope == SignOutScope.others) throw AuthSessionMissingException();
      await _signOutLocally(SignOutReason.userInitiated);
      return;
    }
    await _revokeSessions(session, scope);
    // A sign-in or sign-out that happened while the session was refreshed or
    // the request was in flight is newer than this sign-out, while a refresh
    // of the revoked session is not.
    if (scope == SignOutScope.global &&
        _isSameServerSession(session, _currentSession)) {
      await _signOutLocally(SignOutReason.userInitiated);
    }
  }

  /// Refreshes the expired access token of [session] so it can revoke the
  /// sessions [scope] covers.
  ///
  /// A rejected refresh token leaves nothing to revoke the sessions with, so
  /// this device is signed out, as the user asked with [SignOutScope.global]
  /// and because its session expired with [SignOutScope.others], and this
  /// throws an [AuthSessionsNotRevokedException].
  Future<Session> _refreshForSignOut(
    Session session,
    SignOutScope scope,
  ) async {
    final versionBeforeRefresh = _sessionVersion;
    final refreshToken = session.refreshToken;
    final Session refreshed;
    try {
      if (refreshToken == null) {
        if (!session.isExpiredWithoutMargin) return session;
        throw AuthSessionMissingException(
          message: 'The session has expired and has no refresh token.',
        );
      }
      refreshed = await _refreshAccessToken(refreshToken);
    } on AuthException catch (error) {
      if (_isTransientSignOutRefreshFailure(error)) {
        // The server rejects an expired access token, so the sessions could
        // not be revoked with it.
        if (session.isExpiredWithoutMargin) rethrow;
        return session;
      }
      if (_sessionVersion != versionBeforeRefresh) rethrow;
      if (scope == SignOutScope.others) _cancelRedirects();
      await _signOutLocally(
        scope == SignOutScope.others
            ? SignOutReason.sessionExpired
            : SignOutReason.userInitiated,
      );
      throw AuthSessionsNotRevokedException(scope: scope, cause: error);
    }
    // The previous refresh token stops working once the reuse interval has
    // passed, so the refreshed session replaces it.
    if (_isDisposed || _sessionVersion != versionBeforeRefresh) {
      return refreshed;
    }
    final stored = _withUpdatedUser(refreshed, session);
    _saveSession(stored);
    notifyAllSubscribers(AuthChangeEvent.tokenRefreshed);
    return stored;
  }

  /// Returns [refreshed] with the user of the stored session when that user
  /// is the refreshed one, was updated since [before] was stored, and is not
  /// older than the refreshed user.
  ///
  /// The refresh response may have been produced before the update, so its
  /// user can be older than the stored one.
  Session _withUpdatedUser(Session refreshed, Session? before) {
    final stored = _currentSession;
    if (stored == null ||
        before == null ||
        stored.user.id != refreshed.user.id ||
        stored.user == before.user) {
      return refreshed;
    }
    final storedUpdatedAt = stored.user.updatedAt;
    final refreshedUpdatedAt = refreshed.user.updatedAt;
    if (storedUpdatedAt != null &&
        refreshedUpdatedAt != null &&
        refreshedUpdatedAt.isAfter(storedUpdatedAt)) {
      return refreshed;
    }
    return refreshed.copyWith(user: stored.user);
  }

  /// Signs out on this device for [reason], revoking the session on the
  /// server in the background on a best effort basis.
  Future<void> _discardSession(SignOutReason reason) async {
    final session = _currentSession;
    await _signOutLocally(reason);
    if (session != null) {
      unawaited(_revokeRemovedSessionOrLog(session));
    }
  }

  /// Revokes [session] like [_revokeRemovedSession], logging a failure
  /// instead of throwing it.
  Future<void> _revokeRemovedSessionOrLog(Session session) async {
    try {
      await _revokeRemovedSession(session);
    } catch (error, stackTrace) {
      authLogger.warning(
        'Signed out locally, but could not revoke the session on the server',
        error,
        stackTrace,
      );
    }
  }

  /// Removes the session and every pending PKCE verifier from this device.
  Future<void> _signOutLocally(SignOutReason reason) async {
    if (reason == SignOutReason.userInitiated) _cancelRedirects();
    _redirectOutcomes.clear();
    _removeSession();
    notifyAllSubscribers(AuthChangeEvent.signedOut, signOutReason: reason);
    await _removePkceVerifiers();
  }

  Future<void> _removePkceVerifiers() async {
    _pkceVerifierRemovals++;
    try {
      await _pkceVerifierStore?.removeAll();
    } catch (error, stackTrace) {
      authLogger.warning(
        'Could not remove the pending PKCE verifiers',
        error,
        stackTrace,
      );
    }
  }

  /// Refresh and logout errors that prove the session can no longer be used,
  /// so there is nothing left to revoke.
  ///
  /// A reused refresh token is not one of them: with refresh token rotation
  /// disabled, the server keeps the session.
  static final _sessionGoneCodes = {
    ErrorCode.refreshTokenNotFound.code,
    ErrorCode.sessionNotFound.code,
    ErrorCode.sessionExpired.code,
    ErrorCode.userNotFound.code,
  };

  /// Revokes [session], which was already removed from this device, on the
  /// server, refreshing it first when its access token is about to expire.
  ///
  /// Waits for the revoke for up to [AuthConstants.signOutRevokeTimeout] and
  /// logs the outcome of a revoke that is still running after that.
  Future<void> _revokeRemovedSession(Session session) async {
    Future<void> revoke() async {
      var current = session;
      if (current.isExpired) {
        final refreshToken = current.refreshToken;
        try {
          if (refreshToken == null) {
            throw AuthException(
              'Could not revoke the session on the server, its access token '
              'has expired and it has no refresh token.',
              errorCode: ErrorCode.sessionExpired.code,
            );
          }
          // A single attempt, so the logout request still fits in the
          // timeout.
          current = await _refreshAccessToken(
            refreshToken,
            attemptOptions: const SupabaseRetryOptions(enabled: false),
          );
        } on AuthException catch (error) {
          if (error is AuthApiException &&
              _sessionGoneCodes.contains(error.errorCode)) {
            return;
          }
          // An access token inside the expiry margin can still revoke the
          // session.
          if (current.isExpiredWithoutMargin) rethrow;
        }
      }
      await _revokeSessions(current, SignOutScope.local);
    }

    final revocation = revoke();
    try {
      await revocation.timeout(AuthConstants.signOutRevokeTimeout);
    } on TimeoutException {
      authLogger.warning(
        'Signed out locally, the session is still being revoked on the server',
      );
      unawaited(
        revocation.then(
          (_) => authLogger.fine('Revoked the session on the server'),
          onError: (Object error, StackTrace stackTrace) => authLogger.warning(
            'Signed out locally, but could not revoke the session on the '
            'server',
            error,
            stackTrace,
          ),
        ),
      );
    }
  }

  /// Revokes the sessions [scope] covers on the server, using the access token
  /// of [session].
  Future<void> _revokeSessions(Session session, SignOutScope scope) async {
    try {
      await admin.signOut(session.accessToken, scope: scope);
    } on AuthApiException catch (error) {
      // A rejected access token, such as an expired one, says nothing about
      // the sessions. A missing current session leaves the other sessions of
      // the user alive, so only the local scope has nothing left to revoke.
      final isAlreadyRevoked = scope == SignOutScope.local
          ? _sessionGoneCodes.contains(error.errorCode)
          : error.errorCode == ErrorCode.userNotFound.code;
      if (!isAlreadyRevoked) rethrow;
    }
  }

  /// Sends a reset request to an email address.
  Future<void> resetPasswordForEmail(
    String email, {
    String? redirectTo,
    String? captchaToken,
  }) async {
    final pkceFlow = await _startPKCEFlow(
      purpose: AuthRedirectType.passwordRecovery,
    );

    final body = {
      'email': email,
      'gotrue_meta_security': {'captcha_token': captchaToken},
      'code_challenge': pkceFlow?.codeChallenge,
      'code_challenge_method': pkceFlow != null ? 's256' : null,
    };

    final fetchOptions = AuthRequestOptions(
      headers: _headers,
      body: body,
      redirectTo: _maybeAppendFlowIdToRedirect(redirectTo, pkceFlow?.flowId),
    );
    await _sendPKCEFlowRequest(
      pkceFlow?.flowId,
      () => _fetch.request(
        '$_url/recover',
        HttpMethod.post,
        options: fetchOptions,
      ),
    );
  }

  /// Gets all the identities linked to a user.
  Future<List<UserIdentity>> getUserIdentities() async {
    final response = await getUser();
    return response.user?.identities ?? [];
  }

  /// Link an identity to the current user using an ID token.
  ///
  /// [provider] is the OAuth provider
  ///
  /// [idToken] is the ID token from the OAuth provider
  ///
  /// [accessToken] is the access token from the OAuth provider
  ///
  /// [nonce] is the nonce used for the OAuth flow
  ///
  /// [captchaToken] is the verification token received when the user
  /// completes the captcha on the app.
  ///
  /// Throws an [AuthSessionMissingException] and stores nothing when the user
  /// signed out, or another session replaced theirs, before the response
  /// arrived. The server has still applied the request, so do not retry it.
  Future<Session> linkIdentityWithIdToken({
    required OAuthProvider provider,
    required String idToken,
    String? accessToken,
    String? nonce,
    String? captchaToken,
  }) async {
    final sentFor = await _userSession();
    final response = await _fetch.requestWithResponse(
      '$_url/token',
      HttpMethod.post,
      options: AuthRequestOptions(
        headers: _headers,
        jwt: sentFor.accessToken,
        body: {
          'provider': provider.name,
          'id_token': idToken,
          'nonce': nonce,
          'gotrue_meta_security': {'captcha_token': captchaToken},
          'access_token': accessToken,
          'link_identity': true,
        },
        query: {'grant_type': 'id_token'},
      ),
    );

    return _saveSessionIssuedFor(
      sentFor,
      _sessionFromResponse(response),
      AuthChangeEvent.userUpdated,
    );
  }

  /// Returns the URL to link the user's identity with an OAuth provider.
  Future<OAuthResponse> getLinkIdentityUrl(
    OAuthProvider provider, {
    String? redirectTo,
    String? scopes,
    Map<String, String>? queryParameters,
  }) async {
    final accessToken = await _userAccessToken();
    final authorizeUrl = await _getUrlForProvider(
      provider,
      url: '$_url/user/identities/authorize',
      redirectTo: redirectTo,
      scopes: scopes,
      queryParameters: queryParameters,
      skipBrowserRedirect: true,
      purpose: AuthRedirectType.linkIdentity,
    );
    return _sendPKCEFlowRequest(
      authorizeUrl.flowId,
      sendsEmail: false,
      () async {
        final response = await _fetch.request(
          authorizeUrl.url.toString(),
          HttpMethod.get,
          options: AuthRequestOptions(
            headers: _headers,
            jwt: accessToken,
          ),
        );
        return OAuthResponse(
          provider: provider,
          url: Uri.parse(_urlFromResponse(response)),
          flowId: authorizeUrl.flowId,
        );
      },
    );
  }

  /// Unlinks an identity from a user by deleting it.
  ///
  /// The user will no longer be able to sign in with that identity once it's
  /// unlinked.
  Future<void> unlinkIdentity(UserIdentity identity) async {
    await _fetch.request(
      '$_url/user/identities/'
      '${encodePathSegment(identity.identityId, name: 'identityId')}',
      HttpMethod.delete,
      options: AuthRequestOptions(
        headers: _headers,
        jwt: await _userAccessToken(),
      ),
    );
  }

  /// Stores [session] as the current session and emits
  /// [AuthChangeEvent.signedIn], without any network traffic or expiry check.
  ///
  /// For test helpers that sign a client in with a fabricated session.
  @internal
  void signInWithSession(Session session) {
    _saveSession(session);
    notifyAllSubscribers(AuthChangeEvent.signedIn);
  }

  /// Recover session from stringified [Session].
  Future<Session> recoverSession(String jsonString) async {
    final String refreshToken;
    try {
      final sessionJson = jsonObject(
        json.decode(jsonString),
        description: 'the session',
      );
      if (sessionJson['access_token'] == null) {
        authLogger.warning(
          "Can't recover session from string, it has no access token",
        );
        await _discardSession(SignOutReason.sessionMissing);
        // The `catch` below notifies subscribers, so throw without notifying
        // here to avoid emitting the error onto the stream twice.
        throw AuthSessionMissingException(
          message: 'Current session is missing data.',
        );
      }
      final session = Session.fromJson(sessionJson);

      if (!session.isExpired) {
        final previous = _currentSession;
        _saveSession(session);

        if (previous == null || previous.user.id != session.user.id) {
          notifyAllSubscribers(AuthChangeEvent.signedIn);
        } else if (previous.accessToken != session.accessToken) {
          notifyAllSubscribers(AuthChangeEvent.tokenRefreshed);
        }

        return session;
      }

      authLogger.fine('Session from recovery is expired');

      final existingSession = _currentSession;
      if (existingSession != null &&
          !existingSession.isExpired &&
          existingSession.user.id == session.user.id) {
        authLogger.fine(
          'Session was already refreshed elsewhere, skipping recovery',
        );
        return existingSession;
      }

      final token = session.refreshToken;
      if (token == null) {
        await _discardSession(SignOutReason.sessionExpired);
        throw AuthException(
          'Session expired.',
          errorCode: ErrorCode.sessionExpired.code,
        );
      }
      refreshToken = token;
    } catch (error, stackTrace) {
      notifyException(error, stackTrace);
      rethrow;
    }

    // Run the refresh outside the try/catch above so its error is not
    // re-notified: `_callRefreshToken` already reports the outcome (a
    // `signedOut` event for a rejected token, or a stream exception for any
    // other failure). The refresh resolves through a completer, so its
    // error would otherwise be rooted at `_doRefresh`; rethrowing with the
    // current stack keeps `recoverSession` and the caller in the stack trace.
    try {
      return await _callRefreshToken(refreshToken);
    } catch (error) {
      Error.throwWithStackTrace(error, StackTrace.current);
    }
  }

  /// Starts an auto-refresh process in the background. Close to the time of
  /// expiration a process is started to refresh the session. If refreshing
  /// fails it will be retried for as long as necessary, after waiting out a
  /// `Retry-After` the auth service asked for.
  ///
  /// Does nothing once the client has been disposed, so that a late call (for
  /// example from an app lifecycle observer that has not been removed yet)
  /// cannot install a timer that outlives [dispose].
  void startAutoRefresh() async {
    stopAutoRefresh();

    if (_isDisposed) {
      authLogger.finer('Not starting auto refresh, the client is disposed');
      return;
    }

    authLogger.fine('Starting auto refresh');
    _autoRefreshTicker = Timer.periodic(
      AuthConstants.autoRefreshTickDuration,
      (Timer t) => _autoRefreshTokenTick(),
    );

    await Future.delayed(Duration.zero);
    await _autoRefreshTokenTick();
  }

  /// Stops an active auto refresh process running in the background (if any).
  void stopAutoRefresh() {
    authLogger.fine('Stopping auto refresh');
    _autoRefreshTicker?.cancel();
    _autoRefreshTicker = null;
  }

  Future<void> _autoRefreshTokenTick() async {
    if (_isDisposed) {
      return;
    }

    try {
      final now = clock.now();

      // Read the session once to avoid TOCTOU: both refreshToken and
      // expiresAt must come from the same snapshot.
      final session = _currentSession;
      final refreshToken = session?.refreshToken;
      if (session == null || refreshToken == null) {
        return;
      }

      final expiresAt = session.expiresAtOnDevice;
      if (expiresAt == null) {
        return;
      }

      final expiresInTicks =
          (expiresAt.difference(now).inMilliseconds /
                  AuthConstants.autoRefreshTickDuration.inMilliseconds)
              .floor();

      authLogger.finer('Access token expires in $expiresInTicks ticks');

      final pausedUntil = _autoRefreshPausedUntil;
      if (pausedUntil != null && now.isBefore(pausedUntil)) {
        authLogger.finer('Auto refresh paused by Retry-After');
        return;
      }

      // Only tick if the next tick comes after the retry threshold
      if (expiresInTicks <= AuthConstants.autoRefreshTickThreshold ||
          session.isExpired) {
        await _callRefreshToken(refreshToken);
      }
    } catch (error) {
      // Do nothing, the error is already tracked via [notifyException].
    }
  }

  /// Error codes with which the auth service rejects a refresh token for good.
  static final _refreshTokenRejectionCodes = {
    ErrorCode.refreshTokenNotFound.code,
    ErrorCode.refreshTokenAlreadyUsed.code,
    ErrorCode.sessionNotFound.code,
    ErrorCode.sessionExpired.code,
    ErrorCode.userNotFound.code,
    ErrorCode.userBanned.code,
    ErrorCode.validationFailed.code,
  };

  /// Whether a later refresh may get past [error], so the session is kept.
  ///
  /// Only an error response from the auth service that rejects the refresh
  /// token ends the session. A rate limit, or a response the service did not
  /// send, such as an HTML page from a captive portal or proxy, does not.
  static bool _isTransientRefreshFailure(Object error) => switch (error) {
    AuthRetryableException() || AuthUnknownException() => true,
    AuthApiException(:final errorCode) => !_refreshTokenRejectionCodes.contains(
      errorCode,
    ),
    _ => false,
  };

  /// Whether the refresh before a sign-out may get past [error], so the
  /// session is kept.
  ///
  /// Unlike [_isTransientRefreshFailure], any 4xx from the auth service other
  /// than a rate limit rejects the refresh token, so sign-out does not keep a
  /// session the user asked to end.
  static bool _isTransientSignOutRefreshFailure(Object error) =>
      switch (error) {
        AuthRetryableException() || AuthUnknownException() => true,
        AuthApiException(:final statusCode) =>
          statusCode < 400 || statusCode >= 500 || statusCode == 429,
        _ => false,
      };

  /// Generates a new JWT.
  /// [refreshToken] A valid refresh token that was returned on login.
  Future<Session> _refreshAccessToken(
    String refreshToken, {
    SupabaseRetryOptions? attemptOptions,
  }) async {
    final effectiveRetryOptions = attemptOptions ?? retryOptions;
    final startedAt = clock.now();
    var attempt = 0;
    Duration? retryAfterOf(Object outcome) => outcome is SupabaseApiException
        ? parseRetryAfter(outcome.headers)
        : null;
    final unjittered = effectiveRetryOptions.copyWith(randomizationFactor: 0);
    Duration longestBackoff(int retries) =>
        unjittered.delay(retries) *
        (1 + effectiveRetryOptions.randomizationFactor);

    return await retry(
      () async {
        attempt++;
        authLogger.fine('Attempt $attempt to refresh token');
        final options = AuthRequestOptions(
          headers: _headers,
          body: {'refresh_token': refreshToken},
          query: {'grant_type': 'refresh_token'},
        );
        final response = await _fetch.requestWithResponse(
          '$_url/token',
          HttpMethod.post,
          options: options,
        );
        return _sessionFromResponse(response);
      },
      options: effectiveRetryOptions,
      retryAfter: retryAfterOf,
      retryIf: (e) {
        // Do not retry if the next retry could come after the next tick. The
        // deadline is the real bound here, so the configured count only caps
        // how many attempts a short backoff can squeeze into the tick.
        final nextBackOff = retryAfterOf(e) ?? longestBackoff(attempt - 1);

        final retryable =
            e is AuthRetryableException ||
            (_isTransientRefreshFailure(e) && retryAfterOf(e) != null);
        return retryable &&
            (clock.now().millisecondsSinceEpoch +
                    nextBackOff.inMilliseconds -
                    startedAt.millisecondsSinceEpoch) <
                AuthConstants.autoRefreshTickDuration.inMilliseconds;
      },
    );
  }

  /// Returns the OAuth sign in URL constructed from the [url] parameter,
  /// together with the id of the pkce flow it started, `null` on the implicit
  /// flow.
  Future<({Uri url, String? flowId})> _getUrlForProvider(
    OAuthProvider provider, {
    required String url,
    required String? scopes,
    required String? redirectTo,
    required Map<String, String>? queryParameters,
    bool skipBrowserRedirect = false,
    AuthRedirectType purpose = AuthRedirectType.signIn,
  }) async {
    final pkceFlow = await _startPKCEFlow(purpose: purpose);
    final urlParameters = {
      'provider': provider.name,
      'scopes': ?scopes,
      'redirect_to': ?_maybeAppendFlowIdToRedirect(
        redirectTo,
        pkceFlow?.flowId,
      ),
      ...?queryParameters,
      if (pkceFlow != null) ...{
        'flow_type': _flowType.name,
        'code_challenge': pkceFlow.codeChallenge,
        'code_challenge_method': 's256',
      },
      if (skipBrowserRedirect) 'skip_http_redirect': 'true',
    };
    return (
      url: Uri.parse('$url?${Uri(queryParameters: urlParameters).query}'),
      flowId: pkceFlow?.flowId,
    );
  }

  /// Reads the `url` field out of a response that is expected to carry one.
  ///
  /// The decoded body is untyped, so without this check a server that omits
  /// `url` or sends the wrong type for it surfaces as a [TypeError] from
  /// whichever line happens to consume the value first. Fail at the response
  /// boundary instead, with an exception from this package's own hierarchy.
  String _urlFromResponse(dynamic response) {
    final url = response is Map ? response['url'] : null;
    if (url is! String) {
      throw AuthException('No url detected.');
    }
    return url;
  }

  /// Parses the session out of a token response, failing when the server
  /// answered without one.
  ///
  /// The session counts as received when the request was sent, so the time
  /// the response took to arrive counts against its lifetime.
  ///
  /// A body that does not hold a well formed session, such as a proxy's answer
  /// in the service's place, throws an [AuthRetryableFetchException].
  Session _sessionFromResponse(
    ({dynamic body, Response response, DateTime sentAt}) result,
  ) {
    final body = result.body;
    if (body is! Map<String, dynamic>) {
      throw _undecodableSession(
        result.response,
        FormatException(
          'Expected the session to be an object, got ${body.runtimeType}',
        ),
      );
    }
    if (body['access_token'] == null) {
      throw AuthSessionMissingException(
        message: 'The server response did not contain a session.',
        requestId: result.response.headers.requestId,
        traceId: result.response.request?.headers.traceId,
      );
    }
    try {
      return Session.fromJson(body, receivedAt: result.sentAt);
    } on FormatException catch (error) {
      throw _undecodableSession(result.response, error);
    }
  }

  AuthRetryableFetchException _undecodableSession(
    Response response,
    Object error,
  ) => AuthRetryableFetchException(
    message: 'The server response did not contain a valid session: $error',
    requestId: response.headers.requestId,
    traceId: response.request?.headers.traceId,
    cause: error,
  );

  /// Sets the current session and persists it.
  void _saveSession(Session session) {
    authLogger.fine('Saving session');
    _currentSession = session;
    _autoRefreshPausedUntil = null;
    _queueStorageWrite(
      (storage) => storage.setItem(_storageKey, jsonEncode(session.toJson())),
    );
  }

  /// Clears the current session and removes the persisted one.
  ///
  /// A session left under [AuthConstants.legacySessionStorageKey] is removed
  /// as well, since the next start would restore it once [storageKey] is
  /// empty.
  void _removeSession() {
    authLogger.fine('Removing session');
    _currentSession = null;
    _autoRefreshPausedUntil = null;
    _queueStorageWrite((storage) => storage.removeItem(_storageKey));
    if (_storageKey != AuthConstants.legacySessionStorageKey) {
      _removeLegacySession();
    }
  }

  /// Removes the value stored under
  /// [AuthConstants.legacySessionStorageKey], after the writes queued before.
  void _removeLegacySession() {
    _queueStorageWrite(
      (storage) => storage.removeItem(AuthConstants.legacySessionStorageKey),
    );
  }

  /// Writes [session], read from [AuthConstants.legacySessionStorageKey], to
  /// [storageKey], and removes it from the legacy key once that succeeded, so
  /// a failed write cannot lose it.
  void _moveLegacySession(Session session) {
    _queueStorageWrite((storage) async {
      await storage.setItem(_storageKey, jsonEncode(session.toJson()));
      await storage.removeItem(AuthConstants.legacySessionStorageKey);
    });
  }

  /// Runs [write] after the storage writes queued before it, when the session
  /// is persisted.
  ///
  /// A failed write is logged rather than thrown: the session change it was
  /// mirroring has already happened, and the user only loses the session at
  /// the next start.
  void _queueStorageWrite(
    Future<void> Function(AuthAsyncStorage storage) write,
  ) {
    final storage = _asyncStorage;
    if (!_persistSession || storage == null) {
      return;
    }
    if (_isDisposed) {
      // Another client may own the storage by now.
      authLogger.fine('Not updating the persisted session, client disposed');
      return;
    }
    _pendingStorageWrites++;
    _storageWrites = _zone.run(
      () => _storageWrites
          .then((_) => write(storage))
          .then(
            (_) {},
            onError: (Object error, StackTrace stackTrace) {
              authLogger.warning(
                'Could not update the persisted session',
                error,
                stackTrace,
              );
            },
          )
          .whenComplete(() => _pendingStorageWrites--),
    );
  }

  /// Restores the session persisted by an earlier run, when there is one, and
  /// completes [initialized].
  ///
  /// An expired session is refreshed after [initialized] completes, so that
  /// waiting for the restore never waits for the network.
  Future<void> _restoreSession() async {
    final storage = _asyncStorage;
    if (!_persistSession || storage == null) {
      _initialized.complete();
      return;
    }
    String? expired;
    var discarded = false;
    try {
      (:expired, :discarded) = await _readPersistedSession(storage);
    } finally {
      _initialized.complete();
    }
    if (discarded) {
      _signOutDiscardedSession();
      return;
    }
    if (expired == null || !_autoRefreshToken) {
      return;
    }
    unawaited(
      recoverSession(expired).then(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          // Already reported on the stream by recoverSession itself.
          authLogger.fine('Could not refresh the restored session', error);
        },
      ),
    );
  }

  /// Emits [AuthChangeEvent.signedOut] with [SignOutReason.sessionMissing] for
  /// a persisted value that held no session, after the initial session event.
  ///
  /// The event is sent in a later event loop turn, so that a listener
  /// subscribing right after [initialized] completes still receives it.
  void _signOutDiscardedSession() {
    final versionAfterRead = _sessionVersion;
    Timer.run(() {
      // A sign-in or sign-out since then is newer than the discarded value.
      if (_sessionVersion != versionAfterRead) {
        return;
      }
      // No other tab can hold the discarded value as its session.
      _emit(
        const AuthSignedOut(reason: SignOutReason.sessionMissing),
        broadcast: false,
      );
    });
  }

  /// Makes the session persisted in [storage] the current one.
  ///
  /// When nothing is stored under [storageKey], the value under
  /// [AuthConstants.legacySessionStorageKey] is read instead. A session found
  /// there is moved over to [storageKey], and anything else is removed.
  ///
  /// A value under [storageKey] that does not hold a session is removed from
  /// the storage and reported as `discarded`. A sign-in or sign-out that
  /// happened while the storage was being read is newer than what was read,
  /// so the current session is kept in that case.
  ///
  /// Returns the persisted value as `expired` when the session it holds has
  /// expired, so that the caller can refresh it.
  Future<({String? expired, bool discarded})> _readPersistedSession(
    AuthAsyncStorage storage,
  ) async {
    const nothing = (expired: null, discarded: false);
    final versionBeforeRead = _sessionVersion;
    String? persisted;
    var fromLegacyKey = false;
    try {
      persisted = await storage.getItem(_storageKey);
      if (persisted == null &&
          _storageKey != AuthConstants.legacySessionStorageKey) {
        persisted = await storage.getItem(
          AuthConstants.legacySessionStorageKey,
        );
        fromLegacyKey = persisted != null;
      }
    } catch (error, stackTrace) {
      authLogger.warning(
        'Could not read the persisted session',
        error,
        stackTrace,
      );
    }
    if (_isDisposed) {
      return nothing;
    }
    if (_sessionVersion != versionBeforeRead) {
      authLogger.fine('Session changed during restore, keeping it');
      if (fromLegacyKey) {
        _removeLegacySession();
      }
      return nothing;
    }
    return _countAsRestoreChange(
      () => _applyPersistedSession(persisted, fromLegacyKey: fromLegacyKey),
    );
  }

  /// Makes the session held by [persisted] the current one, for
  /// [_readPersistedSession].
  ({String? expired, bool discarded}) _applyPersistedSession(
    String? persisted, {
    required bool fromLegacyKey,
  }) {
    const nothing = (expired: null, discarded: false);
    Session? session;
    if (persisted != null) {
      session = _decodePersistedSession(persisted);
      if (session == null) {
        if (fromLegacyKey) {
          _removeLegacySession();
          return nothing;
        }
        _removeSession();
        return (expired: null, discarded: true);
      }
      _currentSession = session;
      if (fromLegacyKey) {
        _moveLegacySession(session);
      }
    }
    return (
      expired: session != null && session.isExpired ? persisted : null,
      discarded: false,
    );
  }

  /// The session held by [persisted], `null` when it holds none.
  Session? _decodePersistedSession(String persisted) {
    try {
      final sessionJson = jsonObject(
        json.decode(persisted),
        description: 'the persisted session',
      );
      if (sessionJson['access_token'] != null) {
        return Session.fromJson(sessionJson);
      }
    } catch (error, stackTrace) {
      authLogger.warning(
        'Could not decode the persisted session',
        error,
        stackTrace,
      );
    }
    return null;
  }

  /// Refreshes the stored session, whose refresh token is [refreshToken],
  /// with the token returned by [_persistedRefreshToken].
  ///
  /// When the server rejects the persisted token, [refreshToken] is tried
  /// once, so the outcome is decided by the token this client holds.
  ///
  /// Sends no request once the client is disposed, since another client may
  /// own the stored session by then.
  Future<Session> _refreshStoredSession(String refreshToken) async {
    final persistedToken = await _persistedRefreshToken(refreshToken);
    if (_isDisposed) throw AuthException('Disposed');
    if (persistedToken == refreshToken) {
      return _refreshAccessToken(refreshToken);
    }
    try {
      return await _refreshAccessToken(persistedToken);
    } on AuthException catch (error) {
      if (_isTransientRefreshFailure(error) || _isDisposed) rethrow;
      authLogger.fine(
        'The persisted refresh token was rejected, refreshing with the one '
        'this client holds',
      );
      return _refreshAccessToken(refreshToken);
    }
  }

  /// The refresh token to send to refresh the stored session, whose refresh
  /// token is [refreshToken].
  ///
  /// Another client persisting to the same storage, such as one in a
  /// background isolate, may have refreshed the session since this client
  /// loaded it. The server ends the session when it is refreshed with a token
  /// that has been rotated more than once, so the token of the same server
  /// session persisted with an access token that does not expire earlier is
  /// returned instead. Returns [refreshToken] in every other case, including
  /// when the storage does not answer within
  /// [_persistedSessionReadTimeout].
  Future<String> _persistedRefreshToken(String refreshToken) async {
    final current = _currentSession;
    final storage = _asyncStorage;
    if (!_persistSession ||
        storage == null ||
        current == null ||
        current.refreshToken != refreshToken) {
      return refreshToken;
    }
    final versionBeforeRead = _sessionVersion;
    final Session? persisted;
    try {
      final value = await _storageWrites
          .then((_) => storage.getItem(_storageKey))
          .timeout(_persistedSessionReadTimeout);
      persisted = value == null ? null : _decodePersistedSession(value);
    } catch (error, stackTrace) {
      authLogger.warning(
        'Could not read the persisted session before refreshing',
        error,
        stackTrace,
      );
      return refreshToken;
    }
    if (persisted == null ||
        _isDisposed ||
        _sessionVersion != versionBeforeRead) {
      return refreshToken;
    }
    final persistedToken = persisted.refreshToken;
    final persistedExpiresAt = persisted.expiresAt;
    final currentExpiresAt = current.expiresAt;
    final currentSessionId = _sessionIdOf(current);
    final isSameServerSession = currentSessionId == null
        ? persisted.user.id == current.user.id
        : _sessionIdOf(persisted) == currentSessionId;
    if (persistedToken == null ||
        persistedToken == refreshToken ||
        !isSameServerSession ||
        persistedExpiresAt == null ||
        (currentExpiresAt != null &&
            persistedExpiresAt.isBefore(currentExpiresAt))) {
      return refreshToken;
    }
    authLogger.fine('Refreshing with the token another client persisted');
    return persistedToken;
  }

  void _mayStartBroadcastChannel() {
    if (_persistSession &&
        const bool.fromEnvironment('dart.library.js_interop')) {
      final broadcastKey = _storageKey;

      assert(
        _broadcastChannel == null,
        'Broadcast channel should not be started more than once.',
      );
      try {
        _broadcastChannel = web.getBroadcastChannel(broadcastKey);
        _broadcastChannelSubscription = _broadcastChannel?.onMessage
            .asyncMap(_receiveBroadcast)
            .listen(
              null,
              onError: (Object error, StackTrace stackTrace) {
                authLogger.warning(
                  'Could not handle a broadcast event',
                  error,
                  stackTrace,
                );
              },
            );
      } catch (error, stackTrace) {
        authLogger.warning(
          'Failed to start broadcast channel',
          error,
          stackTrace,
        );
        // Ignoring
      }
    }
  }

  /// Applies an auth event that another tab posted on the broadcast channel.
  ///
  /// Any script on the same origin can post on the channel, so the event is
  /// only applied when the storage that the tabs share agrees with it: an
  /// event carrying a session needs that session to be the persisted one, and
  /// a sign-out needs the current session to no longer be persisted.
  Future<void> _receiveBroadcast(Map<String, dynamic> message) async {
    final rawEvent = message['event'];
    authLogger.fine('Received broadcast event: $rawEvent');
    final event = rawEvent is String
        ? AuthChangeEvent.fromValue(rawEvent)
        : null;
    if (event == null) {
      return;
    }
    final sessionJson = message['session'];
    final Session? broadcastSession;
    final Session? persistedSession;
    await _storageWrites;
    final versionBeforeRead = _sessionVersion;
    try {
      broadcastSession =
          sessionJson == null || sessionJson['access_token'] == null
          ? null
          : Session.fromJson(sessionJson);
      final persisted = await _asyncStorage?.getItem(_storageKey);
      persistedSession = persisted == null
          ? null
          : _decodePersistedSession(persisted);
    } catch (error, stackTrace) {
      authLogger.warning(
        'Ignoring a broadcast ${event.name} event that could not be checked',
        error,
        stackTrace,
      );
      return;
    }
    if (_isDisposed) {
      return;
    }
    if (_sessionVersion != versionBeforeRead) {
      authLogger.fine(
        'Session changed while checking a broadcast ${event.name} event, '
        'ignoring it',
      );
      return;
    }
    final matches = event == AuthChangeEvent.signedOut
        ? !_holdSameTokens(_currentSession, persistedSession)
        : _holdSameTokens(broadcastSession, persistedSession);
    if (!matches) {
      authLogger.warning(
        'Ignoring a broadcast ${event.name} event that does not match the '
        'persisted session',
      );
      return;
    }
    final session = event == AuthChangeEvent.signedOut
        ? null
        : persistedSession;
    final state = _authStateFor(event, session, fromBroadcast: true);
    if (state == null) {
      authLogger.warning(
        'Ignoring a broadcast ${event.name} event that carries no session',
      );
      return;
    }
    _currentSession = session;
    _emit(state, broadcast: false);
  }

  /// Closes the auth state streams, stops auto refresh, fails every pending
  /// token refresh, and completes once the session changes made before are
  /// persisted.
  @mustCallSuper
  Future<void> dispose() async {
    _isDisposed = true;
    unawaited(_onAuthStateChangeController.close());
    unawaited(_onAuthStateChangeControllerSync.close());
    unawaited(_broadcastChannelSubscription?.cancel());
    for (final completer in _pendingRefreshes.values) {
      if (!completer.isCompleted) {
        completer.completeError(AuthException('Disposed'), StackTrace.current);
      }
    }
    _pendingRefreshes.clear();
    stopAutoRefresh();
    // Lets the events emitted before disposing reach the other tabs.
    final closing = _storageWrites.then((_) => _broadcastChannel?.close());
    // Awaiting a future resumes in the zone it was created in, so a completed
    // one from the fake async zone of a widget test would never resume here.
    if (_pendingStorageWrites > 0) {
      await closing;
    } else {
      unawaited(closing);
    }
  }

  /// Generates a new JWT.
  ///
  /// Concurrent calls with the **same** [refreshToken] are de-duplicated:
  /// only the first starts a network request; subsequent callers receive
  /// the same [Future].
  ///
  /// After the network round-trip, the result is only applied (session
  /// saved, [AuthChangeEvent.tokenRefreshed] or [AuthChangeEvent.signedIn]
  /// emitted) when
  /// [_sessionVersion] has not changed, meaning no sign-in, sign-out or other
  /// change of the stored tokens happened while the request was in flight.
  Future<Session> _callRefreshToken(String refreshToken) {
    // De-duplicate: return existing future if this token is already
    // in-flight.
    final existing = _pendingRefreshes[refreshToken];
    if (existing != null) {
      authLogger.finer('Refresh already pending for this token');
      return existing.future;
    }

    // The completer is kept as an external handle so [dispose] can cancel an
    // in-flight refresh: the network request itself cannot be interrupted, so
    // a hung refresh can only be resolved by completing this completer.
    final completer = Completer<Session>();
    completer.future.ignore();
    _pendingRefreshes[refreshToken] = completer;

    unawaited(
      _doRefresh(refreshToken)
          .then(
            (response) {
              if (!completer.isCompleted) completer.complete(response);
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!completer.isCompleted) {
                completer.completeError(error, stackTrace);
              }
            },
          )
          .whenComplete(() => _pendingRefreshes.remove(refreshToken)),
    );

    return completer.future;
  }

  /// Performs a single token refresh, applies the outcome to the local session
  /// and notifies subscribers.
  ///
  /// Returns the refreshed [Session] or throws the underlying error. This
  /// is the single place that emits refresh outcomes:
  /// [AuthChangeEvent.tokenRefreshed] on success, [AuthChangeEvent.signedIn]
  /// instead when the refreshed session belongs to another user than the
  /// stored one, or nobody was signed in, [AuthChangeEvent.signedOut] when the
  /// auth service rejects the refresh token, or a stream error
  /// ([notifyException]) for any other failure, which keeps the session so the
  /// next tick tries again.
  ///
  /// When another client sharing the storage has refreshed the stored session
  /// since, the request sends the refresh token that client persisted, see
  /// [_refreshStoredSession].
  ///
  /// A rejected [refreshToken] only affects the stored session that token
  /// belongs to. When the stored session holds a different refresh token,
  /// because [refreshSession] or [setSession] was given a token the client
  /// never stored, or because another sign-in replaced the session while the
  /// request was in flight, the stored session is neither handed back to the
  /// caller nor signed out. A refresh that started with no stored session,
  /// such as the recovery of an expired persisted session, signs out only
  /// while nothing has been stored since.
  ///
  /// A user update while the request is in flight keeps the stored tokens, so
  /// the refreshed session is still stored, with the updated user: the server
  /// has already rotated the refresh token.
  Future<Session> _doRefresh(String refreshToken) async {
    final versionBeforeRefresh = _sessionVersion;
    final sessionBeforeRefresh = _currentSession;
    authLogger.fine('Refresh access token');

    try {
      final session = await _refreshStoredSession(refreshToken);

      // Discard the result if the client was disposed or the session was
      // replaced, for example by a concurrent signIn or signOut, while we were
      // awaiting the network request, so we don't overwrite the newer session.
      if (_isDisposed || _sessionVersion != versionBeforeRefresh) {
        authLogger.fine(
          'Session changed during refresh, discarding stale result.',
        );
        return session;
      }

      final refreshed = _withUpdatedUser(session, sessionBeforeRefresh);
      _saveSession(refreshed);
      notifyAllSubscribers(
        sessionBeforeRefresh?.user.id == session.user.id
            ? AuthChangeEvent.tokenRefreshed
            : AuthChangeEvent.signedIn,
      );
      return refreshed;
    } on AuthException catch (error, stack) {
      final existingSession = _currentSession;
      final ownsStoredSession =
          existingSession != null &&
          existingSession.refreshToken == refreshToken;
      if (error is AuthApiException &&
          error.errorCode == ErrorCode.refreshTokenAlreadyUsed.code &&
          ownsStoredSession &&
          !existingSession.isExpired) {
        authLogger.fine(
          'Refresh token already used but current session is still valid, '
          'returning it instead of signing out',
        );
        return existingSession;
      }

      if (!_isTransientRefreshFailure(error)) {
        // The server rejected [refreshToken], so only the session that token
        // was redeemed for is gone: the stored session when it held the
        // token, or no session at all when nothing was stored. A session
        // stored since then belongs to someone else and stays signed in, and
        // a sign-in that was already signed out again has emitted its own
        // `signedOut`.
        final storeIsUnchanged =
            sessionBeforeRefresh?.refreshToken == refreshToken
            ? ownsStoredSession
            : sessionBeforeRefresh == null &&
                  _sessionVersion == versionBeforeRefresh;
        if (!_isDisposed && storeIsUnchanged) {
          _removeSession();
          notifyAllSubscribers(
            AuthChangeEvent.signedOut,
            signOutReason: SignOutReason.sessionExpired,
          );
        }
      } else if (!_isDisposed) {
        final retryAfter = switch (error) {
          AuthApiException(headers: final responseHeaders) ||
          AuthRetryableApiException(
            headers: final responseHeaders,
          ) => parseRetryAfter(responseHeaders),
          _ => null,
        };
        if (retryAfter != null) {
          _autoRefreshPausedUntil = clock.now().add(retryAfter);
        }
        notifyException(error, stack);
      }
      rethrow;
    } catch (error, stack) {
      if (!_isDisposed) {
        notifyException(error, stack);
      }
      rethrow;
    }
  }

  /// For internal use only.
  ///
  /// [broadcast] is used to determine if the event should be broadcasted to
  /// other tabs.
  @internal
  void notifyAllSubscribers(
    AuthChangeEvent event, {
    Session? session,
    bool broadcast = true,
    SignOutReason? signOutReason,
  }) {
    session ??= currentSession;
    final state = _authStateFor(
      event,
      session,
      fromBroadcast: !broadcast,
      signOutReason: signOutReason,
    );
    if (state == null) {
      authLogger.warning(
        'Ignoring a ${event.name} event that carries no session',
      );
      return;
    }
    _emit(state, broadcast: broadcast);
  }

  /// Delivers [state] to the subscribers, and to the other tabs when
  /// [broadcast] is set.
  void _emit(AuthState state, {required bool broadcast}) {
    if (_isDisposed) {
      authLogger.fine(
        'Not emitting ${state.event.name}, the client is disposed',
      );
      return;
    }
    final channel = _broadcastChannel;
    if (broadcast && channel != null && state is! AuthInitialSession) {
      final message = {
        'event': state.event.value,
        'session': state.session?.toJson(),
      };
      // The other tabs check the session against the storage, so it is
      // posted once the session has been written there.
      unawaited(_storageWrites.then((_) => channel.postMessage(message)));
    }
    authLogger.finest(
      'onAuthStateChange: ${state.event.name} '
      '(user: ${state.session?.user.id})',
    );
    _onAuthStateChangeController.add(state);
    _onAuthStateChangeControllerSync.add(state);
  }

  /// Builds the [AuthState] for [event], `null` when [event] carries a
  /// session and [session] is missing.
  AuthState? _authStateFor(
    AuthChangeEvent event,
    Session? session, {
    required bool fromBroadcast,
    SignOutReason? signOutReason,
  }) {
    return switch (event) {
      AuthChangeEvent.initialSession => AuthInitialSession(session),
      AuthChangeEvent.signedOut => AuthSignedOut(
        reason: signOutReason,
        fromBroadcast: fromBroadcast,
      ),
      _ when session == null => null,
      AuthChangeEvent.signedIn => AuthSignedIn(
        session,
        fromBroadcast: fromBroadcast,
      ),
      AuthChangeEvent.tokenRefreshed => AuthTokenRefreshed(
        session,
        fromBroadcast: fromBroadcast,
      ),
      AuthChangeEvent.userUpdated => AuthUserUpdated(
        session,
        fromBroadcast: fromBroadcast,
      ),
      AuthChangeEvent.passwordRecovery => AuthPasswordRecovery(
        session,
        fromBroadcast: fromBroadcast,
      ),
      AuthChangeEvent.mfaChallengeVerified => AuthMfaChallengeVerified(
        session,
        fromBroadcast: fromBroadcast,
      ),
    };
  }

  /// For internal use only.
  @internal
  Object notifyException(Object exception, [StackTrace? stackTrace]) {
    authLogger.warning('Notifying exception', exception, stackTrace);
    if (_isDisposed) {
      return exception;
    }
    _onAuthStateChangeController.addError(
      exception,
      stackTrace ?? StackTrace.current,
    );
    return exception;
  }

  Future<JWK?> _fetchJwk(String kid) async {
    final cachedAt = _jwksCachedAt;
    final cachedJwk = _jwks?.keys.firstWhereOrNull((key) => key.keyId == kid);
    final isFresh =
        cachedAt != null &&
        clock.now().difference(cachedAt) < AuthConstants.jwksTtl;
    if (isFresh && cachedJwk != null) {
      return cachedJwk;
    }
    final isForcedRefetch = isFresh && cachedJwk == null;
    final allowedAt = _jwksRefetchAllowedAt;
    if (isForcedRefetch &&
        allowedAt != null &&
        clock.now().isBefore(allowedAt)) {
      return null;
    }

    final JWKSet jwks;
    try {
      jwks = await (_pendingJwksFetch ??= _fetchJwks().whenComplete(
        () => _pendingJwksFetch = null,
      ));
    } catch (_) {
      if (isForcedRefetch) {
        _backOffJwksRefetch();
      }
      rethrow;
    }
    final jwk = jwks.keys.firstWhereOrNull((key) => key.keyId == kid);
    if (jwk != null) {
      _jwksRefetchFailures = 0;
      _jwksRefetchAllowedAt = null;
    } else if (isForcedRefetch) {
      _backOffJwksRefetch();
    }
    return jwk;
  }

  void _backOffJwksRefetch() {
    final now = clock.now();
    final allowedAt = _jwksRefetchAllowedAt;
    if (allowedAt != null && now.isBefore(allowedAt)) {
      return;
    }
    final backoff =
        AuthConstants.jwksMinRefetchBackoff * (1 << _jwksRefetchFailures);
    if (backoff < AuthConstants.jwksMaxRefetchBackoff) {
      _jwksRefetchFailures++;
      _jwksRefetchAllowedAt = now.add(backoff);
    } else {
      _jwksRefetchAllowedAt = now.add(AuthConstants.jwksMaxRefetchBackoff);
    }
  }

  Future<JWKSet> _fetchJwks() async {
    final fetchedAt = clock.now();
    final jwksResponse = await _fetch.requestObject(
      '$_url/.well-known/jwks.json',
      HttpMethod.get,
      options: AuthRequestOptions(headers: _headers),
    );

    final jwks = JWKSet.fromJson(jwksResponse);
    _jwks = jwks;
    _jwksCachedAt = fetchedAt;
    return jwks;
  }

  /// Extracts the JWT claims present in the access token by first verifying the
  /// JWT against the server's JSON Web Key Set endpoint
  /// `/.well-known/jwks.json` which is often cached, resulting in significantly
  /// faster responses. Prefer this method over [getUser] which always
  /// sends a request to the Auth server for each JWT.
  ///
  /// If the project is not using an asymmetric JWT signing key (like ECC or
  /// RSA), or the JWT header does not carry a `kid`, it always sends a
  /// request to the Auth server (similar to [getUser]) to verify the JWT.
  ///
  /// For JWTs signed with RS256, ES256, ES384, ES512 or EdDSA over Ed25519 that
  /// carry a `kid`, the JWKS is fetched from the server on the first call and
  /// cached for subsequent calls. The cache is refreshed automatically after 10
  /// minutes. Concurrent calls share a single JWKS request. A token whose `kid`
  /// is not in the cache triggers a refetch. While refetches keep failing to
  /// resolve the `kid`, the next one waits 1, 2, 4, 8 and then 16 seconds, and
  /// a token that arrives earlier is verified through the Auth server like
  /// [getUser]. A refetch that resolves the `kid` clears the wait. A token
  /// without an `alg`, or with one this client cannot verify, is verified
  /// through the Auth server as well, and so is a token whose key this client
  /// cannot verify with, such as a key whose `alg` and `crv` disagree. A JWKS
  /// download that fails, or whose body is not a JWK Set with a `keys` array,
  /// throws and leaves the cache as it was.
  ///
  /// The algorithm a token is verified with comes from its key, and the
  /// token's `alg` must name it. A locally verified token whose `nbf` is more
  /// than 60 seconds ahead of the local clock is rejected as not yet valid.
  ///
  /// [jwt] An optional specific JWT you wish to verify, not the one you
  ///       can obtain from [currentSession].
  /// [options] Various additional options that allow you to customize the
  ///           behavior of this method.
  ///
  /// Returns a [GetClaimsResponse] containing the JWT claims, or throws an
  /// [AuthException] on error, and a [FormatException] when the JWKS download
  /// answers with a body that is not a JWK Set.
  Future<GetClaimsResponse> getClaims([
    String? jwt,
    GetClaimsOptions? options,
  ]) async {
    String token = jwt ?? '';

    if (token.isEmpty) {
      token = await _userAccessToken();
    }

    final decoded = decodeJwt(token);

    if (!(options?.allowExpired ?? false)) {
      validateExpiration(decoded.payload.expiresAt);
    }

    final algorithm = decoded.header.algorithm;
    final keyId = decoded.header.keyId;
    final signingKey =
        (algorithm == null ||
            !_localAlgorithms.contains(algorithm) ||
            keyId == null)
        ? null
        : await _fetchJwk(keyId);
    final boundAlgorithm = signingKey == null
        ? null
        : _boundAlgorithm(signingKey);

    if (signingKey == null || algorithm == null || boundAlgorithm == null) {
      await getUser(token);
      return GetClaimsResponse(
        claims: decoded.payload,
        header: decoded.header,
        signature: decoded.signature,
      );
    }

    if (!_namesAlgorithm(algorithm, boundAlgorithm)) {
      throw AuthInvalidJwtException(
        'Invalid JWT: the header algorithm $algorithm does '
        'not match the signing key',
      );
    }

    final signatureLength = _ecdsaSignatureLengths[boundAlgorithm];
    if (signatureLength != null &&
        decoded.signature.length != signatureLength) {
      throw AuthInvalidJwtException(
        'Invalid JWT signature: an $algorithm signature is '
        '$signatureLength bytes long',
      );
    }

    final bool isVerified;
    try {
      isVerified = boundAlgorithm.verify(
        signingKey.publicKey,
        utf8.encode('${decoded.raw.header}.${decoded.raw.payload}'),
        Uint8List.fromList(decoded.signature),
      );
    } catch (error) {
      throw AuthInvalidJwtException('Invalid JWT signature: $error');
    }
    if (!isVerified) {
      throw AuthInvalidJwtException('Invalid JWT signature');
    }

    final notBefore = decoded.payload.notBefore;
    final latestNotBefore =
        clock
            .now()
            .add(AuthConstants.jwtNotBeforeLeeway)
            .millisecondsSinceEpoch ~/
        1000;
    if (notBefore != null && notBefore > latestNotBefore) {
      throw AuthException('JWT is not yet valid');
    }

    return GetClaimsResponse(
      claims: decoded.payload,
      header: decoded.header,
      signature: decoded.signature,
    );
  }
}

/// The header algorithms [AuthClient.getClaims] verifies locally.
const _localAlgorithms = {
  'RS256',
  'ES256',
  'ES384',
  'ES512',
  'EdDSA',
  'Ed25519',
};

/// The algorithm a token verified with [key] is checked with.
///
/// It is bound from the type and curve of the key, and the `alg` of the key
/// must name it when present. Null when this client cannot verify with [key],
/// including when its `alg` and curve disagree.
JWTAlgorithm? _boundAlgorithm(JWK key) {
  final algorithm = switch (key.keyType) {
    'RSA' => JWTAlgorithm.RS256,
    'EC' => switch (key['crv']) {
      'P-256' => JWTAlgorithm.ES256,
      'P-384' => JWTAlgorithm.ES384,
      'P-521' => JWTAlgorithm.ES512,
      _ => null,
    },
    'OKP' when key['crv'] == 'Ed25519' => JWTAlgorithm.EdDSA,
    _ => null,
  };
  final keyAlgorithm = key.algorithm;
  if (algorithm == null || keyAlgorithm == null) {
    return algorithm;
  }
  return _namesAlgorithm(keyAlgorithm, algorithm) ? algorithm : null;
}

/// Whether the `alg` value [name] names [algorithm], which for `EdDSA` over
/// Ed25519 is either `EdDSA` or `Ed25519`.
bool _namesAlgorithm(String name, JWTAlgorithm algorithm) =>
    name == algorithm.name ||
    (algorithm == JWTAlgorithm.EdDSA && name == 'Ed25519');

const _ecdsaSignatureLengths = {
  JWTAlgorithm.ES256: 64,
  JWTAlgorithm.ES384: 96,
  JWTAlgorithm.ES512: 132,
};
