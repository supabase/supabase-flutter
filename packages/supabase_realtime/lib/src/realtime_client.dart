import 'dart:async';
import 'dart:core';

import 'package:collection/collection.dart';
import 'package:http/http.dart';
import 'package:http_parser/http_parser.dart';
import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_realtime/src/constants.dart';
import 'package:supabase_realtime/src/logger.dart';
import 'package:supabase_realtime/src/retry_timer.dart';
import 'package:supabase_realtime/src/serializer.dart';
import 'package:supabase_realtime/src/websocket/websocket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Opens the WebSocket connection used by a [RealtimeClient].
typedef WebSocketTransport =
    WebSocketChannel Function(
      String url,
      Map<String, String> headers,
    );

/// Serializes an outgoing message into the `String` or binary frame written to
/// the WebSocket.
///
/// The serialization can run on a background isolate: frames are written to
/// the socket in the order the messages were pushed, even when a later encode
/// completes first.
typedef RealtimeEncode = Future<Object> Function(RealtimeMessage message);

/// Deserializes a raw incoming WebSocket frame (`String` or binary) into a
/// message.
///
/// The deserialization can run on a background isolate: messages are
/// dispatched to the channels in the order the frames were received, even when
/// a later decode completes first.
typedef RealtimeDecode = Future<RealtimeMessage> Function(Object frame);

/// Event details for when the connection closed.
class RealtimeCloseEvent {
  const RealtimeCloseEvent({
    required this.code,
    required this.reason,
  });

  /// Web socket protocol status codes for when a connection is closed.
  ///
  /// The full list can be found at the following:
  ///
  /// https://datatracker.ietf.org/doc/html/rfc6455#section-7.4
  final int code;

  /// Connection closed reason sent from the server
  ///
  /// https://datatracker.ietf.org/doc/html/rfc6455#section-7.1.6
  final String? reason;

  @override
  String toString() {
    return 'RealtimeCloseEvent(code: $code, reason: $reason)';
  }
}

/// The lifecycle status of a heartbeat reported to
/// [RealtimeClient.onHeartbeat].
enum RealtimeHeartbeatStatus {
  /// The heartbeat was sent to the server.
  sent,

  /// The server replied successfully.
  ok,

  /// The server replied with an error.
  error,

  /// The previous heartbeat's reply never arrived; the connection is closed
  /// and reconnection begins.
  timeout,
}

/// The status of the WebSocket connection reported by
/// [RealtimeClient.onStatusChange].
enum RealtimeConnectionStatus {
  /// The connection is open and messages can be sent and received.
  open,

  /// The connection is closed, either because [RealtimeClient.disconnect] was
  /// called or because it dropped, in which case the client reconnects with
  /// backoff. [RealtimeClient.connectionState] tells the two apart.
  closed,
}

/// A connection status change emitted by [RealtimeClient.onStatusChange].
class RealtimeConnectionStatusChange {
  const RealtimeConnectionStatusChange(this.status, [this.closeEvent]);

  /// The new status of the WebSocket connection.
  final RealtimeConnectionStatus status;

  /// The close code and reason sent by the server, `null` for
  /// [RealtimeConnectionStatus.open] and for a close without one.
  final RealtimeCloseEvent? closeEvent;

  @override
  String toString() =>
      'RealtimeConnectionStatusChange(status: ${status.name}, '
      'closeEvent: $closeEvent)';
}

/// Manages a persistent WebSocket connection to the Supabase Realtime server.
///
/// [RealtimeClient] is the central hub for all real-time communication. It owns
/// the WebSocket lifecycle — opening, closing, and reconnecting with
/// exponential backoff — and multiplexes multiple [RealtimeChannel]
/// subscriptions over a single connection.
///
/// **Responsibilities:**
/// - Establishes and maintains the WebSocket connection to [endpoint].
/// - Sends periodic heartbeat messages to detect stale connections and
///   reconnects automatically when a heartbeat goes unanswered.
/// - Encodes outgoing messages and decodes incoming messages (JSON by default).
/// - Manages a registry of [RealtimeChannel] instances, routing inbound
///   messages to the correct channel by topic.
/// - Refreshes the access token and propagates it to all joined channels so
///   that subscriptions remain authorized across token rotations.
///
/// **Key collaborators:**
/// - [RealtimeChannel] — created via [channel] and registered here; the client
///   dispatches server messages to each channel by topic.
/// - `RetryTimer` — drives the reconnect backoff strategy.
/// - [WebSocketTransport] — injectable transport layer used in tests.
///
/// **Lifecycle:**
/// 1. Construct with an endpoint URL and optional configuration.
/// 2. Call [connect] to open the WebSocket. The client begins heartbeating
///    immediately and reconnects on unexpected disconnections.
/// 3. Create channels with [channel], subscribe to events, and call
///    `RealtimeChannel.subscribe()` to join server-side topics.
/// 4. Call [removeAllChannels] when real-time functionality is no longer
///    needed; this unsubscribes every channel and closes the underlying
///    socket. [disconnect] only closes the socket: the channels stay
///    registered and rejoin when the client next connects.
///
/// **Platform notes:**
/// - Works on all Dart platforms (Flutter mobile/desktop, web, server).
/// - On web, the underlying [WebSocketChannel] uses the browser WebSocket API.
class RealtimeClient {
  /// Initializes the Socket
  ///
  /// [endpoint] The string WebSocket endpoint, ie, "ws://example.com/socket",
  /// "wss://example.com", or "/socket" (which inherits the host and protocol).
  ///
  /// [transport] The Websocket Transport, for example WebSocket.
  ///
  /// [timeout] The default timeout to trigger push timeouts. Also bounds a
  /// custom [encode] or [decode] call, so one that never completes fails
  /// after [timeout] instead of stalling every write or dispatch chained
  /// after it. A [customAccessToken] call whose future does not complete
  /// within [timeout] fails with a [TimeoutException]. Synchronous work in the
  /// callback is not interrupted.
  ///
  /// [connectionCloseTimeout] The timeout to wait for the connection to close
  /// before dismissing the result. Defaults to 6 seconds.
  ///
  /// [parameters] The optional parameters to pass when connecting.
  ///
  /// [headers] The optional headers to pass when connecting.
  ///
  /// [heartbeatInterval] The interval at which to send a heartbeat message.
  ///
  /// [disconnectOnEmptyChannelsAfter] The delay before disconnecting the socket
  /// once the last channel is removed. If a new channel is created before the
  /// delay elapses, the pending disconnect is cancelled and the open socket is
  /// reused. Pass [Duration.zero] to disconnect immediately. Defaults to twice
  /// the heartbeat interval.
  ///
  /// [encode] Overrides how outgoing messages are serialized, for example to
  /// serialize on a background isolate. Defaults to the built-in codec.
  ///
  /// [decode] Overrides how incoming frames are deserialized. Defaults to the
  /// built-in codec.
  ///
  /// [reconnectAfter] The optional function that returns the delay before
  /// each reconnect attempt, starting at attempt 1. The attempt count resets
  /// when a socket opens. Defaults to a random delay between zero and
  /// `min(30 s, 1 s × 2^(attempt − 1))`.
  ///
  /// [networkReachability] Reports from a platform network monitor whether
  /// the device can reach the network, starting with the current state.
  /// While the client waits out a reconnect backoff, a `true` report cuts the
  /// wait short and reconnects, no sooner than 2 seconds after the previous
  /// attempt started. The first report and `false` reports are ignored, and
  /// the client never waits for a report before connecting.
  ///
  /// [logLevel] Specifies the log level for the connection on the server.
  RealtimeClient(
    String endpoint, {
    WebSocketTransport? transport,
    this.timeout = RealtimeConstants.defaultTimeout,
    this.connectionCloseTimeout =
        RealtimeConstants.defaultConnectionCloseTimeout,
    this.heartbeatInterval = RealtimeConstants.defaultHeartbeatInterval,
    Duration? disconnectOnEmptyChannelsAfter,
    this.encode,
    this.decode,
    TimerCalculation? reconnectAfter,
    Map<String, String>? headers,
    Map<String, String> parameters = const {},
    RealtimeLogLevel? logLevel,
    this.httpClient,
    this.customAccessToken,
    Stream<bool>? networkReachability,
  }) : endpoint = _socketEndpoint(endpoint, logLevel),
       _headers = CaseInsensitiveMap.from(RealtimeConstants.defaultHeaders)
         ..addAll({...?headers}),
       parameters = Map.unmodifiable(parameters),
       transport = transport ?? createWebSocketClient {
    realtimeLogger.config(
      'Initialize RealtimeClient with endpoint: '
      '${Uri.parse(this.endpoint).loggable}, timeout: $timeout, '
      'heartbeatInterval: $heartbeatInterval, '
      'logLevel: ${logLevel?.name}',
    );
    realtimeLogger.finest(
      'Initialize with headers: ${_headers.loggableNames}, '
      'parameters: ${parameters.keys.toList()}',
    );
    final customJWT = _headers
        .header(HttpHeader.authorization)
        ?.split(' ')
        .last;
    _accessToken = customJWT ?? parameters['apikey'];

    this.disconnectOnEmptyChannelsAfter =
        disconnectOnEmptyChannelsAfter ?? (heartbeatInterval * 2);

    this.reconnectAfter = reconnectAfter ?? RetryTimer.reconnectBackoff;
    _reconnectTimer = RetryTimer(
      () => unawaited(_reconnect()),
      this.reconnectAfter,
    );
    _networkReachabilitySubscription = networkReachability
        ?.skip(1)
        .where((reachable) => reachable)
        .listen(
          (_) => _onNetworkReachable(),
          onError: (Object error) => realtimeLogger.warning(
            'Network reachability report failed',
            error,
          ),
        );
  }

