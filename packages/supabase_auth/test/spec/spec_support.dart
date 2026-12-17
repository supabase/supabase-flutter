// What the spec tests of this package share: the devices of a scenario, and
// the steps and the errors that more than one capability names. The spec
// tests are the files next to this one, see packages/spec_test/README.md.

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:dotenv/dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_auth/src/pkce_verifier_store.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import '../utils.dart';

final _env = DotEnv()..load();
final _authUrl = getAuthUrl(_env);
final _anonKey = getAnonToken(_env);
final _serviceRoleKey = getServiceRoleToken(_env);

const _password = 'The.Pa55word!';
var _users = 0;

Map<String, String> _keyHeaders(String key) => {
  'Authorization': 'Bearer $key',
  'apikey': key,
};

bool _isTokenRefresh(RecordedRequest request) =>
    request.url.path.endsWith('/token') &&
    request.url.queryParameters['grant_type'] == 'refresh_token';

/// A request of a [SpecDevice] to the local stack, and its answer.
typedef SpecExchange = ({RecordedRequest request, http.Response response});

/// The storage of a [SpecDevice]. A test can read everything it holds.
class SpecStorage extends AuthAsyncStorage {
  /// Everything the auth client stored, by its key.
  final items = <String, String>{};

  @override
  Future<String?> getItem(String key) async => items[key];

  @override
  Future<void> setItem(String key, String value) async {
    items[key] = value;
  }

  @override
  Future<void> removeItem(String key) async {
    items.remove(key);
  }
}

/// A request a test paused, see [SpecDevice.holdLogoutRequest] and
/// [SpecDevice.holdRefreshAnswer].
class SpecHold {
  final _reached = Completer<void>();
  final _released = Completer<void>();

  /// Completes when the request is paused.
  Future<void> get reached => _reached.future;

  /// Lets the request go on.
  void release() => _released.complete();

  Future<void> _pause() {
    if (!_reached.isCompleted) _reached.complete();
    return _released.future;
  }
}

/// A device of a scenario: an auth client with its own storage.
///
/// Its requests go to the local stack, or the test answers them itself in a
/// scenario tagged `@mock`. Either way [network] records them. The device is
/// disposed when the test ends.
class SpecDevice {
  SpecDevice._(this.auth, this.network, this.storage, this._server) {
    _subscription = auth.onAuthStateChange.listen((state) {
      events.add(state.event);
      if (state is AuthSignedOut) signOutReasons.add(state.reason);
    }, onError: (_) {});
    addTearDown(_dispose);
  }

  /// A device with no session, whose requests go to the local stack.
  factory SpecDevice.onStack() {
    final network = MockSupabaseHttpClient();
    final storage = SpecStorage();
    final device = SpecDevice._(
      AuthClient(
        url: _authUrl,
        headers: _keyHeaders(_anonKey),
        httpClient: network,
        autoRefreshToken: false,
        asyncStorage: storage,
        persistSession: true,
      ),
      network,
      storage,
      http.Client(),
    );
    network.stubHandler(device._forward);
    return device;
  }

  /// A device with no session, whose requests the test answers through
  /// [network] and the `answer` and `fail` methods.
  ///
  /// A failed token refresh is not sent again, so a scenario does not wait
  /// for the delays between the attempts.
  factory SpecDevice.mocked() {
    final network = MockSupabaseHttpClient();
    final storage = SpecStorage();
    return SpecDevice._(
      AuthClient(
        url: 'http://localhost:9999/auth/v1',
        httpClient: network,
        autoRefreshToken: false,
        asyncStorage: storage,
        persistSession: true,
        retryOptions: const SupabaseRetryOptions(enabled: false),
      ),
      network,
      storage,
      null,
    );
  }

  /// "A signed-in user": a new user of the local stack, signed in on a new
  /// device.
  static Future<SpecDevice> signedIn() async {
    final device = SpecDevice.onStack();
    final email =
        'spec-${DateTime.now().microsecondsSinceEpoch}-${_users++}@email.com';
    final response = await device.auth.signUp(
      email: email,
      password: _password,
    );
    expect(response.session, isNotNull, reason: 'The stack confirms sign-ups');
    device._email = email;
    await device.forgetSetup();
    return device;
  }

