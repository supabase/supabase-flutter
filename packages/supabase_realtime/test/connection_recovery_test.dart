import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'socket_test_stubs.dart';

/// A server that answers nothing on its own, so a test decides every reply.
class _Server {
  final connections = <StreamController<dynamic>>[];
  final sent = <List<dynamic>>[];
  var refuseConnections = false;
  var throwOnConnect = false;
  var readyDelay = Duration.zero;
  var connectCalls = 0;

  WebSocketChannel connect(String url, Map<String, String> headers) {
    connectCalls++;
    if (throwOnConnect) {
      throw const SocketException('no network');
    }
    final incoming = StreamController<dynamic>();
    connections.add(incoming);
    final channel = MockIOWebSocketChannel();
    final sink = MockWebSocketSink();
    final refused = refuseConnections;
    final delay = readyDelay;
    when(() => channel.ready).thenAnswer(
      (_) => refused
          ? Future.error(const SocketException('refused'))
          : delay == Duration.zero
          ? Future.value()
          : Future.delayed(delay),
    );
    when(() => channel.stream).thenAnswer((_) => incoming.stream);
    when(() => channel.sink).thenReturn(sink);
    when(() => channel.closeCode).thenReturn(null);
    when(() => channel.closeReason).thenReturn(null);
    when(() => sink.add(any())).thenAnswer((invocation) {
      sent.add(jsonDecode(invocation.positionalArguments.first as String));
    });
    when(() => sink.close()).thenAnswer((_) => Future.value());
    when(() => sink.close(any(), any())).thenAnswer((_) => Future.value());
    return channel;
  }

  Iterable<List<dynamic>> sentEvents(String event) =>
      sent.where((frame) => frame[3] == event);

  void reply(List<dynamic> request, String status, [Object? response]) {
    connections.last.add(
      jsonEncode([
        request[0],
        request[1],
        request[2],
        'phx_reply',
        {'status': status, 'response': response ?? <String, dynamic>{}},
      ]),
    );
  }
}

