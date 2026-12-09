import 'dart:async';
import 'dart:io';

import 'package:supabase_common/testing.dart';

/// A TCP proxy between a client and the gateway of the local stack, so a test
/// can break the connections the client opened.
class RealtimeProxy {
  RealtimeProxy._(this._server) {
    _server.listen((client) => unawaited(_forward(client)));
  }

  /// Starts a proxy on a free local port.
  static Future<RealtimeProxy> start() async {
    return RealtimeProxy._(
      await ServerSocket.bind(InternetAddress.loopbackIPv4, 0),
    );
  }

  final ServerSocket _server;
  final _connections = <_ProxiedConnection>{};

  /// The Realtime WebSocket endpoint that goes through the proxy.
  String get realtimeUrl =>
      'ws://${InternetAddress.loopbackIPv4.address}:${_server.port}'
      '/realtime/v1';

  /// The number of connections the proxy accepted so far.
  int get connectionCount => _connectionCount;
  var _connectionCount = 0;

  Future<void> _forward(Socket client) async {
    _connectionCount++;
    final connection = _ProxiedConnection(client);
    _connections.add(connection);
    unawaited(
      connection.done.whenComplete(() => _connections.remove(connection)),
    );
    await connection.connectUpstream();
  }

  /// Closes every open connection without a WebSocket close frame, as when the
  /// network drops.
  void dropConnections() {
    for (final connection in _connections.toList()) {
      connection.destroy();
    }
  }

  /// Keeps every open connection open but stops forwarding its data, as when
  /// the network stalls. Connections opened afterwards are forwarded.
  void stallConnections() {
    for (final connection in _connections) {
      connection.stalled = true;
    }
  }

  /// Stops the proxy and closes its connections.
  Future<void> close() async {
    await _server.close();
    dropConnections();
  }
}

class _ProxiedConnection {
  _ProxiedConnection(this._client) {
    _client.done.ignore();
  }

  final Socket _client;
  Socket? _upstream;
  final _done = Completer<void>();
  var stalled = false;

  Future<void> get done => _done.future;

  bool get _isDestroyed => _done.isCompleted;

  Future<void> connectUpstream() async {
    final Socket upstream;
    try {
      upstream = await Socket.connect(localStackHost, localStackPort);
    } catch (_) {
      destroy();
      return;
    }
    upstream.done.ignore();
    if (_isDestroyed) {
      upstream.destroy();
      return;
    }
    _upstream = upstream;
    _pipe(_client, upstream);
    _pipe(upstream, _client);
  }

  void _pipe(Socket from, Socket to) {
    from.listen(
      (data) {
        if (!stalled && !_isDestroyed) to.add(data);
      },
      onError: (Object _) => destroy(),
      onDone: destroy,
      cancelOnError: true,
    );
  }

  void destroy() {
    if (_isDestroyed) return;
    _done.complete();
    _client.destroy();
    _upstream?.destroy();
  }
}