  /// The JWT access token used for channel subscription authorization and
  /// Realtime RLS.
  ///
  /// Set it with [setAccessToken], which also propagates the token to every
  /// joined channel.
  String? get accessToken => _accessToken;
  String? _accessToken;

  /// Incremented whenever an access token resolution starts and on
  /// [disconnect], so a slower, earlier resolution cannot overwrite the token
  /// of a later one.
  int _accessTokenResolution = 0;

  /// Whether a heartbeat is waiting on [customAccessToken], so overlapping
  /// heartbeats share one provider request instead of superseding each other.
  bool _refreshingAccessTokenOnHeartbeat = false;

  /// The channels registered on this client, as an unmodifiable view.
  ///
  /// Create channels with [channel] and remove them with [removeChannel] or
  /// [removeAllChannels].
  List<RealtimeChannel> get channels => List.unmodifiable(_channels);
  final List<RealtimeChannel> _channels = [];

  /// The resolved WebSocket endpoint, including the `/websocket` path and,
  /// when `logLevel` was passed to the constructor, the `log_level` query
  /// parameter.
  final String endpoint;

  /// The headers sent when connecting, as an unmodifiable view.
  ///
  /// Pass headers to the constructor instead of mutating them here. A client
  /// managed by a `SupabaseClient` gets its headers replaced through the
  /// internal [replaceHeaders] when `SupabaseClient.headers` is assigned.
  Map<String, String> get headers => Map.unmodifiable(_headers);
  final Map<String, String> _headers;

  /// The query parameters sent when connecting, as an unmodifiable map.
  final Map<String, String> parameters;

  /// The timeout to wait for the connection to close before dismissing the
  /// result.
  final Duration connectionCloseTimeout;

  /// The default timeout for push and codec calls.
  final Duration timeout;

  /// Opens the underlying WebSocket connection.
  final WebSocketTransport transport;

  /// Used instead of the default HTTP client for a broadcast sent with
  /// `RealtimeChannel.httpSend` or `RealtimeChannel.httpSendBinary`.
  final Client? httpClient;

  /// The interval at which a heartbeat message is sent.
  final Duration heartbeatInterval;
  Timer? _heartbeatTimer;

  /// How long [probeConnection] waits for the reply to its heartbeat.
  static const livenessProbeTimeout = Duration(seconds: 5);

  /// Fails the connection when [probeConnection] gets no reply in time.
  Timer? _livenessProbeDeadline;

  /// Delay before the socket is disconnected once the last channel has been
  /// removed. [Duration.zero] disconnects immediately. Defaults to twice the
  /// heartbeat interval.
  @internal
  late final Duration disconnectOnEmptyChannelsAfter;

  /// Timer that fires the deferred disconnect once all channels are gone.
  ///
  /// Cancelled when a new channel is created or the client disconnects before
  /// it fires, so that quickly switching channels reuses the open socket.
  Timer? _pendingDisconnectTimer;

  /// Reference ID of the most recently sent heartbeat.
  ///
  /// Used to keep track of whether the client is connected to the server.
  String? _pendingHeartbeatRef;

  /// The reference ID of the most recently sent heartbeat.
  @internal
  @visibleForTesting
  String? get pendingHeartbeatRef => _pendingHeartbeatRef;

  /// Counter used by [makeRef] to generate a unique reference ID for every
  /// pushed message, including heartbeats.
  int _ref = 0;

  /// The most recently generated message reference.
  @internal
  @visibleForTesting
  int get ref => _ref;

  /// Overrides [ref], so a test can force the next generated reference.
  @internal
  @visibleForTesting
  set ref(int value) => _ref = value;