  /// "A signed-in user", on a device whose requests the test answers.
  static Future<SpecDevice> signedInMocked() async {
    final device = SpecDevice.mocked();
    await signInTestUser(device.auth);
    await device.forgetSetup();
    return device;
  }

  final AuthClient auth;

  /// Records every request of the device, and answers it in a mocked one.
  final MockSupabaseHttpClient network;

  final SpecStorage storage;

  /// The auth events since the last step of the setup.
  final events = <AuthChangeEvent>[];

  /// The reason of each sign-out event since the last step of the setup.
  final signOutReasons = <SignOutReason?>[];

  /// The requests the local stack answered since the last step of the setup,
  /// with their answers. Empty on a mocked device.
  final exchanges = <SpecExchange>[];

  final http.Client? _server;
  late final StreamSubscription<AuthState> _subscription;
  String? _email;

  /// The session the client holds. Throws when it holds none.
  Session get session => auth.currentSession!;

  /// The logout requests since the last step of the setup.
  List<RecordedRequest> get logoutRequests =>
      network.requestsTo('/logout', method: HttpMethod.post);

  /// The token refreshes since the last step of the setup.
  List<RecordedRequest> get refreshRequests =>
      network.requests.where(_isTokenRefresh).toList();

  /// The answers of the local stack to [refreshRequests].
  List<http.Response> get refreshAnswers => [
    for (final exchange in exchanges)
      if (_isTokenRefresh(exchange.request)) exchange.response,
  ];

  /// The answers of the local stack to [logoutRequests].
  List<http.Response> get logoutAnswers => [
    for (final exchange in exchanges)
      if (exchange.request.url.path.endsWith('/logout')) exchange.response,
  ];

  /// The session the local stack answered the only token refresh with.
  Session get refreshedSession => Session.fromJson(
    jsonDecode(refreshAnswers.single.body) as Map<String, dynamic>,
  );

  /// "A user signed in on two devices": the user of this device, signed in on
  /// a second device.
  Future<SpecDevice> signedInOnSecondDevice() async {
    final second = SpecDevice.onStack();
    await second.auth.signInWithPassword(email: _email, password: _password);
    second._email = _email;
    await second.forgetSetup();
    return second;
  }

  /// Forgets the requests and the auth events so far, so the test asserts on
  /// what the step under test does.
  Future<void> forgetSetup() async {
    await pumpEventQueue();
    events.clear();
    signOutReasons.clear();
    network.requests.clear();
    exchanges.clear();
  }

  /// "The stored access token has expired": stores the session again as one
  /// the device received two hours ago, which is what the client judges the
  /// expiry by. The refresh token stays valid.
  Future<void> expireAccessToken() async {
    auth.signInWithSession(
      session.copyWith(
        receivedAt: clock.now().subtract(const Duration(hours: 2)),
      ),
    );
    expect(session.isExpired, isTrue);
    await forgetSetup();
  }

  /// "An unfinished PKCE sign-in has left its code verifier in storage."
  Future<void> startPkceSignIn() async {
    await auth.getOAuthSignInUrl(provider: OAuthProvider.google);
    expect(await _pkceVerifiers.pending(), isNotEmpty);
    await forgetSetup();
  }

  /// "The logout request is held": it does not reach the server before the
  /// test releases it.
  SpecHold holdLogoutRequest() {
    final hold = SpecHold();
    network.stubHandler(
      (request) async {
        await hold._pause();
        return _forward(request);
      },
      method: HttpMethod.post,
      path: '/logout',
    );
    return hold;
  }

  /// "A token refresh is sent and its answer is held": the server answers the
  /// next token refresh, and the client gets the answer when the test
  /// releases it.
  SpecHold holdRefreshAnswer() {
    final hold = SpecHold();
    network.stubHandler(
      (request) async {
        final response = await _forward(request);
        await hold._pause();
        return response;
      },
      method: HttpMethod.post,
      path: '/token',
      query: {'grant_type': 'refresh_token'},
      times: 1,
    );
    return hold;
  }