void main() {
  late _Server server;

  setUp(() => server = _Server());

  RealtimeClient createClient({
    TimerCalculation? reconnectAfter,
    Duration heartbeatInterval = RealtimeConstants.defaultHeartbeatInterval,
  }) {
    return RealtimeClient(
      'ws://localhost:0',
      transport: server.connect,
      reconnectAfter: reconnectAfter,
      heartbeatInterval: heartbeatInterval,
    );
  }

  group('rejoin', () {
    test('waits 1, 2, 5 and 10 seconds after failed joins', () {
      fakeAsync((async) {
        final client = createClient();
        client.channel('room').subscribe();
        async.flushMicrotasks();

        final delays = <int>[];
        for (var join = 1; join <= 5; join++) {
          final joins = server.sentEvents('phx_join').toList();
          expect(joins, hasLength(join));
          server.reply(joins.last, 'error', {
            'reason':
                'UnableToConnectToProject: Realtime was unable to connect',
          });
          async.flushMicrotasks();
          final start = async.elapsed.inSeconds;
          while (server.sentEvents('phx_join').length == join) {
            async.elapse(const Duration(seconds: 1));
          }
          delays.add(async.elapsed.inSeconds - start);
        }

        expect(delays, [1, 2, 5, 10, 10]);
        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('waits 1, 2, 5 and 10 seconds after joins that time out', () {
      fakeAsync((async) {
        final client = createClient(
          heartbeatInterval: const Duration(minutes: 5),
        );
        client.channel('room').subscribe();
        async.flushMicrotasks();

        final delays = <int>[];
        for (var join = 1; join <= 5; join++) {
          expect(server.sentEvents('phx_join'), hasLength(join));
          async.elapse(RealtimeConstants.defaultTimeout);
          final start = async.elapsed.inSeconds;
          while (server.sentEvents('phx_join').length == join) {
            async.elapse(const Duration(seconds: 1));
          }
          delays.add(async.elapsed.inSeconds - start);
        }

        expect(delays, [1, 2, 5, 10, 10]);
        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('waits 30 seconds after a rate limit join error', () {
      fakeAsync((async) {
        final client = createClient();
        client.channel('room').subscribe();
        async.flushMicrotasks();

        server.reply(server.sentEvents('phx_join').single, 'error', {
          'reason': 'ClientJoinRateLimitReached: Too many joins per second',
        });
        async.flushMicrotasks();

        async.elapse(const Duration(seconds: 29));
        expect(server.sentEvents('phx_join'), hasLength(1));
        async.elapse(const Duration(seconds: 1));
        expect(server.sentEvents('phx_join'), hasLength(2));

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test(
      'restarts at attempt 1 and rejoins at once after a reconnect',
      () async {
        final client = createClient(reconnectAfter: (_) => Duration.zero);
        addTearDown(client.disconnect);
        final channel = client.channel('room').subscribe();
        await pumpEventQueue();

        server.reply(server.sentEvents('phx_join').last, 'error');
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        server.reply(server.sentEvents('phx_join').last, 'error');
        await pumpEventQueue();
        expect(server.sentEvents('phx_join'), hasLength(2));

        await server.connections.last.close();
        await pumpEventQueue();
        expect(server.connections, hasLength(2));
        expect(channel.isJoining, isTrue);
        expect(server.sentEvents('phx_join'), hasLength(3));

        server.reply(server.sentEvents('phx_join').last, 'error');
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        expect(server.sentEvents('phx_join'), hasLength(4));
      },
    );
  });

  group('a transport that throws', () {
    test('reports the error, closes the socket and reconnects', () {
      fakeAsync((async) {
        final attempts = <int>[];
        final client = createClient(
          reconnectAfter: (attempt) {
            attempts.add(attempt);
            return const Duration(seconds: 1);
          },
        );
        final errors = <Object>[];
        client.onStatusChange.listen((_) {}, onError: errors.add);
        server.throwOnConnect = true;
        unawaited(client.connect());
        async.flushMicrotasks();

        expect(errors.single, isA<RealtimeTransportException>());
        expect(client.connectionState, SocketState.closed);
        expect(attempts, [1]);

        async.elapse(const Duration(seconds: 1));
        expect(server.connectCalls, 2);
        expect(attempts, [1, 2]);

        server.throwOnConnect = false;
        async.elapse(const Duration(seconds: 1));
        expect(server.connectCalls, 3);
        expect(client.isConnected, isTrue);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('does not reconnect after a refused upgrade', () {
      fakeAsync((async) {
        var connects = 0;
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: (url, headers) {
            connects++;
            throw const WebSocketException('upgrade refused', 403);
          },
          reconnectAfter: (_) => const Duration(seconds: 1),
        );
        client.onStatusChange.listen((_) {}, onError: (_) {});
        unawaited(client.connect());
        async.elapse(const Duration(seconds: 5));

        expect(connects, 1);
        expect(client.connectionState, SocketState.closed);
      });
    });

    test('does not reconnect after a disconnect', () {
      fakeAsync((async) {
        final client = createClient(
          reconnectAfter: (_) => const Duration(seconds: 1),
        );
        client.onStatusChange.listen((_) {}, onError: (_) {});
        server.throwOnConnect = true;
        unawaited(client.connect());
        async.flushMicrotasks();

        unawaited(client.disconnect());
        async.elapse(const Duration(seconds: 5));
        expect(server.connectCalls, 1);
        expect(client.connectionState, SocketState.disconnected);
      });
    });

    test('a connect cancels the waiting reconnect', () {
      fakeAsync((async) {
        final client = createClient(
          reconnectAfter: (_) => const Duration(seconds: 1),
        );
        client.onStatusChange.listen((_) {}, onError: (_) {});
        server.throwOnConnect = true;
        unawaited(client.connect());
        async.flushMicrotasks();

        server.throwOnConnect = false;
        server.readyDelay = const Duration(seconds: 2);
        unawaited(client.connect());
        async.elapse(const Duration(seconds: 5));
        expect(server.connectCalls, 2);
        expect(client.isConnected, isTrue);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });
  });

  group('a missing heartbeat reply', () {
    test('errors the channels, closes the socket and reconnects as attempt '
        '1', () {
      fakeAsync((async) {
        final attempts = <int>[];
        final client = createClient(
          reconnectAfter: (attempt) {
            attempts.add(attempt);
            return const Duration(seconds: 1);
          },
        );
        final channel = client.channel('room').subscribe();
        async.flushMicrotasks();
        server.reply(server.sentEvents('phx_join').single, 'ok');
        async.flushMicrotasks();
        expect(channel.isJoined, isTrue);

        final heartbeats = <RealtimeHeartbeatStatus>[];
        client.onHeartbeat.listen(heartbeats.add);
        final messages = <RealtimeMessage>[];
        client.onMessage.listen(messages.add);

        async.elapse(client.heartbeatInterval);
        final heartbeat = server.sentEvents('heartbeat').single;
        async.elapse(client.heartbeatInterval);

        expect(heartbeats, [
          RealtimeHeartbeatStatus.sent,
          RealtimeHeartbeatStatus.timeout,
        ]);
        expect(channel.isErrored, isTrue);
        expect(client.connectionState, SocketState.closed);
        expect(attempts, [1]);

        messages.clear();
        server.reply(heartbeat, 'ok');
        async.flushMicrotasks();
        expect(messages, isEmpty);
        expect(heartbeats.last, RealtimeHeartbeatStatus.timeout);

        async.elapse(const Duration(seconds: 1));
        expect(server.connections, hasLength(2));
        expect(client.isConnected, isTrue);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('is detected one interval after an unanswered heartbeat, which is '
        'sent at a fixed beat', () {
      fakeAsync((async) {
        final client = createClient();
        unawaited(client.connect());
        async.flushMicrotasks();

        async.elapse(client.heartbeatInterval);
        server.reply(server.sentEvents('heartbeat').single, 'ok');
        async.elapse(const Duration(seconds: 3));
        expect(server.sentEvents('heartbeat'), hasLength(1));
        async.elapse(client.heartbeatInterval - const Duration(seconds: 3));
        expect(server.sentEvents('heartbeat'), hasLength(2));

        async.elapse(client.heartbeatInterval);
        expect(client.connectionState, SocketState.closed);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });
  });

  group('probeConnection', () {
    late List<int> attempts;
    late List<RealtimeHeartbeatStatus> heartbeats;

    RealtimeClient connectedClient(
      FakeAsync async, {
      Duration heartbeatInterval = RealtimeConstants.defaultHeartbeatInterval,
    }) {
      attempts = [];
      heartbeats = [];
      final client = createClient(
        reconnectAfter: (attempt) {
          attempts.add(attempt);
          return const Duration(seconds: 10);
        },
        heartbeatInterval: heartbeatInterval,
      );
      client.onHeartbeat.listen(heartbeats.add);
      unawaited(client.connect());
      async.flushMicrotasks();
      return client;
    }

    void disconnect(RealtimeClient client, FakeAsync async) {
      unawaited(client.disconnect());
      async.flushMicrotasks();
    }

    test('sends a heartbeat at once and keeps the socket when the reply '
        'arrives before the deadline', () {
      fakeAsync((async) {
        final client = connectedClient(async);

        client.probeConnection();
        async.flushMicrotasks();
        final heartbeat = server.sentEvents('heartbeat').single;
        async.elapse(const Duration(seconds: 4));
        server.reply(heartbeat, 'ok');
        async.elapse(RealtimeClient.livenessProbeTimeout);

        expect(heartbeats, [
          RealtimeHeartbeatStatus.sent,
          RealtimeHeartbeatStatus.ok,
        ]);
        expect(client.isConnected, isTrue);
        expect(server.connections, hasLength(1));

        disconnect(client, async);
      });
    });

    test('restarts the heartbeat interval from the probe', () {
      fakeAsync((async) {
        final client = connectedClient(async);
        async.elapse(client.heartbeatInterval - const Duration(seconds: 1));

        client.probeConnection();
        async.flushMicrotasks();
        server.reply(server.sentEvents('heartbeat').single, 'ok');
        async.elapse(const Duration(seconds: 1));
        expect(server.sentEvents('heartbeat'), hasLength(1));
        async.elapse(client.heartbeatInterval - const Duration(seconds: 1));
        expect(server.sentEvents('heartbeat'), hasLength(2));

        disconnect(client, async);
      });
    });

    test('closes the socket and reconnects without backoff when no reply '
        'arrives', () {
      fakeAsync((async) {
        final client = connectedClient(async);
        final channel = client.channel('room').subscribe();
        async.flushMicrotasks();
        server.reply(server.sentEvents('phx_join').single, 'ok');
        async.flushMicrotasks();

        client.probeConnection();
        async.elapse(
          RealtimeClient.livenessProbeTimeout - const Duration(milliseconds: 1),
        );
        expect(client.isConnected, isTrue);
        async.elapse(const Duration(milliseconds: 1));

        expect(heartbeats, [
          RealtimeHeartbeatStatus.sent,
          RealtimeHeartbeatStatus.timeout,
        ]);
        expect(channel.isJoined, isFalse);
        expect(server.connections, hasLength(2));
        expect(client.isConnected, isTrue);

        disconnect(client, async);
      });
    });

    test('sends no second heartbeat while one waits for its reply and '
        'pauses the schedule until it arrives', () {
      fakeAsync((async) {
        final client = connectedClient(async);
        async.elapse(client.heartbeatInterval);
        final heartbeat = server.sentEvents('heartbeat').single;
        async.elapse(client.heartbeatInterval - const Duration(seconds: 1));

        client.probeConnection();
        async.elapse(const Duration(seconds: 3));
        expect(server.sentEvents('heartbeat'), hasLength(1));
        expect(client.isConnected, isTrue);

        server.reply(heartbeat, 'ok');
        async.elapse(RealtimeClient.livenessProbeTimeout);
        expect(client.isConnected, isTrue);
        async.elapse(client.heartbeatInterval);
        expect(server.sentEvents('heartbeat'), hasLength(2));

        disconnect(client, async);
      });
    });

    test('ends on the deadline when the waiting heartbeat gets no reply', () {
      fakeAsync((async) {
        final client = connectedClient(async);
        async.elapse(client.heartbeatInterval);

        client.probeConnection();
        async.elapse(RealtimeClient.livenessProbeTimeout);

        expect(server.sentEvents('heartbeat'), hasLength(1));
        expect(heartbeats.last, RealtimeHeartbeatStatus.timeout);
        expect(server.connections, hasLength(2));

        disconnect(client, async);
      });
    });

    test('follows the normal backoff when the immediate reconnect fails', () {
      fakeAsync((async) {
        final client = connectedClient(async);
        server.refuseConnections = true;
        client.probeConnection();
        async.elapse(RealtimeClient.livenessProbeTimeout);
        expect(server.connections, hasLength(2));
        expect(attempts, [2]);

        async.elapse(const Duration(seconds: 9));
        expect(server.connections, hasLength(2));
        async.elapse(const Duration(seconds: 1));
        expect(server.connections, hasLength(3));

        disconnect(client, async);
      });
    });

    test('waits for the deadline when the heartbeat interval is shorter', () {
      fakeAsync((async) {
        final client = connectedClient(
          async,
          heartbeatInterval: const Duration(seconds: 2),
        );

        client.probeConnection();
        async.elapse(const Duration(seconds: 4));
        expect(client.isConnected, isTrue);
        expect(server.sentEvents('heartbeat'), hasLength(1));
        async.elapse(const Duration(seconds: 1));

        expect(heartbeats.last, RealtimeHeartbeatStatus.timeout);
        expect(server.connections, hasLength(2));
        expect(attempts, isEmpty);

        disconnect(client, async);
      });
    });

    test('sends a fresh heartbeat on a socket opened after a disconnect '
        'left one unanswered', () {
      fakeAsync((async) {
        final client = connectedClient(async);
        async.elapse(client.heartbeatInterval);
        disconnect(client, async);
        unawaited(client.connect());
        async.flushMicrotasks();

        client.probeConnection();
        async.flushMicrotasks();
        server.reply(server.sentEvents('heartbeat').last, 'ok');
        async.elapse(RealtimeClient.livenessProbeTimeout);

        expect(server.sentEvents('heartbeat'), hasLength(2));
        expect(client.isConnected, isTrue);
        expect(server.connections, hasLength(2));

        disconnect(client, async);
      });
    });

    test('does nothing while the socket is not connected', () {
      fakeAsync((async) {
        final client = createClient();
        heartbeats = [];
        client.onHeartbeat.listen(heartbeats.add);

        client.probeConnection();
        async.elapse(RealtimeClient.livenessProbeTimeout);

        expect(heartbeats, isEmpty);
        expect(server.connections, isEmpty);
        expect(server.sent, isEmpty);
      });
    });

    test('a disconnect cancels the deadline', () {
      fakeAsync((async) {
        final client = connectedClient(async);
        client.probeConnection();
        disconnect(client, async);
        async.elapse(RealtimeClient.livenessProbeTimeout);

        expect(heartbeats, [RealtimeHeartbeatStatus.sent]);
        expect(server.connections, hasLength(1));
      });
    });
  });
}