  late final RetryTimer _reconnectTimer;

  StreamSubscription<bool>? _networkReachabilitySubscription;

  /// The shortest time between the start of an attempt and a reconnect that
  /// a network reachability report causes, so a flapping network does not
  /// start an attempt on every report.
  static const _networkWakeSpacing = Duration(seconds: 2);

  /// Runs for [_networkWakeSpacing] after each connection attempt starts.
  Timer? _networkWakeSpacingTimer;

  /// Whether a reachability report arrived during [_networkWakeSpacingTimer],
  /// so the reconnect starts once it ends.
  bool _networkWakePending = false;
  static const Serializer _serializer = Serializer();

  /// The Realtime wire protocol version, sent as the `vsn` parameter.
  static const String _protocolVersion = '2.0.0';

  /// Serializes outgoing messages, or `null` to use the built-in codec.
  final RealtimeEncode? encode;

  /// Deserializes incoming frames, or `null` to use the built-in codec.
  final RealtimeDecode? decode;

  /// Returns the delay before the next reconnect attempt.
  late final TimerCalculation reconnectAfter;

  /// The underlying WebSocket connection, or `null` when disconnected.
  WebSocketChannel? get connection => _connection;
  WebSocketChannel? _connection;

  StreamSubscription<dynamic>? _connectionSubscription;

  /// The close of the socket that [_disconnect] waits for, or `null` when no
  /// close is in progress.
  Future<void>? _closing;

  /// Counts the calls to [_disconnect], so that a [connect] waiting for a
  /// close can tell that a later disconnect was requested meanwhile.
  int _disconnectCount = 0;

  /// How many times the socket has been disconnected, so that a caller can
  /// tell whether another disconnect followed its own.
  @internal
  int get disconnectCount => _disconnectCount;

  /// Messages pushed while the socket was not connected, sent out once a
  /// connection is next established.
  ///
  /// A join that its channel has since resent is dropped instead of sent.
  final List<RealtimeMessage> _sendBuffer = [];

  /// Messages pushed while the socket was not connected, as an unmodifiable
  /// view.
  @internal
  @visibleForTesting
  List<RealtimeMessage> get sendBuffer => List.unmodifiable(_sendBuffer);

  final _statusController =
      StreamController<RealtimeConnectionStatusChange>.broadcast();
  final _messageController = StreamController<RealtimeMessage>.broadcast();

  final _heartbeatController =
      StreamController<RealtimeHeartbeatStatus>.broadcast();

  bool _isDisposed = false;

  /// Whether [dispose] has been called.
  @internal
  bool get isDisposed => _isDisposed;

  /// The most recent write that is waiting on an asynchronous [encode], or
  /// `null` when every pushed message has reached the socket.
  ///
  /// Encoding starts as soon as the message is pushed, only the write to the
  /// sink is chained, so that a slow encode does not hold back the ones after
  /// it any longer than the ordering requires.
  Future<void>? _pendingWrite;

  /// The most recent dispatch that is waiting on an asynchronous [decode], or
  /// `null` when every received frame has been dispatched.
  Future<void>? _pendingDispatch;

  /// The current state of the socket, or `null` before the first [connect].
  SocketState? get connectionState => _connectionState;
  SocketState? _connectionState;

  /// Resolves the access token used for a connection, a reconnection and
  /// every heartbeat, instead of the token passed to [setAccessToken].
  ///
  /// A call whose future does not complete within [timeout] fails with a
  /// [TimeoutException] and its late result is dropped. Synchronous work in
  /// the callback is not interrupted.
  final Future<String?> Function()? customAccessToken;

  /// Connects the socket.
  ///
  /// A failed connection is retried with [reconnectAfter], unless the server
  /// refused the upgrade with HTTP status 401, 403 or 404. Then the error is
  /// reported and the client waits for the next connect, such as from a
  /// channel subscribing.
  ///
  /// While the socket is closing, or a dropped socket is being cleaned up,
  /// this waits for that to finish and then opens a new socket, unless
  /// another connect opened one in the meantime. A [disconnect] requested
  /// during that wait cancels this connect. Does nothing once the client is
  /// disposed.
  @internal
  Future<void> connect() async {
    if (_isDisposed) return;
    final closing = _closing;
    if (closing != null) {
      final disconnectCountBefore = _disconnectCount;
      await closing.catchError((Object _) {});
      if (disconnectCountBefore != _disconnectCount) return;
    }
    if (_connection != null) {
      if (_connectionState != SocketState.closed) {
        return;
      }
      if (!await _disconnectBeforeConnect()) return;
    }

    final WebSocketChannel localConnection;
    try {
      realtimeLogger.fine('Connecting');
      _startNetworkWakeSpacing();
      _connectionState = SocketState.connecting;
      _reconnectTimer.cancel();
      realtimeLogger.finest('Connecting to $_loggableEndpointUrl');
      localConnection = transport(endpointUrl, Map.of(_headers));
    } catch (error) {
      _onConnectFailed(error);
      return;
    }
    _connection = localConnection;

    try {
      try {
        await localConnection.ready;
      } catch (error) {
        // Bail out if disconnect() ran or a new connect() started during await
        if (_connection != localConnection) {
          return;
        }
        // Don't schedule a reconnect and emit error if connection has been
        // closed by the user or [disconnect] waits for the connection to be
        // ready before closing it.
        if (_connectionState != SocketState.disconnected &&
            _connectionState != SocketState.disconnecting) {
          _onConnectFailed(error);
        }
        return;
      }

      // Guard: bail out if disconnect() ran during the await
      if (_connection != localConnection ||
          _connectionState != SocketState.connecting) {
        return;
      }

      _connectionState = SocketState.open;

      _onConnectionOpen();
      _connectionSubscription = localConnection.stream.listen(
        (message) => onConnectionMessage(message),
        onError: _onConnectionError,
        onDone: () {
          // communication has been closed
          if (_connectionState != SocketState.disconnected &&
              _connectionState != SocketState.disconnecting) {
            _connectionState = SocketState.closed;
          }
          _onConnectionClose(null);
        },
      );
    } catch (error) {
      /// General error handling
      _onConnectionError(error);
    }
  }

  /// Closes the socket after a connection attempt failed with [error], and
  /// schedules a reconnect unless the server refused the upgrade for good.
  void _onConnectFailed(Object error) {
    _connectionState = SocketState.closed;
    _onConnectionError(error);
    final statusCode = refusedUpgradeStatusCode(error);
    if (_fatalUpgradeStatusCodes.contains(statusCode)) {
      realtimeLogger.warning(
        'Connection refused with HTTP status $statusCode, not reconnecting',
      );
    } else {
      _reconnectTimer.scheduleTimeout();
    }
  }