  /// "The server answers the logout request with [statusCode]", and with
  /// [errorCode] when the answer has one. With [times], it answers that many
  /// logout requests this way, and the ones after them as it was told before.
  void answerLogout(int statusCode, {String? errorCode, int? times}) {
    if (statusCode == 204) {
      network.stubSignOut(times: times);
      return;
    }
    network.stub(
      _errorBody(statusCode, errorCode),
      method: HttpMethod.post,
      path: '/logout',
      statusCode: statusCode,
      times: times,
    );
  }

  /// "The logout request fails with a network failure."
  void failLogout() {
    network.stubError(
      http.ClientException('No network'),
      method: HttpMethod.post,
      path: '/logout',
    );
  }

  /// "The server answers the token refresh with [statusCode]", and with
  /// [errorCode] when the answer has one.
  void answerRefresh(int statusCode, {String? errorCode}) {
    network.stub(
      _errorBody(statusCode, errorCode),
      method: HttpMethod.post,
      path: '/token',
      query: {'grant_type': 'refresh_token'},
      statusCode: statusCode,
    );
  }

  /// "The token refresh fails with a network failure."
  void failRefresh() {
    network.stubError(
      http.ClientException('No network'),
      method: HttpMethod.post,
      path: '/token',
      query: {'grant_type': 'refresh_token'},
    );
  }

  /// "The server answers the token refresh with a new session." Returns that
  /// session.
  Session answerRefreshWithNewSession() {
    final json = testSessionResponseJson(
      accessToken: unsignedTestJwt({
        'sub': testUserId,
        'exp': clock.now().millisecondsSinceEpoch ~/ 1000 + 3600,
        'session_id': 'refreshed',
      }),
      refreshToken: 'refreshed-refresh-token',
    );
    network.stub(
      json,
      method: HttpMethod.post,
      path: '/token',
      query: {'grant_type': 'refresh_token'},
    );
    return Session.fromJson(json);
  }

  /// "No session is stored": the client holds none, and neither does the
  /// storage.
  Future<void> expectNoSession() async {
    await pumpEventQueue();
    expect(auth.currentSession, isNull, reason: 'The session of the client');
    expect(storage.items[auth.storageKey], isNull, reason: 'In the storage');
  }

  /// "The session is still stored", for [expected]: the client holds its
  /// tokens, and so does the storage.
  Future<void> expectSession(Session expected) async {
    await pumpEventQueue();
    final stored = storage.items[auth.storageKey];
    expect(stored, isNotNull, reason: 'In the storage');
    for (final actual in [
      auth.currentSession,
      Session.fromJson(jsonDecode(stored!) as Map<String, dynamic>),
    ]) {
      expect(actual?.accessToken, expected.accessToken);
      expect(actual?.refreshToken, expected.refreshToken);
    }
  }

  /// "No PKCE code verifier is stored."
  Future<void> expectNoPkceVerifier() async {
    expect(await _pkceVerifiers.pending(), isEmpty);
  }

  /// The local stack answered the only token refresh with [statusCode] and
  /// [errorCode], which is the answer the scenario is about.
  void expectRefreshAnswer(int statusCode, String errorCode) =>
      _expectAnswer(refreshAnswers.single, statusCode, errorCode);

  /// The local stack answered the only logout request with [statusCode] and
  /// [errorCode], which is the answer the scenario is about.
  void expectLogoutAnswer(int statusCode, String errorCode) =>
      _expectAnswer(logoutAnswers.single, statusCode, errorCode);

  void _expectAnswer(http.Response answer, int statusCode, String errorCode) {
    expect(answer.statusCode, statusCode, reason: answer.body);
    expect(
      (jsonDecode(answer.body) as Map<String, dynamic>)['code'],
      errorCode,
      reason: answer.body,
    );
  }

  PKCEVerifierStore get _pkceVerifiers =>
      PKCEVerifierStore(storage, storageKey: auth.storageKey);

  Future<http.Response> _forward(RecordedRequest request) async {
    final forwarded = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..bodyBytes = request.bodyBytes;
    final response = await http.Response.fromStream(
      await _server!.send(forwarded),
    );
    exchanges.add((request: request, response: response));
    return response;
  }

  Future<void> _dispose() async {
    await _subscription.cancel();
    await auth.dispose();
    _server?.close();
  }
}

/// The body the Auth server sends with an error, or the gateway in front of
/// it when [errorCode] is null.
Map<String, dynamic> _errorBody(int statusCode, String? errorCode) => {
  'code': ?errorCode,
  'message': 'The server answers $statusCode ${errorCode ?? ''}'.trim(),
};

Future<void> _withAdmin(Future<void> Function(AuthAdminApi admin) body) async {
  final client = AuthClient(
    url: _authUrl,
    headers: _keyHeaders(_serviceRoleKey),
    autoRefreshToken: false,
    flowType: AuthFlowType.implicit,
  );
  try {
    await body(client.admin);
  } finally {
    await client.dispose();
  }
}

/// "The user was deleted through the admin API."
Future<void> deleteUserOf(SpecDevice device) =>
    _withAdmin((admin) => admin.deleteUser(device.session.user.id));

/// "The user was banned through the admin API."
Future<void> banUserOf(SpecDevice device) => _withAdmin(
  (admin) => admin.updateUserById(
    device.session.user.id,
    attributes: AdminUserAttributes(banDuration: '1h'),
  ),
);

/// "The session has been inactive for longer than the timeout": waits for the
/// session inactivity timeout of the local stack, and a little more.
Future<void> letSessionTimeOut() => Future<void>.delayed(
  localStackSessionInactivityTimeout + const Duration(milliseconds: 300),
);

/// "A second client has refreshed the session twice, starting from the stored
/// refresh token." The refresh token [device] holds is then two refreshes
/// old.
Future<void> refreshTwiceOnSecondClient(SpecDevice device) async {
  var refreshToken = device.session.refreshToken;
  for (var refresh = 0; refresh < 2; refresh++) {
    final response = await http.post(
      Uri.parse('$_authUrl/token?grant_type=refresh_token'),
      headers: {'apikey': _anonKey, 'Content-Type': 'application/json'},
      body: jsonEncode({'refresh_token': refreshToken}),
    );
    expect(response.statusCode, 200, reason: response.body);
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    refreshToken = json['refresh_token'] as String;
  }
}

/// "The server's error": an error with the status of the answer and, when the
/// answer has one, its error code.
Matcher serverError(int statusCode, [String? errorCode]) => isA<AuthException>()
    .having(
      (error) => switch (error) {
        SupabaseApiException(:final statusCode) => statusCode,
        _ => null,
      },
      'statusCode',
      statusCode,
    )
    .having((error) => error.errorCode, 'errorCode', errorCode);

/// Stands for the status of an answer in a step that fails with a network
/// failure, where the server gives no answer.
const int? networkFailure = null;

/// The access token [request] carries as its bearer credential.
String? bearerOf(RecordedRequest request) {
  final authorization = request.headers['authorization'];
  return authorization == null || !authorization.startsWith('Bearer ')
      ? null
      : authorization.substring('Bearer '.length);
}

/// Waits until [future] is over, whether it succeeds or fails.
Future<void> settled(Future<Object?> future) =>
    future.then((_) {}, onError: (_) {});

/// "The SDK's retryable network error."
final Matcher networkError = isA<AuthRetryableFetchException>();

/// "The refresh error" of a sign-out with [scope] that removed the session:
/// the SDK wraps the error of the token refresh, [cause], in an
/// [AuthSessionsNotRevokedException].
Matcher sessionsNotRevoked(SignOutScope scope, Matcher cause) =>
    isA<AuthSessionsNotRevokedException>()
        .having((error) => error.scope, 'scope', scope)
        .having((error) => error.cause, 'cause', cause);