  /// The HTTP statuses of a refused upgrade that a reconnect with the same
  /// credentials cannot fix.
  static const _fatalUpgradeStatusCodes = {401, 403, 404};

  Future<void> _reconnect() async {
    if (await _disconnectBeforeConnect()) await connect();
  }

  /// Cleans up the socket before a connect, and returns whether the connect
  /// should go ahead: `false` when another connect opened a socket or a
  /// [disconnect] ran in the meantime.
  Future<bool> _disconnectBeforeConnect() async {
    final disconnecting = _disconnect();
    final disconnectCountBefore = _disconnectCount;
    await disconnecting;
    return _connection == null && disconnectCountBefore == _disconnectCount;
  }

  /// Disconnects the socket with status [code] and [reason] for the
  /// disconnect.
  ///
  /// The channels stay registered and rejoin once the client connects again.
  /// Use [removeAllChannels] to unsubscribe them as well.
  Future<void> disconnect({int? code, String? reason}) async {
    for (final channel in _channels) {
      channel.markForRejoin();
    }
    await _disconnect(code: code, reason: reason);
  }

  /// Closes the socket without touching the channels, for a reconnect that
  /// rejoins them through their own error handling.
  Future<void> _disconnect({int? code, String? reason}) async {
    _cancelPendingDisconnect();
    _accessTokenResolution++;
    _disconnectCount++;
    // An armed backoff timer would otherwise reopen the connection after the
    // user disconnected, also when the socket already dropped or creating the
    // transport threw.
    _reconnectTimer.cancel();
    _stopNetworkWakeSpacing();
    final localConnection = _connection;
    if (localConnection != null) {
      (Object, StackTrace)? closeError;
      final oldState = _connectionState;
      final shouldCloseSink =
          oldState == SocketState.open || oldState == SocketState.connecting;
      if (shouldCloseSink) {
        // Don't set the state to `disconnecting` if the connection is already
        // closed.
        _connectionState = SocketState.disconnecting;
        realtimeLogger.fine('Disconnecting (code: $code, reason: $reason)');
      }

      if (shouldCloseSink) {
        onTimeout() {
          realtimeLogger.fine('Timeout while closing connection');
          // Handle as the connection would have been closed successfully, to
          // avoid hanging the client. This is done by mimicking the onDone
          // callback of the connection stream. By canceling the subscription,
          // we avoid calling the onDone too.
          _connectionState = SocketState.disconnected;
          _onConnectionClose(null);
        }

        // Add a timeout to close the sink to avoid hanging in case something
        // is wrong with the connection. The Dart SDK has a timeout of 5
        // seconds for closing the IO WebSocket connection, so we set a
        // timeout of 6 seconds here to avoid hanging indefinitely.
        final closing = Future<void>.sync(
          () => code != null
              ? localConnection.sink.close(code, reason ?? '')
              : localConnection.sink.close(),
        ).timeout(connectionCloseTimeout, onTimeout: onTimeout);
        _closing = closing;
        try {
          await closing;
          realtimeLogger.fine('Disconnected');
        } catch (error, stackTrace) {
          realtimeLogger.warning('Error while closing connection', error);
          closeError = (error, stackTrace);
        } finally {
          _closing = null;
        }
      }
      _connectionState = SocketState.disconnected;

      _connection = null;
      final subscription = _connectionSubscription;
      _connectionSubscription = null;

      // Drop the chain so a write or dispatch from the closed connection does
      // not hold back the next session's; each is dropped on its own once it
      // resolves, since it no longer matches the current connection.
      _pendingWrite = null;
      _pendingDispatch = null;

      // remove open handles
      _heartbeatTimer?.cancel();
      _cancelLivenessProbe();

      // Awaited last, since a connect() waiting for the close above opens the
      // next socket during this await.
      await subscription?.cancel();
      if (closeError case (final error, final stackTrace)) {
        Error.throwWithStackTrace(error, stackTrace);
      }
    } else if (_connectionState == SocketState.closed) {
      _connectionState = SocketState.disconnected;
    }
  }

  /// Closes every channel, disconnects the socket and releases the resources
  /// of the client.
  ///
  /// The channels are closed without a leave, since closing the socket ends
  /// them on the server, and each reports [RealtimeSubscribeStatus.closed].
  /// Stops listening to the network reachability reports, cancels the timers
  /// of the client, drops the messages waiting for a connection and closes
  /// [onStatusChange], [onMessage] and [onHeartbeat], also when closing the
  /// socket fails. Calling it more than once does nothing.
  ///
  /// The client cannot be used afterwards: [channel] and
  /// `RealtimeChannel.subscribe` throw a [StateError], and messages pushed
  /// on a channel are not sent.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    // Cancelling a broadcast subscription takes effect immediately and returns
    // a future of the root zone, which a fake async zone never completes.
    unawaited(_networkReachabilitySubscription?.cancel());
    _networkReachabilitySubscription = null;
    _stopNetworkWakeSpacing();
    for (final channel in _channels.toList()) {
      channel.closeOnDispose();
    }
    try {
      await disconnect();
    } finally {
      _sendBuffer.clear();
      _pendingDisconnectTimer?.cancel();
      _reconnectTimer.cancel();
      _heartbeatTimer?.cancel();
      _cancelLivenessProbe();
      unawaited(_statusController.close());
      unawaited(_messageController.close());
      unawaited(_heartbeatController.close());
    }
  }

  void _stopNetworkWakeSpacing() {
    _networkWakeSpacingTimer?.cancel();
    _networkWakePending = false;
  }

  void _startNetworkWakeSpacing() {
    if (_networkReachabilitySubscription == null) return;
    _networkWakePending = false;
    _networkWakeSpacingTimer?.cancel();
    _networkWakeSpacingTimer = Timer(_networkWakeSpacing, () {
      if (!_networkWakePending) return;
      _networkWakePending = false;
      _reconnectTimer.fireNow();
    });
  }

  void _onNetworkReachable() {
    if (!_reconnectTimer.isActive) return;
    if (_networkWakeSpacingTimer?.isActive ?? false) {
      _networkWakePending = true;
      return;
    }
    realtimeLogger.fine('Network reachable, reconnecting');
    _reconnectTimer.fireNow();
  }

  /// Unsubscribes [channel] and removes it from [channels].
  Future<ChannelResponse> removeChannel(RealtimeChannel channel) {
    return channel.unsubscribe();
  }

  /// Unsubscribes every channel and disconnects the socket.
  ///
  /// A channel created while the others are leaving keeps the socket open.
  Future<List<ChannelResponse>> removeAllChannels() async {
    final values = await Future.wait(
      _channels.toList().map((channel) => channel.unsubscribe()),
    );
    if (_channels.isEmpty) await disconnect();
    return values;
  }

  /// Emits whenever the WebSocket connection opens or closes.
  ///
  /// Connection errors are emitted as stream errors, so they are observed with
  /// the `onError` handler of [Stream.listen] rather than as status changes.
  /// A failed connection is a [RealtimeTransportException]:
  ///
  /// ```dart
  /// final subscription = client.onStatusChange.listen(
  ///   (change) => print('Socket ${change.status.name}.'),
  ///   onError: (error) => print('Socket error: $error'),
  /// );
  /// ```
  ///
  /// The connection level statuses and errors are informational: a dropped
  /// connection and its cause also reach every channel through
  /// [RealtimeChannel.onStatusChange], which is what a subscription should
  /// react to.
  Stream<RealtimeConnectionStatusChange> get onStatusChange =>
      _statusController.stream;

  /// Emits every decoded message received over the WebSocket.
  Stream<RealtimeMessage> get onMessage => _messageController.stream;

  /// Emits a status whenever a heartbeat is sent, acknowledged, errors, or
  /// times out.
  Stream<RealtimeHeartbeatStatus> get onHeartbeat =>
      _heartbeatController.stream;

  /// Returns `true` is the connection is open.
  bool get isConnected => _connectionState == SocketState.open;

  /// Removes a subscription from the socket.
  ///
  /// Matches on identity rather than on [RealtimeChannel.joinRef], which is
  /// the empty string until a channel is subscribed and is therefore shared
  /// by every channel that has not joined yet.
  @internal
  void remove(RealtimeChannel channel) {
    _channels.removeWhere((c) => identical(c, channel));
    if (_channels.isEmpty && !_isDisposed) {
      realtimeLogger.fine('No channels remaining, scheduling disconnect');
      _schedulePendingDisconnect();
    }
  }

  /// Creates and registers a new channel for [topic].
  ///
  /// If a channel for [topic] is already registered and not leaving, that
  /// channel is returned instead, with the listeners already added to it.
  /// Throws a [StateError] if that channel was created with other options
  /// than [config]; remove it with [removeChannel] before creating the topic
  /// again with new options.
  ///
  /// Call `RealtimeChannel.subscribe` on the result to join it. Throws a
  /// [StateError] once the client is disposed.
  RealtimeChannel channel(
    String topic, [
    RealtimeChannelConfig config = const RealtimeChannelConfig(),
  ]) {
    if (_isDisposed) {
      throw StateError('tried to create a channel on a disposed client');
    }
    _cancelPendingDisconnect();
    final realtimeTopic = 'realtime:$topic';
    final existing = _channels.firstWhereOrNull(
      (channel) => channel.topic == realtimeTopic && !channel.isLeaving,
    );
    if (existing != null) {
      if (existing.config != config) {
        throw StateError(
          "A channel for the topic '$topic' is already registered with other "
          'options. Remove it with removeChannel() before creating it again '
          'with new options.',
        );
      }
      return existing;
    }
    final newChannel = RealtimeChannel(realtimeTopic, this, config: config);
    _channels.add(newChannel);
    return newChannel;
  }

  /// Registers [channel] with the same lifecycle handling as [channel]'s
  /// registration, without constructing one, so tests can inject mock
  /// channels.
  @internal
  @visibleForTesting
  void addChannelForTesting(RealtimeChannel channel) {
    _cancelPendingDisconnect();
    _channels.add(channel);
  }

  /// Schedules a disconnect once the last channel is removed.
  ///
  /// When [disconnectOnEmptyChannelsAfter] is [Duration.zero] the socket
  /// disconnects immediately, otherwise the disconnect is deferred so that a
  /// channel created within the delay can reuse the open socket.
  void _schedulePendingDisconnect() {
    _cancelPendingDisconnect();
    if (disconnectOnEmptyChannelsAfter == Duration.zero) {
      realtimeLogger.fine('Disconnecting immediately, no channels remaining');
      disconnect().ignore();
      return;
    }
    _pendingDisconnectTimer = Timer(
      disconnectOnEmptyChannelsAfter,
      () {
        _pendingDisconnectTimer = null;
        if (_channels.isEmpty) {
          realtimeLogger.fine(
            'Deferred disconnect fired with no channels remaining, '
            'disconnecting',
          );
          disconnect().ignore();
        }
      },
    );
    realtimeLogger.fine(
      'Deferred disconnect scheduled in '
      '${disconnectOnEmptyChannelsAfter.inMilliseconds}ms',
    );
  }

  /// Cancels a scheduled disconnect when channel activity is detected.
  void _cancelPendingDisconnect() {
    if (_pendingDisconnectTimer != null) {
      realtimeLogger.fine(
        'Pending disconnect cancelled due to channel activity',
      );
      _pendingDisconnectTimer!.cancel();
      _pendingDisconnectTimer = null;
    }
  }

  /// Push out a message if the socket is connected.
  ///
  /// If the socket is not connected, the message gets enqueued within a local
  /// buffer, and sent out when a connection is next established. Once the
  /// client is disposed, the message is dropped.
  @internal
  void push(RealtimeMessage message) {
    realtimeLogger.finest(
      () => 'Push ${message.topic} ${message.event} (${message.ref})',
    );

    if (_isDisposed) {
      realtimeLogger.fine('Drop push on a disposed client');
    } else if (isConnected) {
      _write(message);
    } else {
      _sendBuffer.add(message);
    }
  }

  /// Encodes [message] and writes it to the socket.
  ///
  /// The built-in codec writes straight to the sink. A custom [encode] is
  /// awaited first, bounded by [timeout] so it cannot stall the chain
  /// forever, and its write is chained onto [_pendingWrite] so that a fast
  /// encode never overtakes a slow one that was pushed before it.
  void _write(RealtimeMessage message) {
    final originConnection = _connection;
    final encode = this.encode;
    if (encode == null) {
      Object frame;
      try {
        frame = _serializer.encode(message);
      } catch (error) {
        realtimeLogger.warning('Failed to encode message', error);
        return;
      }
      try {
        originConnection?.sink.add(frame);
      } catch (error) {
        realtimeLogger.warning('Failed to write message', error);
      }
      return;
    }

    final Future<Object> encoded;
    try {
      encoded = encode(message).timeout(timeout);
    } catch (error) {
      realtimeLogger.warning('Failed to encode message', error);
      return;
    }

    final write = _writeWhenReady(originConnection, _pendingWrite, encoded);
    _pendingWrite = write;
    unawaited(
      write.whenComplete(() {
        if (identical(_pendingWrite, write)) {
          _pendingWrite = null;
        }
      }),
    );
  }

  /// Awaits [encoded] and every write pushed before it, then writes the frame
  /// to [originConnection] if it is still the current one.
  ///
  /// Never completes with an error, so that a failed encode does not stall the
  /// writes chained after it. A frame whose connection was replaced by a
  /// reconnect in the meantime is dropped rather than written to the new
  /// connection.
  Future<void> _writeWhenReady(
    WebSocketChannel? originConnection,
    Future<void>? previousWrite,
    Future<Object> encoded,
  ) async {
    Object? frame;
    try {
      frame = await encoded;
    } catch (error) {
      realtimeLogger.warning('Failed to encode message', error);
    }

    // Awaited even when the encode failed, otherwise the next write would
    // chain onto this one alone and could overtake `previousWrite`.
    await previousWrite;
    if (frame == null) {
      return;
    }

    if (!identical(originConnection, _connection)) {
      realtimeLogger.finest(
        'Dropping an encoded frame from a superseded connection',
      );
      return;
    }

    try {
      originConnection?.sink.add(frame);
    } catch (error) {
      realtimeLogger.warning('Failed to write message', error);
    }
  }

  /// Decodes [rawMessage] and dispatches it to the channels it belongs to.
  ///
  /// The built-in codec dispatches straight away. A custom [decode] is
  /// awaited first, bounded by [timeout] so it cannot stall the chain
  /// forever, and its dispatch is chained onto [_pendingDispatch] so that a
  /// fast decode never overtakes a slow one that was received before it.
  @internal
  void onConnectionMessage(Object rawMessage) {
    final originConnection = _connection;
    final decode = this.decode;
    if (decode == null) {
      final RealtimeMessage message;
      try {
        message = _serializer.decode(rawMessage);
      } catch (error) {
        realtimeLogger.warning('Failed to decode message', error);
        return;
      }
      try {
        _dispatch(message);
      } catch (error) {
        realtimeLogger.warning('Failed to dispatch message', error);
      }
      return;
    }

    final Future<RealtimeMessage> decoded;
    try {
      decoded = decode(rawMessage).timeout(timeout);
    } catch (error) {
      realtimeLogger.warning('Failed to decode message', error);
      return;
    }

    final dispatch = _dispatchWhenReady(
      originConnection,
      _pendingDispatch,
      decoded,
    );
    _pendingDispatch = dispatch;
    unawaited(
      dispatch.whenComplete(() {
        if (identical(_pendingDispatch, dispatch)) {
          _pendingDispatch = null;
        }
      }),
    );
  }

  /// Awaits [decoded] and every message received before it, then dispatches it
  /// if [originConnection] is still the current one.
  ///
  /// Never completes with an error, so that a failed decode does not stall the
  /// messages chained after it. A message received on a connection that a
  /// reconnect has since replaced is dropped rather than dispatched into the
  /// new session.
  Future<void> _dispatchWhenReady(
    WebSocketChannel? originConnection,
    Future<void>? previousDispatch,
    Future<RealtimeMessage> decoded,
  ) async {
    RealtimeMessage? message;
    try {
      message = await decoded;
    } catch (error) {
      realtimeLogger.warning('Failed to decode message', error);
    }

    // Awaited even when the decode failed, otherwise the next message would
    // chain onto this one alone and could overtake `previousDispatch`.
    await previousDispatch;
    if (message == null) {
      return;
    }

    if (!identical(originConnection, _connection)) {
      realtimeLogger.finest(
        'Dropping a decoded message from a superseded connection',
      );
      return;
    }

    try {
      _dispatch(message);
    } catch (error) {
      realtimeLogger.warning('Failed to dispatch message', error);
    }
  }

  void _dispatch(RealtimeMessage message) {
    final topic = message.topic;
    final event = message.event;
    final payload = message.payload;
    final messageRef = message.ref;
    if (messageRef != null && messageRef == _pendingHeartbeatRef) {
      _pendingHeartbeatRef = null;
      if (_livenessProbeDeadline != null) {
        _cancelLivenessProbe();
        if (_heartbeatTimer?.isActive != true) {
          _startHeartbeatTimer();
        }
      }
      final heartbeatStatus = payload is Map ? payload['status'] : null;
      _heartbeatController.addUnlessClosed(
        heartbeatStatus == 'ok'
            ? RealtimeHeartbeatStatus.ok
            : RealtimeHeartbeatStatus.error,
      );
    }

    final status = payload is Map ? (payload['status'] ?? '') : '';
    realtimeLogger.finest(
      () =>
          "Receive $status $topic $event "
          "${messageRef != null ? '($messageRef)' : ''}",
    );

    // Snapshot the members before triggering: a close event removes the
    // channel from [_channels] synchronously, which must not invalidate this
    // iteration.
    final members = _channels
        .where((channel) => channel.isMember(topic))
        .toList();
    for (final channel in members) {
      channel.trigger(
        event,
        payload,
        messageRef,
        message.joinRef,
      );
    }
    _messageController.addUnlessClosed(message);
  }

  static String _socketEndpoint(String endpoint, RealtimeLogLevel? logLevel) {
    final uri = Uri.parse(endpoint);
    return uri
        .replace(
          path: '${uri.path}/websocket',
          queryParameters: logLevel == null
              ? null
              : {...uri.queryParametersAll, 'log_level': logLevel.name},
        )
        .toString();
  }

  /// Returns the URL of the websocket.
  String get endpointUrl {
    return _appendParameters(endpoint, {
      ...parameters,
      'vsn': _protocolVersion,
    });
  }

  /// [endpointUrl] without its query, safe to include in log records.
  String get _loggableEndpointUrl => Uri.parse(endpointUrl).loggable;

  /// Return the next message ref, accounting for overflows
  @internal
  String makeRef() {
    final int newRef = _ref + 1;
    if (newRef < 0) {
      _ref = 0;
    } else {
      _ref = newRef;
    }
    return _ref.toString();
  }

  /// Sets the JWT access token used for channel subscription authorization and
  /// Realtime RLS.
  ///
  /// A null [token] asks [customAccessToken] for a fresh one, and keeps the
  /// current token when there is no provider. A provider that returns null
  /// reports no session, which falls back to the API key. A provider that
  /// does not complete within [timeout] fails with a [TimeoutException].
  Future<void> setAccessToken(String? token) async {
    final resolution = ++_accessTokenResolution;
    final tokenToSend = token ?? await _provideAccessToken();
    if (resolution != _accessTokenResolution) {
      return;
    }
    for (final channel in _applyAccessToken(tokenToSend)) {
      if (isConnected) {
        channel.rejoin();
      }
    }
  }

  Future<void>? _accessTokenRefresh;

  /// Asks [customAccessToken] for a fresh token, for a channel whose join was
  /// rejected for an expired one, sharing one request between the channels
  /// that ask at the same time.
  @internal
  Future<void> refreshAccessToken() {
    return _accessTokenRefresh ??= _refreshAccessToken().whenComplete(
      () => _accessTokenRefresh = null,
    );
  }

  Future<void> _refreshAccessToken() async {
    try {
      await setAccessToken(null).timeout(timeout);
    } catch (error) {
      realtimeLogger.warning('Error refreshing the access token', error);
    }
  }

  /// The token for a request that bypasses the socket, such as
  /// `RealtimeChannel.httpSend`: a fresh one from [customAccessToken] when set,
  /// otherwise the current [accessToken]. Null when the only token is the API
  /// key, which such a request already sends in its `apikey` header.
  @internal
  Future<String?> resolveAccessToken() async {
    final token = await _provideAccessToken();
    return token == parameters['apikey'] ? null : token;
  }

  /// Asks [customAccessToken] for a token, falling back to the API key when it
  /// has none, or returns the current token when there is no provider.
  Future<String?> _provideAccessToken() async {
    final customAccessToken = this.customAccessToken;
    if (customAccessToken == null) {
      return _accessToken;
    }
    final providedToken = await _callAccessTokenProvider(customAccessToken);
    return providedToken ?? parameters['apikey'];
  }

  /// Calls [provider], failing with a [TimeoutException] when it does not
  /// complete within [timeout], so a hung provider cannot block a rejoin, the
  /// send buffer or the heartbeat refresh.
  Future<String?> _callAccessTokenProvider(
    Future<String?> Function() provider,
  ) {
    return provider().timeout(
      timeout,
      onTimeout: () => throw TimeoutException(
        'The access token callback did not complete within $timeout',
        timeout,
      ),
    );
  }

  /// Applies an already resolved access token to the socket and its channels,
  /// and returns the channels whose rejected join it cleared, which rejoin
  /// with the new token.
  List<RealtimeChannel> _applyAccessToken(String? tokenToSend) {
    if (_accessToken == tokenToSend) {
      return const [];
    }

    _accessToken = tokenToSend;

    final rejoining = <RealtimeChannel>[];
    // Snapshot before pushing, in case a push synchronously removes a channel
    // from [_channels].
    for (final channel in _channels.toList()) {
      if (tokenToSend != null) {
        channel.updateJoinAccessToken(
          tokenToSend,
          version: RealtimeConstants.joinVersion,
        );
      }
      if (channel.joinedOnce && channel.isJoined) {
        channel.push(ChannelEvent.accessToken, {'access_token': tokenToSend});
      }
      if (channel.clearJoinRejection()) {
        rejoining.add(channel);
      }
    }
    return rejoining;
  }

  /// Replaces the connection headers with [newHeaders].
  ///
  /// Only affects connections opened afterwards; an open socket keeps the
  /// headers it connected with until it reconnects.
  @internal
  void replaceHeaders(Map<String, String> newHeaders) {
    _headers
      ..clear()
      ..addAll(newHeaders);
  }

  void _onConnectionOpen() {
    realtimeLogger.fine('Connected');
    realtimeLogger.finest('Connected to $_loggableEndpointUrl');
    _reconnectTimer.reset();
    for (final channel in _channels) {
      channel.resetRejoinAttempts();
    }
    unawaited(_resolveAccessTokenAndFlush());
    _pendingHeartbeatRef = null;
    _startHeartbeatTimer();

    _statusController.addUnlessClosed(
      const RealtimeConnectionStatusChange(RealtimeConnectionStatus.open),
    );
  }

  /// communication has been closed
  void _onConnectionClose(
    RealtimeCloseEvent? closeEvent, {
    Duration? reconnectDelay,
  }) {
    final statusCode = _connection?.closeCode;
    RealtimeCloseEvent? event = closeEvent;
    if (event == null && statusCode != null) {
      event = RealtimeCloseEvent(
        code: statusCode,
        reason: _connection?.closeReason,
      );
    }
    realtimeLogger.fine('Connection closed: $event');

    /// SocketState.disconnected: by user with socket.disconnect()
    /// SocketState.closed: NOT by user, should try to reconnect
    if (_connectionState == SocketState.closed) {
      _triggerChanError(event);
      _reconnectTimer.scheduleTimeout(delay: reconnectDelay);
    }
    _heartbeatTimer?.cancel();
    _cancelLivenessProbe();
    _statusController.addUnlessClosed(
      RealtimeConnectionStatusChange(RealtimeConnectionStatus.closed, event),
    );
  }

  void _onConnectionError(Object error) {
    final exception = error is SupabaseException
        ? error
        : RealtimeTransportException(
            'Connection failed: ${loggableErrorText(error)}',
            cause: error,
          );
    realtimeLogger.warning('Connection error', exception);
    _triggerChanError(exception);
    _statusController.addErrorUnlessClosed(exception);
  }

  void _triggerChanError([dynamic error]) {
    // Snapshot before triggering, in case a trigger removes its channel from
    // [_channels] synchronously.
    for (final channel in _channels.toList()) {
      channel.trigger(ChannelEvent.error.eventName(), error);
    }
  }

  String _appendParameters(String url, Map<String, String> queryParameters) {
    if (queryParameters.keys.isEmpty) {
      return url;
    }

    var uri = Uri.parse(url);
    uri = uri.replace(
      queryParameters: {
        ...uri.queryParametersAll,
        ...queryParameters,
      },
    );

    return uri.toString();
  }

  void _flushSendBuffer() {
    if (isConnected && _sendBuffer.isNotEmpty) {
      final messages = _sendBuffer.toList();
      _sendBuffer.clear();
      for (final message in messages) {
        if (!_isSupersededJoin(message)) {
          _write(message);
        }
      }
    }
  }

  /// Whether [message] is a join that no channel on its topic is waiting for
  /// any more, because the channel was removed or has resent its join.
  ///
  /// Sending it after the current join would make the server replace the
  /// current join with the stale one.
  bool _isSupersededJoin(RealtimeMessage message) {
    return message.event == ChannelEvent.join.eventName() &&
        !_channels.any(
          (channel) =>
              channel.topic == message.topic && channel.joinRef == message.ref,
        );
  }

  /// Resolves the access token before rejoining errored channels and flushing
  /// the send buffer, so that every join carries the resolved identity rather
  /// than the stale payload captured while the socket was disconnected.
  ///
  /// On success the join payloads are patched with the token, the stale
  /// buffered joins are dropped, and the join is re-sent for any channel still
  /// joining. A [customAccessToken] that throws, or does not complete within
  /// [timeout], instead fails the connect: the error surfaces as a
  /// `channelError` status and on [onStatusChange], the buffer stays unsent,
  /// and the connection is closed so the reconnect backoff retries the
  /// provider. A resolution that outlives its connection is dropped entirely,
  /// success and error alike, and one superseded by a later [setAccessToken]
  /// flushes with the current token instead, success and error alike.
  Future<void> _resolveAccessTokenAndFlush() async {
    final customAccessToken = this.customAccessToken;
    if (customAccessToken != null) {
      final resolution = ++_accessTokenResolution;
      final originConnection = _connection;
      String? providedToken;
      try {
        providedToken = await _callAccessTokenProvider(customAccessToken);
      } catch (error) {
        if (!_isCurrentOpenConnection(originConnection)) {
          return;
        }
        if (resolution == _accessTokenResolution) {
          realtimeLogger.warning(
            'Error resolving access token on connect, closing connection',
            error,
          );
          _triggerChanError(error);
          _statusController.addErrorUnlessClosed(error);
          unawaited(
            _connection?.sink.close(
              RealtimeConstants.webSocketCloseNormal,
              'access token resolution failed',
            ),
          );
          return;
        }
        realtimeLogger.fine(
          'Error resolving access token on connect after a newer token was '
          'set, continuing with the newer token',
          error,
        );
      }
      if (!_isCurrentOpenConnection(originConnection)) {
        return;
      }
      if (resolution == _accessTokenResolution) {
        _applyAccessToken(providedToken ?? parameters['apikey']);
      }
      final resolvedToken = _accessToken;
      if (resolvedToken != null) {
        // Snapshot before patching and rejoining, in case either removes a
        // channel from [_channels] synchronously.
        final channelsSnapshot = _channels.toList();
        for (final channel in channelsSnapshot) {
          channel.updateJoinAccessToken(resolvedToken);
        }
        _sendBuffer.clear();
        for (final channel in channelsSnapshot) {
          if (channel.isJoining) {
            channel.rejoin();
          }
        }
      }
    }
    _rejoinErroredChannels();
    _flushSendBuffer();
  }

  /// Whether [originConnection] is still the connection in use and open, so
  /// that work started on it (such as an access token resolution) may still
  /// apply its result.
  ///
  /// The state check matters on its own: while [disconnect] awaits the sink
  /// close, [connection] still points at the old connection even though the
  /// state has already left [SocketState.open].
  bool _isCurrentOpenConnection(WebSocketChannel? originConnection) =>
      identical(_connection, originConnection) &&
      _connectionState == SocketState.open;

  /// Rejoins the channels that errored on a previous connection or were
  /// joined when [disconnect] closed it, once the access token has resolved
  /// so the joins carry the correct identity.
  void _rejoinErroredChannels() {
    try {
      for (final channel in _channels) {
        if (channel.isErrored && !channel.isJoinRejected) {
          channel.rejoin();
        }
      }
    } catch (error) {
      realtimeLogger.warning('Error while rejoining channels', error);
    }
  }

  /// Checks that the open connection still reaches the server, for when the
  /// app returns to the foreground and the socket may have died while the
  /// app was suspended.
  ///
  /// Sends a heartbeat at once, unless one is already waiting for its reply,
  /// and waits [livenessProbeTimeout] for the reply. Without a reply the
  /// connection is handled as a heartbeat timeout and a reconnect starts
  /// right away, without the [reconnectAfter] delay. Does nothing while the
  /// client is not connected or a probe is already running.
  void probeConnection() {
    if (!isConnected || _livenessProbeDeadline != null) {
      return;
    }
    if (_pendingHeartbeatRef == null) {
      _startHeartbeatTimer();
      unawaited(sendHeartbeat());
    } else {
      _heartbeatTimer?.cancel();
    }
    _livenessProbeDeadline = Timer(livenessProbeTimeout, () {
      _livenessProbeDeadline = null;
      if (!isConnected) {
        return;
      }
      realtimeLogger.warning('No reply to the liveness probe');
      _closeOnHeartbeatTimeout(reconnectDelay: Duration.zero);
    });
  }

  void _cancelLivenessProbe() {
    _livenessProbeDeadline?.cancel();
    _livenessProbeDeadline = null;
  }

  void _startHeartbeatTimer() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      heartbeatInterval,
      (Timer t) {
        if (_livenessProbeDeadline == null) {
          unawaited(sendHeartbeat());
        }
      },
    );
  }

  void _closeOnHeartbeatTimeout({Duration? reconnectDelay}) {
    _pendingHeartbeatRef = null;
    realtimeLogger.warning(
      'Heartbeat timeout, attempting to re-establish connection',
    );
    _heartbeatController.addUnlessClosed(RealtimeHeartbeatStatus.timeout);
    final timedOutConnection = _connection;
    _connectionState = SocketState.closed;
    unawaited(_connectionSubscription?.cancel());
    _connectionSubscription = null;
    _onConnectionClose(
      const RealtimeCloseEvent(
        code: RealtimeConstants.webSocketCloseNormal,
        reason: 'heartbeat timeout',
      ),
      reconnectDelay: reconnectDelay,
    );
    unawaited(
      timedOutConnection?.sink.close(
        RealtimeConstants.webSocketCloseNormal,
        'heartbeat timeout',
      ),
    );
  }

  /// Sends a heartbeat, or treats the connection as dead if the previous one
  /// never received a reply: every joined channel is marked as errored, the
  /// socket is closed without waiting for more messages, and a reconnect is
  /// scheduled.
  @internal
  Future<void> sendHeartbeat() async {
    if (!isConnected) {
      return;
    }

    // If the previous heartbeat hasn't received a reply, close the connection.
    if (_pendingHeartbeatRef != null) {
      _closeOnHeartbeatTimeout();
      return;
    }
    final heartbeatRef = makeRef();
    _pendingHeartbeatRef = heartbeatRef;
    push(
      RealtimeMessage.outgoing(
        topic: 'phoenix',
        event: ChannelEvent.heartbeat,
        payload: {},
        ref: heartbeatRef,
      ),
    );
    _heartbeatController.addUnlessClosed(RealtimeHeartbeatStatus.sent);
    if (customAccessToken == null || _refreshingAccessTokenOnHeartbeat) {
      return;
    }
    _refreshingAccessTokenOnHeartbeat = true;
    try {
      await setAccessToken(null);
    } catch (error) {
      realtimeLogger.warning(
        'Error resolving access token on heartbeat',
        error,
      );
    } finally {
      _refreshingAccessTokenOnHeartbeat = false;
    }
  }
}

extension<T> on StreamController<T> {
  void addUnlessClosed(T event) {
    if (!isClosed) add(event);
  }

  void addErrorUnlessClosed(Object error) {
    if (!isClosed) addError(error);
  }
}
