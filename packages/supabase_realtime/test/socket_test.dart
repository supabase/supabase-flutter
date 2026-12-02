import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:logging/logging.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_realtime/src/constants.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'socket_test_stubs.dart';

typedef WebSocketChannelClosure =
    WebSocketChannel Function(
      String url,
      Map<String, String> headers,
    );

/// Generate a JWT token for testing purposes
///
/// [exp] in seconds since Epoch
String generateJwt([int? exp]) {
  final now = DateTime.now();
  final expiry =
      exp ??
      (now.add(Duration(hours: 1)).millisecondsSinceEpoch / 1000).floor();

  return signedTestJwt({'exp': expiry}, secret: 'your-256-bit-secret');
}

void main() {
  const socketEndpoint = 'wss://localhost:0/';

  late HttpServer mockServer;

  setUp(() async {
    mockServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    WebSocketChannel? channel;

    mockServer
        .transform(WebSocketTransformer())
        .listen(
          (webSocket) {
            channel = IOWebSocketChannel(webSocket);
            channel!.stream.listen((request) {
              channel!.sink.add(request);
            });
          },
          onDone: () {
            unawaited(channel?.sink.close());
          },
        );
  });

  tearDown(() async {
    await mockServer.close();
  });

  group('constructor', () {
    test('sets defaults', () async {
      final socket = RealtimeClient(
        'wss://example.com/socket',
        parameters: {'apikey': '123'},
      );
      expect(socket.channels, isEmpty);
      expect(socket.sendBuffer, isEmpty);
      expect(socket.ref, 0);
      expect(socket.endpoint, 'wss://example.com/socket/websocket');
      expect(socket.timeout, const Duration(milliseconds: 10000));
      expect(
        socket.heartbeatInterval,
        RealtimeConstants.defaultHeartbeatInterval,
      );
      expect(
        socket.headers['X-Client-Info']!.split('/').first,
        'realtime-dart',
      );
      expect(socket.accessToken, '123');
    });

    test('overrides some defaults with options', () async {
      final socket = RealtimeClient(
        'wss://example.com/socket',
        timeout: const Duration(milliseconds: 40000),
        heartbeatInterval: const Duration(seconds: 60),
        headers: {'X-Client-Info': 'supabase-dart/0.0.0'},
      );
      expect(socket.channels, isEmpty);
      expect(socket.sendBuffer, isEmpty);
      expect(socket.ref, 0);
      expect(socket.endpoint, 'wss://example.com/socket/websocket');
      expect(socket.timeout, const Duration(milliseconds: 40000));
      expect(socket.heartbeatInterval, const Duration(seconds: 60));
      expect(socket.headers['X-Client-Info'], 'supabase-dart/0.0.0');
    });

    test('reads the access token of a lowercase authorization header', () {
      final socket = RealtimeClient(
        'wss://example.com/socket',
        parameters: {'apikey': '123'},
        headers: {'authorization': 'Bearer header-jwt'},
      );
      expect(socket.accessToken, 'header-jwt');
    });

    test('keeps the query of the endpoint', () {
      final socket = RealtimeClient('wss://example.com/socket?region=eu');
      expect(socket.endpoint, 'wss://example.com/socket/websocket?region=eu');
    });

    test('adds the log level to the query of the endpoint', () {
      final socket = RealtimeClient(
        'wss://example.com/socket?region=eu',
        logLevel: RealtimeLogLevel.info,
      );
      expect(
        socket.endpoint,
        'wss://example.com/socket/websocket?region=eu&log_level=info',
      );
    });

    test('keeps repeated query parameters of the endpoint', () {
      final socket = RealtimeClient(
        'wss://example.com/socket?region=eu&region=us',
        logLevel: RealtimeLogLevel.info,
      );
      expect(
        socket.endpointUrl,
        'wss://example.com/socket/websocket'
        '?region=eu&region=us&log_level=info&vsn=2.0.0',
      );
    });
  });

  group('endpointURL', () {
    test('returns endpoint for given full url', () {
      final socket = RealtimeClient('wss://example.org/chat');
      expect(
        socket.endpointUrl,
        'wss://example.org/chat/websocket?vsn=2.0.0',
      );
    });

    test('returns endpoint with parameters', () {
      final socket = RealtimeClient(
        'ws://example.org/chat',
        parameters: {'foo': 'bar'},
      );
      expect(
        socket.endpointUrl,
        'ws://example.org/chat/websocket?foo=bar&vsn=2.0.0',
      );
    });

    test('returns endpoint with apikey', () {
      final socket = RealtimeClient(
        'ws://example.org/chat',
        parameters: {
          'apikey': '123456789',
        },
      );
      expect(
        socket.endpointUrl,
        'ws://example.org/chat/websocket?apikey=123456789&vsn=2.0.0',
      );
    });
  });

  group('connect with Websocket', () {
    late RealtimeClient socket;

    setUp(() {
      socket = RealtimeClient('ws://localhost:${mockServer.port}');
    });

    tearDown(() async {
      await socket.disconnect();
    });

    test('establishes websocket connection with endpoint', () async {
      final connectFuture = socket.connect();
      expect(socket.connectionState, SocketState.connecting);

      final connection = socket.connection;

      await connectFuture;
      expect(socket.connectionState, SocketState.open);

      expect(connection, isA<IOWebSocketChannel>());
      //! Not verifying connection url
    });

    test('emits connection state events on the streams', () async {
      final statuses = <RealtimeConnectionStatus>[];
      socket.onStatusChange.listen((change) {
        statuses.add(change.status);
      });
      late RealtimeMessage lastMessage;
      socket.onMessage.listen((message) {
        lastMessage = message;
      });

      await socket.connect();
      await Future.delayed(const Duration(milliseconds: 200));
      expect(statuses, [RealtimeConnectionStatus.open]);

      await socket.sendHeartbeat();
      // need to wait for event to trigger
      await Future.delayed(const Duration(seconds: 1));
      expect(lastMessage.event, 'heartbeat');

      await socket.disconnect();
      await Future.delayed(const Duration(seconds: 1));
      expect(statuses, [
        RealtimeConnectionStatus.open,
        RealtimeConnectionStatus.closed,
      ]);
    });

    test('emits errors on the onStatusChange stream', () async {
      final RealtimeClient erroneousSocket = RealtimeClient('badurl');
      final errorFuture = erroneousSocket.onStatusChange.first;

      unawaited(erroneousSocket.connect());

      await expectLater(
        errorFuture,
        throwsA(
          isA<RealtimeTransportException>().having(
            (error) => error.cause,
            'cause',
            isA<WebSocketException>(),
          ),
        ),
      );
    });

    test('reports the close code and reason with the closed status', () async {
      final mockedSocketChannel = MockIOWebSocketChannel();
      final mockedSink = MockWebSocketSink();
      final streamController = StreamController<dynamic>();
      final mockedSocket = RealtimeClient(
        socketEndpoint,
        reconnectAfter: (tries) => const Duration(seconds: 100),
        transport: (url, headers) => mockedSocketChannel,
      );
      when(() => mockedSocketChannel.ready).thenAnswer((_) => Future.value());
      when(() => mockedSocketChannel.sink).thenReturn(mockedSink);
      when(
        () => mockedSocketChannel.stream,
      ).thenAnswer((_) => streamController.stream);
      when(() => mockedSocketChannel.closeCode).thenReturn(1011);
      when(() => mockedSocketChannel.closeReason).thenReturn('server error');
      when(() => mockedSink.close()).thenAnswer((_) => Future.value());

      final closed = mockedSocket.onStatusChange.firstWhere(
        (change) => change.status == RealtimeConnectionStatus.closed,
      );

      await mockedSocket.connect();
      await streamController.close();

      final change = await closed;
      expect(change.closeEvent?.code, 1011);
      expect(change.closeEvent?.reason, 'server error');

      await mockedSocket.disconnect();
    });

    test('is idempotent', () {
      unawaited(socket.connect());
      final connection = socket.connection;
      unawaited(socket.connect());
      expect(socket.connection, connection);
    });
  });

  group('disconnect', () {
    late RealtimeClient socket;
    setUp(() {
      socket = RealtimeClient('ws://localhost:${mockServer.port}');
    });

    tearDown(() async {
      await socket.disconnect();
    });

    test('removes existing connection', () async {
      await socket.connect();

      expect(socket.connection, isNotNull);
      await socket.disconnect();

      expect(socket.connection, isNull);
    });

    test('calls connection close callback', () async {
      final mockedSocketChannel = MockIOWebSocketChannel();
      final mockedSocket = RealtimeClient(
        socketEndpoint,
        transport: (url, headers) {
          return mockedSocketChannel;
        },
      );
      final mockedSink = MockWebSocketSink();

      when(() => mockedSocketChannel.sink).thenReturn(mockedSink);
      when(() => mockedSocketChannel.ready).thenAnswer((_) => Future.value());
      when(
        () => mockedSocketChannel.stream,
      ).thenAnswer((_) => StreamController<dynamic>.broadcast().stream);
      when(
        () => mockedSink.close(any(), any()),
      ).thenAnswer((_) => Future.value());

      const tCode = 12;
      const tReason = 'reason';

      await mockedSocket.connect();
      await Future.delayed(const Duration(milliseconds: 200));
      await mockedSocket.disconnect(code: tCode, reason: tReason);
      await Future.delayed(const Duration(milliseconds: 200));

      verify(
        () => mockedSink.close(
          captureAny(that: equals(tCode)),
          captureAny(that: equals(tReason)),
        ),
      ).called(1);
    });

    test('disconnecting a closed connections stays closed', () async {
      socket = RealtimeClient(
        'ws://localhost:${mockServer.port}',
        reconnectAfter: (_) => const Duration(minutes: 1),
      );
      await socket.connect();
      expect(socket.connectionState, SocketState.open);
      final closed = socket.onStatusChange
          .firstWhere(
            (change) => change.status == RealtimeConnectionStatus.closed,
          )
          .timeout(const Duration(seconds: 5));
      await mockServer.close();
      await closed;
      expect(socket.connectionState, SocketState.closed);
      expect(socket.connection, isNotNull);

      final disconnectFuture = socket.disconnect();

      // `connectionState` stays `closed` during disconnect
      expect(socket.connectionState, SocketState.closed);
      await disconnectFuture;
      expect(socket.connectionState, SocketState.closed);
      expect(socket.connection, isNull);
    });

    test('cancels a pending reconnect after an unexpected drop', () async {
      final streamController = StreamController<dynamic>();
      final mockedSocketChannel = MockIOWebSocketChannel();
      final mockedSink = MockWebSocketSink();
      var connectCount = 0;

      when(() => mockedSocketChannel.ready).thenAnswer((_) => Future.value());
      when(() => mockedSocketChannel.sink).thenReturn(mockedSink);
      when(
        () => mockedSocketChannel.stream,
      ).thenAnswer((_) => streamController.stream);
      when(
        () => mockedSink.close(any(), any()),
      ).thenAnswer((_) => Future.value());
      when(() => mockedSink.close()).thenAnswer((_) => Future.value());

      final mockedSocket = RealtimeClient(
        socketEndpoint,
        // Reconnect almost immediately so the test doesn't wait for the
        // default backoff.
        reconnectAfter: (tries) => const Duration(milliseconds: 20),
        transport: (url, headers) {
          connectCount++;
          return mockedSocketChannel;
        },
      );

      await mockedSocket.connect();
      expect(connectCount, 1);

      // Simulate the server dropping the connection: `onDone` fires, the socket
      // is marked closed and a reconnect is scheduled.
      await streamController.close();
      await Future.delayed(const Duration(milliseconds: 5));
      expect(mockedSocket.connectionState, SocketState.closed);

      // The user disconnects explicitly while the socket is already closed.
      await mockedSocket.disconnect();

      // Wait past the reconnect delay; the scheduled reconnect must be
      // canceled.
      await Future.delayed(const Duration(milliseconds: 60));
      expect(
        connectCount,
        1,
        reason: 'must not reopen after a user disconnect',
      );
    });

    test('reconnects on a manual connect() after an unexpected drop', () async {
      final firstController = StreamController<dynamic>();
      final firstChannel = MockIOWebSocketChannel();
      final firstSink = MockWebSocketSink();
      when(() => firstChannel.ready).thenAnswer((_) => Future.value());
      when(() => firstChannel.sink).thenReturn(firstSink);
      when(() => firstChannel.stream).thenAnswer((_) => firstController.stream);
      when(
        () => firstSink.close(any(), any()),
      ).thenAnswer((_) => Future.value());
      when(() => firstSink.close()).thenAnswer((_) => Future.value());

      final secondController = StreamController<dynamic>();
      addTearDown(secondController.close);
      final secondChannel = MockIOWebSocketChannel();
      final secondSink = MockWebSocketSink();
      when(() => secondChannel.ready).thenAnswer((_) => Future.value());
      when(() => secondChannel.sink).thenReturn(secondSink);
      when(
        () => secondChannel.stream,
      ).thenAnswer((_) => secondController.stream);
      when(
        () => secondSink.close(any(), any()),
      ).thenAnswer((_) => Future.value());
      when(() => secondSink.close()).thenAnswer((_) => Future.value());

      var connectCount = 0;
      final mockedSocket = RealtimeClient(
        socketEndpoint,
        // Large delay so the automatic reconnect stays dormant during the
        // test and the manual reconnect below is what reopens the socket.
        reconnectAfter: (tries) => const Duration(seconds: 100),
        transport: (url, headers) {
          connectCount++;
          return connectCount == 1 ? firstChannel : secondChannel;
        },
      );

      await mockedSocket.connect();
      expect(connectCount, 1);
      expect(mockedSocket.connectionState, SocketState.open);

      // Simulate the server dropping the connection.
      await firstController.close();
      await Future.delayed(const Duration(milliseconds: 5));
      expect(mockedSocket.connectionState, SocketState.closed);

      // A manual reconnect must open a fresh connection instead of being a
      // no-op because `connection` still references the dropped socket.
      await mockedSocket.connect();
      expect(
        connectCount,
        2,
        reason: 'manual connect() must reconnect after a drop',
      );
      expect(mockedSocket.connectionState, SocketState.open);

      await mockedSocket.disconnect();
    });

    test('grows the reconnect backoff across failed attempts', () async {
      final triesSeen = <int>[];
      var attempt = 0;

      final failingChannel = MockIOWebSocketChannel();
      final failingSink = MockWebSocketSink();
      when(
        () => failingChannel.ready,
      ).thenAnswer((_) => Future.error(Exception('unavailable')));
      when(() => failingChannel.sink).thenReturn(failingSink);
      when(
        () => failingSink.close(any(), any()),
      ).thenAnswer((_) => Future.value());
      when(() => failingSink.close()).thenAnswer((_) => Future.value());

      final successController = StreamController<dynamic>();
      addTearDown(successController.close);
      final successChannel = MockIOWebSocketChannel();
      final successSink = MockWebSocketSink();
      when(() => successChannel.ready).thenAnswer((_) => Future.value());
      when(() => successChannel.sink).thenReturn(successSink);
      when(
        () => successChannel.stream,
      ).thenAnswer((_) => successController.stream);
      when(
        () => successSink.close(any(), any()),
      ).thenAnswer((_) => Future.value());
      when(() => successSink.close()).thenAnswer((_) => Future.value());

      final mockedSocket = RealtimeClient(
        socketEndpoint,
        reconnectAfter: (tries) {
          triesSeen.add(tries);
          return const Duration(milliseconds: 10);
        },
        transport: (url, headers) {
          attempt++;
          // Fail the first attempts so the client keeps retrying, then let it
          // connect so the reconnect loop stops.
          return attempt <= 3 ? failingChannel : successChannel;
        },
      );

      await mockedSocket.connect();

      // Wait for the failing attempts to cycle and the fourth to connect.
      await Future.delayed(const Duration(milliseconds: 100));

      // The retry counter must grow (1, 2, 3, ...) across reconnect attempts
      // instead of being reset to 1 on every `disconnect()` in `_reconnect`.
      expect(triesSeen.take(3), [1, 2, 3]);
      expect(mockedSocket.connectionState, SocketState.open);

      await mockedSocket.disconnect();
    });

    test('disconnecting an open connection', () async {
      await socket.connect();
      expect(socket.connectionState, SocketState.open);

      final disconnectFuture = socket.disconnect();

      // `connectionState` stays `closed` during disconnect
      expect(socket.connectionState, SocketState.disconnecting);
      await disconnectFuture;
      expect(socket.connectionState, SocketState.disconnected);
      expect(socket.connection, isNull);
    });

    test('does not throw when no connection', () {
      expect(() => socket.disconnect(), returnsNormally);
    });

    test('times out and finalizes disconnect when sink.close hangs', () async {
      final mockedSocketChannel = MockIOWebSocketChannel();
      final mockedSink = MockWebSocketSink();
      final streamController = StreamController<dynamic>.broadcast();
      final closeCompleter = Completer<void>();
      final mockedSocket = RealtimeClient(
        socketEndpoint,
        transport: (url, headers) => mockedSocketChannel,
        connectionCloseTimeout: const Duration(milliseconds: 100),
      );
      var closeEvents = 0;
      mockedSocket.onStatusChange
          .where((change) => change.status == RealtimeConnectionStatus.closed)
          .listen((_) => closeEvents += 1);

      when(() => mockedSocketChannel.ready).thenAnswer((_) => Future.value());
      when(() => mockedSocketChannel.sink).thenReturn(mockedSink);
      when(
        () => mockedSocketChannel.stream,
      ).thenAnswer((_) => streamController.stream);
      when(() => mockedSink.close()).thenAnswer((_) => closeCompleter.future);

      await mockedSocket.connect();
      expect(mockedSocket.connectionState, SocketState.open);

      await mockedSocket.disconnect();
      // Wait for the async stream delivery of the close event.
      await Future<void>.delayed(Duration.zero);
      expect(mockedSocket.connectionState, SocketState.disconnected);
      expect(mockedSocket.connection, isNull);
      expect(closeEvents, 1);
      verify(() => mockedSink.close()).called(1);

      await streamController.close();
    });
  });

  //! Note: not checking connection states since it is based on an enum.

  group('channel', () {
    const tTopic = 'topic';
    const channelConfig = RealtimeChannelConfig();
    late RealtimeClient socket;
    setUp(() {
      socket = RealtimeClient(
        socketEndpoint,
        connectionCloseTimeout: const Duration(milliseconds: 100),
      );
    });

    tearDown(() async {
      await socket.disconnect();
    });

    test('returns channel with given topic and parameters', () {
      final channel = socket.channel(
        tTopic,
        channelConfig,
      );

      expect(channel.socket, socket);
      expect(channel.topic, 'realtime:topic');
      expect(channel.joinPush.payload, {
        'config': {
          'broadcast': {'ack': false, 'self': false},
          'presence': {'key': '', 'enabled': false},
          'postgres_changes': <Object>[],
          'private': false,
        },
      });
    });

    test('adds channel to sockets channels list', () {
      expect(socket.channels, isEmpty);

      final channel = socket.channel(
        tTopic,
        channelConfig,
      );

      expect(socket.channels, hasLength(1));

      final foundChannel = socket.channels[0];
      expect(foundChannel, channel);
    });

    test('returns the registered channel for a topic in use', () {
      RealtimeChannelConfig config() => RealtimeChannelConfig(
        private: true,
        presenceKey: 'user-1',
        replay: ReplayOption(since: DateTime.utc(2026), limit: 10),
      );
      final channel = socket.channel(tTopic, config());

      expect(socket.channel(tTopic, config()), same(channel));
      expect(socket.channels, [channel]);
    });

    test('throws for a topic in use with other options', () {
      final channel = socket.channel(tTopic);

      for (final config in [
        const RealtimeChannelConfig(private: true),
        const RealtimeChannelConfig(presenceKey: 'other-user'),
        RealtimeChannelConfig(replay: ReplayOption(since: DateTime.utc(2026))),
      ]) {
        expect(
          () => socket.channel(tTopic, config),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains("'$tTopic' is already registered with other options"),
            ),
          ),
        );
      }
      expect(socket.channels, [channel]);
    });

    test(
      'creates a channel with new options once the old one is removed',
      () async {
        final realtime = MockRealtimeTransport();
        final client = RealtimeClient(socketEndpoint, transport: realtime.call);
        addTearDown(client.disconnect);
        final channel = client.channel(tTopic);
        final subscribed = channel.onStatusChange.firstWhere(
          (change) => change.status == RealtimeSubscribeStatus.subscribed,
        );
        channel.subscribe();
        await subscribed;

        unawaited(client.removeChannel(channel));
        final replacement = client.channel(
          tTopic,
          const RealtimeChannelConfig(private: true),
        );

        expect(replacement, isNot(same(channel)));
        expect(replacement.config.private, isTrue);
        expect(client.channels, [replacement]);
      },
    );

    test('creates a new channel for a topic whose channel is leaving', () {
      final channel = socket.channel(tTopic).subscribe();
      unawaited(channel.unsubscribe());

      final replacement = socket.channel(tTopic);

      expect(replacement, isNot(same(channel)));
      expect(socket.channels, [replacement]);
    });
  });

  group('remove', () {
    test('removes given channel from channels', () {
      final mockedChannel1 = MockChannel();
      when(() => mockedChannel1.joinRef).thenReturn('1');

      final mockedChannel2 = MockChannel();
      when(() => mockedChannel2.joinRef).thenReturn('2');

      const tTopic1 = 'topic-1';
      const tTopic2 = 'topic-2';

      final mockedSocket = SocketWithMockedChannel(socketEndpoint);
      mockedSocket.mockedChannelLooker.addAll({
        tTopic1: mockedChannel1,
        tTopic2: mockedChannel2,
      });

      final channel1 = mockedSocket.channel(tTopic1);
      final channel2 = mockedSocket.channel(tTopic2);

      mockedSocket.remove(channel1);
      expect(mockedSocket.channels, hasLength(1));

      final foundChannel = mockedSocket.channels[0];
      expect(foundChannel, channel2);
    });

    test('keeps the other channels when none of them have joined', () {
      // Channels that have never subscribed all share the empty join ref, so
      // matching on it removed every one of them at once.
      final socket = RealtimeClient(socketEndpoint);
      final channel1 = socket.channel('topic-1');
      socket.channel('topic-2');
      socket.channel('topic-3');

      socket.remove(channel1);

      expect(
        socket.channels.map((channel) => channel.topic),
        ['realtime:topic-2', 'realtime:topic-3'],
      );
    });

    test('removes only the given channel when topics are duplicated', () {
      final socket = RealtimeClient(socketEndpoint);
      final channel1 = RealtimeChannel('realtime:topic', socket);
      final channel2 = RealtimeChannel('realtime:topic', socket);
      socket
        ..addChannelForTesting(channel1)
        ..addChannelForTesting(channel2);

      socket.remove(channel1);

      expect(socket.channels, [channel2]);
    });

    test('a close message that removes its channels does not break the '
        'dispatch to the other members of the topic', () {
      // A phx_close trigger removes its channel from the client synchronously,
      // which must not invalidate the dispatch iteration over the members.
      final socket = RealtimeClient(socketEndpoint);
      final channel1 = RealtimeChannel('realtime:topic', socket);
      final channel2 = RealtimeChannel('realtime:topic', socket);
      socket
        ..addChannelForTesting(channel1)
        ..addChannelForTesting(channel2);

      socket.onConnectionMessage('[null,null,"realtime:topic","phx_close",{}]');

      expect(socket.channels, isEmpty);
    });
  });

  group('deferred disconnect', () {
    test('defaults to twice the heartbeat interval', () {
      final socket = RealtimeClient(socketEndpoint);
      expect(
        socket.disconnectOnEmptyChannelsAfter,
        RealtimeConstants.defaultHeartbeatInterval * 2,
      );

      final customSocket = RealtimeClient(
        socketEndpoint,
        heartbeatInterval: const Duration(seconds: 5),
      );
      expect(
        customSocket.disconnectOnEmptyChannelsAfter,
        const Duration(milliseconds: 10000),
      );

      final explicitSocket = RealtimeClient(
        socketEndpoint,
        disconnectOnEmptyChannelsAfter: const Duration(milliseconds: 1234),
      );
      expect(
        explicitSocket.disconnectOnEmptyChannelsAfter,
        const Duration(milliseconds: 1234),
      );
    });

    test(
      'does not disconnect immediately when the last channel is removed',
      () async {
        final socket = RealtimeClient(
          'ws://localhost:${mockServer.port}',
          disconnectOnEmptyChannelsAfter: const Duration(milliseconds: 200),
        );
        await socket.connect();
        expect(socket.isConnected, isTrue);

        final channel = socket.channel('topic');
        socket.remove(channel);

        expect(socket.isConnected, isTrue);
        await socket.disconnect();
      },
    );

    test('disconnects after the delay when channels stay empty', () async {
      final socket = RealtimeClient(
        'ws://localhost:${mockServer.port}',
        disconnectOnEmptyChannelsAfter: const Duration(milliseconds: 200),
      );
      await socket.connect();

      final channel = socket.channel('topic');
      socket.remove(channel);

      expect(socket.isConnected, isTrue);
      await Future.delayed(const Duration(milliseconds: 400));
      expect(socket.isConnected, isFalse);
    });

    test(
      'cancels the pending disconnect when a new channel is created',
      () async {
        final socket = RealtimeClient(
          'ws://localhost:${mockServer.port}',
          disconnectOnEmptyChannelsAfter: const Duration(milliseconds: 200),
        );
        await socket.connect();

        final channel = socket.channel('topic');
        socket.remove(channel);
        socket.channel('new-topic');

        await Future.delayed(const Duration(milliseconds: 400));
        expect(socket.isConnected, isTrue);
        await socket.disconnect();
      },
    );

    test(
      'disconnects immediately when disconnectOnEmptyChannelsAfter is zero',
      () async {
        final socket = RealtimeClient(
          'ws://localhost:${mockServer.port}',
          disconnectOnEmptyChannelsAfter: Duration.zero,
        );
        await socket.connect();

        final channel = socket.channel('topic');
        socket.remove(channel);

        await Future.delayed(const Duration(milliseconds: 100));
        expect(socket.isConnected, isFalse);
      },
    );

    test('disconnect cancels a pending deferred disconnect', () async {
      final socket = RealtimeClient(
        'ws://localhost:${mockServer.port}',
        disconnectOnEmptyChannelsAfter: const Duration(milliseconds: 200),
      );
      await socket.connect();

      final channel = socket.channel('topic');
      socket.remove(channel);
      await socket.disconnect();

      await socket.connect();
      socket.channel('topic-2');
      await Future.delayed(const Duration(milliseconds: 400));
      expect(socket.isConnected, isTrue);
      await socket.disconnect();
    });

    test(
      'removeChannel schedules a deferred disconnect for the last channel',
      () async {
        final socket = RealtimeClient(
          'ws://localhost:${mockServer.port}',
          disconnectOnEmptyChannelsAfter: const Duration(milliseconds: 200),
        );
        await socket.connect();

        final channel = socket.channel('topic');
        await socket.removeChannel(channel);

        expect(socket.isConnected, isTrue);
        await Future.delayed(const Duration(milliseconds: 400));
        expect(socket.isConnected, isFalse);
      },
    );

    test('channel.unsubscribe schedules a deferred disconnect', () async {
      final socket = RealtimeClient(
        'ws://localhost:${mockServer.port}',
        disconnectOnEmptyChannelsAfter: const Duration(milliseconds: 200),
      );
      await socket.connect();

      final channel = socket.channel('topic');
      await channel.unsubscribe();

      expect(socket.isConnected, isTrue);
      await Future.delayed(const Duration(milliseconds: 400));
      expect(socket.isConnected, isFalse);
    });

    test('removeAllChannels disconnects immediately', () async {
      final socket = RealtimeClient(
        'ws://localhost:${mockServer.port}',
        disconnectOnEmptyChannelsAfter: const Duration(milliseconds: 10000),
      );
      await socket.connect();
      expect(socket.isConnected, isTrue);

      socket.channel('channel-1');
      socket.channel('channel-2');

      await socket.removeAllChannels();
      expect(socket.isConnected, isFalse);
    });
  });

  group('push', () {
    const topic = 'topic';
    const event = ChannelEvent.leave;
    const payload = 'payload';
    const ref = 'ref';
    // Protocol 2.0.0 text frames are positional arrays:
    // [join_ref, ref, topic, event, payload].
    final jsonData = json.encode([
      null,
      ref,
      topic,
      event.eventName(),
      payload,
    ]);

    IOWebSocketChannel mockedSocketChannel;
    late RealtimeClient mockedSocket;
    late WebSocketSink mockedSink;

    setUp(() {
      mockedSocketChannel = MockIOWebSocketChannel();
      mockedSocket = RealtimeClient(
        socketEndpoint,
        transport: (url, headers) {
          return mockedSocketChannel;
        },
      );
      mockedSink = MockWebSocketSink();

      when(() => mockedSocketChannel.sink).thenReturn(mockedSink);
      when(() => mockedSocketChannel.ready).thenAnswer((_) => Future.value());
      when(
        () => mockedSocketChannel.stream,
      ).thenAnswer((_) => StreamController<dynamic>.broadcast().stream);
      when(() => mockedSink.close()).thenAnswer((_) => Future.value());
    });

    test('sends data to connection when connected', () async {
      await mockedSocket.connect();

      final message = RealtimeMessage.outgoing(
        topic: topic,
        payload: payload,
        event: event,
        ref: ref,
      );
      mockedSocket.push(message);

      verify(
        () => mockedSink.add(captureAny(that: equals(jsonData))),
      ).called(1);
    });

    test('buffers data when not connected and flushes on connect', () async {
      expect(mockedSocket.sendBuffer, isEmpty);

      final message = RealtimeMessage.outgoing(
        topic: topic,
        payload: payload,
        event: event,
        ref: ref,
      );
      mockedSocket.push(message);

      verifyNever(() => mockedSink.add(any()));
      expect(mockedSocket.sendBuffer, hasLength(1));

      await mockedSocket.connect();
      await pumpEventQueue();

      verify(
        () => mockedSink.add(captureAny(that: equals(jsonData))),
      ).called(1);
      expect(mockedSocket.sendBuffer, isEmpty);
    });

    test('sends a broadcast with a binary payload as a binary frame', () async {
      await mockedSocket.connect();

      final binaryPayload = Uint8List.fromList([1, 2, 3]);
      final message = RealtimeMessage.outgoing(
        topic: 'realtime:room',
        event: ChannelEvent.broadcast,
        payload: {
          'type': 'broadcast',
          'event': 'file',
          'payload': binaryPayload,
        },
      );
      mockedSocket.push(message);

      verify(
        () => mockedSink.add(captureAny(that: isA<Uint8List>())),
      ).called(1);
    });

    test('uses a custom encode override when provided', () async {
      final customChannel = MockIOWebSocketChannel();
      final customSink = MockWebSocketSink();
      when(() => customChannel.sink).thenReturn(customSink);
      when(() => customChannel.ready).thenAnswer((_) => Future.value());
      when(
        () => customChannel.stream,
      ).thenAnswer((_) => StreamController<dynamic>.broadcast().stream);
      when(() => customSink.close()).thenAnswer((_) => Future.value());

      final customSocket = RealtimeClient(
        socketEndpoint,
        transport: (url, headers) => customChannel,
        encode: (_) async => 'custom-frame',
      );
      await customSocket.connect();

      customSocket.push(
        RealtimeMessage.outgoing(
          topic: topic,
          payload: payload,
          event: event,
          ref: ref,
        ),
      );
      await pumpEventQueue();

      verify(
        () => customSink.add(captureAny(that: equals('custom-frame'))),
      ).called(1);
    });

    test('never formats the payload into a log record', () {
      final counter = _FormatCounter();
      final countingPayload = _IterationCountingMap({
        'apikey': 'secret',
        'value': counter,
      });
      final message = RealtimeMessage(
        topic: topic,
        payload: countingPayload,
        event: event.eventName(),
        ref: ref,
      );

      mockedSocket.push(message);
      expect(counter.count, 0);
      expect(countingPayload.iterations, 0);

      final records = _recordFinestLogs();
      mockedSocket.push(message);
      expect(counter.count, 0);
      expect(countingPayload.iterations, 0);
      expect(records.single, _isPayloadFreeRecord('Push $topic'));
    });
  });

  group('onConnectionMessage', () {
    test('drops a malformed frame without throwing', () {
      final socket = RealtimeClient(socketEndpoint);
      expect(
        () => socket.onConnectionMessage('{"not": "an array"}'),
        returnsNormally,
      );
    });

    test(
      'never formats a received payload into a log record',
      () async {
        final counter = _FormatCounter();
        final payload = _IterationCountingMap({
          'apikey': 'secret',
          'value': counter,
        });
        final socket = RealtimeClient(
          socketEndpoint,
          decode: (_) async => RealtimeMessage(
            topic: 'realtime:room',
            event: 'broadcast',
            payload: payload,
          ),
        );

        socket.onConnectionMessage('frame');
        await pumpEventQueue();
        expect(counter.count, 0);
        expect(payload.iterations, 0);

        final records = _recordFinestLogs();
        socket.onConnectionMessage('frame');
        await pumpEventQueue();
        expect(counter.count, 0);
        expect(payload.iterations, 0);
        expect(records.single, _isPayloadFreeRecord('Receive  realtime:room'));
      },
    );

    test('dispatches a received binary broadcast to onBroadcast', () async {
      final socket = RealtimeClient(socketEndpoint);
      final channel = socket.channel('room');

      BroadcastMessage? received;
      channel.onBroadcast(event: 'cursor').listen((message) {
        received = message;
      });

      final topic = utf8.encode('realtime:room');
      final event = utf8.encode('cursor');
      final payload = utf8.encode(json.encode({'x': 1}));
      final frame = Uint8List.fromList([
        4, // kind: userBroadcast
        topic.length,
        event.length,
        0, // metadata size
        1, // payload encoding: json
        ...topic,
        ...event,
        ...payload,
      ]);

      socket.onConnectionMessage(frame);
      // Wait for the async stream delivery of the broadcast event.
      await Future<void>.delayed(Duration.zero);

      expect(
        received,
        const BroadcastMessage(
          event: 'cursor',
          payload: JsonBroadcastPayload({'x': 1}),
        ),
      );
    });
  });

  group('makeRef', () {
    late RealtimeClient socket;
    setUp(() {
      socket = RealtimeClient(socketEndpoint);
    });

    tearDown(() async {
      await socket.disconnect();
    });

    test('returns next message ref', () {
      expect(socket.ref, 0);
      expect(socket.makeRef(), '1');
      expect(socket.ref, 1);
      expect(socket.makeRef(), '2');
      expect(socket.ref, 2);
    });

    test('restarts for overflow', () {
      socket.ref = 9223372036854775807;
      expect(socket.makeRef(), '0');
      expect(socket.ref, 0);
    });
  });

  group('setAccessToken', () {
    final token = generateJwt();
    const version = RealtimeConstants.joinVersion;
    final pushPayload = {'access_token': token};

    test(
      "sets access token, updates channels' join payload, and pushes token to "
      "channels",
      () async {
        final mockedChannel1 = MockChannel();
        when(() => mockedChannel1.joinedOnce).thenReturn(true);
        when(() => mockedChannel1.isJoined).thenReturn(true);
        when(
          () => mockedChannel1.push(ChannelEvent.accessToken, pushPayload),
        ).thenReturn(MockPush());

        final mockedChannel2 = MockChannel();
        when(() => mockedChannel2.joinedOnce).thenReturn(true);
        when(() => mockedChannel2.isJoined).thenReturn(true);
        when(
          () => mockedChannel2.push(ChannelEvent.accessToken, pushPayload),
        ).thenReturn(MockPush());

        const tTopic1 = 'topic-1';
        const tTopic2 = 'topic-2';

        final mockedSocket = SocketWithMockedChannel(socketEndpoint);
        mockedSocket.mockedChannelLooker.addAll({
          tTopic1: mockedChannel1,
          tTopic2: mockedChannel2,
        });

        final channel1 = mockedSocket.channel(tTopic1);
        final channel2 = mockedSocket.channel(tTopic2);

        await mockedSocket.setAccessToken(token);

        expect(mockedSocket.accessToken, token);

        verify(
          () => channel1.updateJoinAccessToken(token, version: version),
        ).called(1);
        verify(
          () => channel2.updateJoinAccessToken(token, version: version),
        ).called(1);
        verify(
          () => channel1.push(ChannelEvent.accessToken, pushPayload),
        ).called(1);
        verify(
          () => channel2.push(ChannelEvent.accessToken, pushPayload),
        ).called(1);
      },
    );

    test(
      "sets access token, updates channels' join payload, and pushes token to "
      "channels if is not a jwt",
      () async {
        final mockedChannel1 = MockChannel();
        final mockedChannel2 = MockChannel();
        final mockedChannel3 = MockChannel();

        when(() => mockedChannel1.joinedOnce).thenReturn(true);
        when(() => mockedChannel1.isJoined).thenReturn(true);
        when(
          () => mockedChannel1.push(ChannelEvent.accessToken, any()),
        ).thenReturn(MockPush());

        when(() => mockedChannel2.joinedOnce).thenReturn(false);
        when(() => mockedChannel2.isJoined).thenReturn(false);
        when(
          () => mockedChannel2.push(ChannelEvent.accessToken, any()),
        ).thenReturn(MockPush());

        when(() => mockedChannel3.joinedOnce).thenReturn(true);
        when(() => mockedChannel3.isJoined).thenReturn(true);
        when(
          () => mockedChannel3.push(ChannelEvent.accessToken, any()),
        ).thenReturn(MockPush());

        const tTopic1 = 'test-topic1';
        const tTopic2 = 'test-topic2';
        const tTopic3 = 'test-topic3';

        final mockedSocket = SocketWithMockedChannel(socketEndpoint);
        mockedSocket.mockedChannelLooker.addAll({
          tTopic1: mockedChannel1,
          tTopic2: mockedChannel2,
          tTopic3: mockedChannel3,
        });

        final channel1 = mockedSocket.channel(tTopic1);
        final channel2 = mockedSocket.channel(tTopic2);
        final channel3 = mockedSocket.channel(tTopic3);

        const authToken = 'sb-key';
        final expectedPushPayload = {'access_token': authToken};

        await mockedSocket.setAccessToken(authToken);

        expect(mockedSocket.accessToken, authToken);

        verify(
          () => channel1.updateJoinAccessToken(authToken, version: version),
        ).called(1);
        verify(
          () => channel2.updateJoinAccessToken(authToken, version: version),
        ).called(1);
        verify(
          () => channel3.updateJoinAccessToken(authToken, version: version),
        ).called(1);

        verify(
          () => channel1.push(ChannelEvent.accessToken, expectedPushPayload),
        ).called(1);
        verifyNever(
          () => channel2.push(ChannelEvent.accessToken, expectedPushPayload),
        );
        verify(
          () => channel3.push(ChannelEvent.accessToken, expectedPushPayload),
        ).called(1);
      },
    );
  });

  group('on connection open', () {
    test('rejoins only errored channels', () async {
      final mockedSocketChannel = MockIOWebSocketChannel();
      final mockedSink = MockWebSocketSink();
      final streamController = StreamController<dynamic>.broadcast();
      final erroredChannel = MockChannel();
      final healthyChannel = MockChannel();
      final socket = RealtimeClient(
        socketEndpoint,
        transport: (url, headers) => mockedSocketChannel,
      );
      var opens = 0;
      socket.onStatusChange
          .where((change) => change.status == RealtimeConnectionStatus.open)
          .listen((_) => opens += 1);

      when(() => mockedSocketChannel.ready).thenAnswer((_) => Future.value());
      when(() => mockedSocketChannel.sink).thenReturn(mockedSink);
      when(
        () => mockedSocketChannel.stream,
      ).thenAnswer((_) => streamController.stream);
      when(() => mockedSink.close()).thenAnswer((_) => Future.value());
      when(() => erroredChannel.isErrored).thenReturn(true);
      when(() => healthyChannel.isErrored).thenReturn(false);
      when(() => erroredChannel.isJoinRejected).thenReturn(false);
      when(() => erroredChannel.rejoin()).thenReturn(null);

      socket.addChannelForTesting(erroredChannel);
      socket.addChannelForTesting(healthyChannel);
      await socket.connect();

      verify(() => erroredChannel.rejoin()).called(1);
      verifyNever(() => healthyChannel.rejoin());
      // Wait for the async stream delivery of the open event.
      await Future<void>.delayed(Duration.zero);
      expect(opens, 1);
      expect(socket.connectionState, SocketState.open);

      await socket.disconnect();
      await streamController.close();
    });
  });

  group('access token on connect', () {
    test(
      'resolves the token and patches buffered join payloads before flushing',
      () async {
        final token = generateJwt();
        var tokenCallbackCalls = 0;

        final streamController = StreamController<dynamic>.broadcast();
        final readyCompleter = Completer<void>();
        final capturedMessages = <String>[];
        final joinSent = Completer<List<dynamic>>();
        final subscribed = Completer<void>();

        final mockedChannel = MockIOWebSocketChannel();
        final mockedSink = MockWebSocketSink();
        when(() => mockedChannel.sink).thenReturn(mockedSink);
        when(
          () => mockedChannel.ready,
        ).thenAnswer((_) => readyCompleter.future);
        when(
          () => mockedChannel.stream,
        ).thenAnswer((_) => streamController.stream);
        when(
          () => mockedSink.close(any(), any()),
        ).thenAnswer((_) => Future.value());
        when(() => mockedSink.close()).thenAnswer((_) => Future.value());
        when(() => mockedSink.add(any())).thenAnswer((invocation) {
          final raw = invocation.positionalArguments.first as String;
          capturedMessages.add(raw);
          final frame = json.decode(raw) as List;
          if (frame[3] == ChannelEvent.join.eventName() &&
              !joinSent.isCompleted) {
            joinSent.complete(frame);
          }
        });

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => mockedChannel,
          customAccessToken: () async {
            tokenCallbackCalls++;
            return token;
          },
        );

        final channel = socket.channel('realtime:test');
        channel.onStatusChange.listen((change) {
          if (change.status == RealtimeSubscribeStatus.subscribed &&
              !subscribed.isCompleted) {
            subscribed.complete();
          }
        });
        channel.subscribe();

        // The join is buffered while the socket is still connecting and the
        // token has not resolved yet, so it carries no access_token.
        expect(socket.sendBuffer, isNotEmpty);
        expect(capturedMessages, isEmpty);

        // Once the connection is ready the token is resolved and the buffered
        // join is re-sent with the token patched into its payload.
        readyCompleter.complete();
        final joinFrame = await joinSent.future.timeout(
          const Duration(seconds: 5),
        );

        expect(tokenCallbackCalls, greaterThan(0));
        expect(socket.accessToken, token);
        expect((joinFrame[4] as Map)['access_token'], token);
        expect(joinFrame[1], isNotEmpty, reason: 'resent join has no ref');

        streamController.add(
          json.encode([
            joinFrame[0],
            joinFrame[1],
            joinFrame[2],
            'phx_reply',
            {'status': 'ok', 'response': <String, dynamic>{}},
          ]),
        );
        await subscribed.future.timeout(const Duration(seconds: 5));

        await socket.disconnect();
        await streamController.close();
      },
    );

    test(
      'fails the connect and keeps the buffer unsent when the access token '
      'provider throws',
      () async {
        final providerError = Exception('third-party auth provider is down');

        final streamController = StreamController<dynamic>.broadcast();
        final readyCompleter = Completer<void>();
        final capturedMessages = <String>[];

        final mockedChannel = MockIOWebSocketChannel();
        final mockedSink = MockWebSocketSink();
        when(() => mockedChannel.sink).thenReturn(mockedSink);
        when(
          () => mockedChannel.ready,
        ).thenAnswer((_) => readyCompleter.future);
        when(
          () => mockedChannel.stream,
        ).thenAnswer((_) => streamController.stream);
        when(
          () => mockedSink.close(any(), any()),
        ).thenAnswer((_) => Future.value());
        when(() => mockedSink.close()).thenAnswer((_) => Future.value());
        when(() => mockedSink.add(any())).thenAnswer((invocation) {
          capturedMessages.add(invocation.positionalArguments.first as String);
        });

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => mockedChannel,
          reconnectAfter: (tries) => const Duration(minutes: 5),
          customAccessToken: () async => throw providerError,
        );

        final socketErrors = <Object>[];
        socket.onStatusChange.listen((_) {}, onError: socketErrors.add);

        final channel = socket.channel('realtime:test');
        final channelError = Completer<RealtimeSubscribeStatusChange>();
        channel.onStatusChange
            .where(
              (change) => change.status == RealtimeSubscribeStatus.channelError,
            )
            .listen((change) {
              if (!channelError.isCompleted) {
                channelError.complete(change);
              }
            });
        channel.subscribe();

        // The join is buffered while the socket is still connecting.
        expect(socket.sendBuffer, isNotEmpty);

        readyCompleter.complete();
        final change = await channelError.future.timeout(
          const Duration(seconds: 5),
        );
        // Let the socket status stream deliver the error as well.
        await Future<void>.delayed(Duration.zero);

        expect(change.error, providerError);
        expect(socketErrors, contains(providerError));
        // The buffered join was never flushed with the wrong identity and the
        // connection was closed so a reconnect retries the provider.
        expect(capturedMessages, isEmpty);
        expect(socket.sendBuffer, isNotEmpty);
        verify(
          () => mockedSink.close(
            RealtimeConstants.webSocketCloseNormal,
            'access token resolution failed',
          ),
        ).called(1);

        await socket.disconnect();
        await streamController.close();
      },
    );

    test(
      'retries a failed access token provider on reconnect and only ever '
      'joins with the resolved token',
      () async {
        final token = generateJwt();
        var tokenCallbackCalls = 0;

        final capturedMessages = <String>[];
        final joinSent = Completer<Map<dynamic, dynamic>>();

        WebSocketChannel makeConnection() {
          final mockedChannel = MockIOWebSocketChannel();
          final mockedSink = MockWebSocketSink();
          final controller = StreamController<dynamic>.broadcast();
          when(() => mockedChannel.sink).thenReturn(mockedSink);
          when(() => mockedChannel.ready).thenAnswer((_) => Future.value());
          when(
            () => mockedChannel.stream,
          ).thenAnswer((_) => controller.stream);
          when(() => mockedSink.close()).thenAnswer((_) async {
            await controller.close();
          });
          when(() => mockedSink.close(any(), any())).thenAnswer((_) async {
            await controller.close();
          });
          when(() => mockedSink.add(any())).thenAnswer((invocation) {
            final raw = invocation.positionalArguments.first as String;
            capturedMessages.add(raw);
            final frame = json.decode(raw) as List;
            if (frame[3] == ChannelEvent.join.eventName() &&
                !joinSent.isCompleted) {
              joinSent.complete(frame[4] as Map);
            }
          });
          return mockedChannel;
        }

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => makeConnection(),
          reconnectAfter: (tries) => const Duration(milliseconds: 10),
          customAccessToken: () async {
            tokenCallbackCalls++;
            if (tokenCallbackCalls == 1) {
              throw Exception('transient provider failure');
            }
            return token;
          },
        );

        final channel = socket.channel('realtime:test');
        channel.subscribe();

        final joinPayload = await joinSent.future.timeout(
          const Duration(seconds: 5),
        );

        expect(tokenCallbackCalls, 2);
        expect(socket.accessToken, token);
        expect(joinPayload['access_token'], token);

        // No frame was ever written without the resolved token: the buffered
        // join from the failed first connect was dropped, not flushed.
        for (final raw in capturedMessages) {
          final frame = json.decode(raw) as List;
          if (frame[3] == ChannelEvent.join.eventName()) {
            expect((frame[4] as Map)['access_token'], token);
          }
        }

        await socket.disconnect();
      },
    );

    test(
      'times out a provider that never completes on connect, then rejoins '
      'with the token resolved on reconnect',
      () async {
        final token = generateJwt();
        final hungToken = Completer<String?>();
        var tokenCallbackCalls = 0;

        final capturedMessages = <String>[];
        final joinSent = Completer<Map<dynamic, dynamic>>();

        WebSocketChannel makeConnection() {
          final mockedChannel = MockIOWebSocketChannel();
          final mockedSink = MockWebSocketSink();
          final controller = StreamController<dynamic>.broadcast();
          when(() => mockedChannel.sink).thenReturn(mockedSink);
          when(() => mockedChannel.ready).thenAnswer((_) => Future.value());
          when(
            () => mockedChannel.stream,
          ).thenAnswer((_) => controller.stream);
          when(() => mockedSink.close()).thenAnswer((_) async {
            await controller.close();
          });
          when(() => mockedSink.close(any(), any())).thenAnswer((_) async {
            await controller.close();
          });
          when(() => mockedSink.add(any())).thenAnswer((invocation) {
            final raw = invocation.positionalArguments.first as String;
            capturedMessages.add(raw);
            final frame = json.decode(raw) as List;
            if (frame[3] == ChannelEvent.join.eventName() &&
                !joinSent.isCompleted) {
              joinSent.complete(frame[4] as Map);
            }
          });
          return mockedChannel;
        }

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => makeConnection(),
          timeout: const Duration(milliseconds: 50),
          reconnectAfter: (tries) => const Duration(milliseconds: 10),
          customAccessToken: () => ++tokenCallbackCalls == 1
              ? hungToken.future
              : Future.value(token),
        );

        final socketErrors = <Object>[];
        socket.onStatusChange.listen((_) {}, onError: socketErrors.add);

        final channel = socket.channel('realtime:test');
        channel.subscribe();

        final joinPayload = await joinSent.future.timeout(
          const Duration(seconds: 5),
        );

        expect(socketErrors, [isA<TimeoutException>()]);
        expect(tokenCallbackCalls, 2);
        expect(joinPayload['access_token'], token);

        hungToken.complete(generateJwt(4102444800));
        await Future<void>.delayed(Duration.zero);
        expect(socket.accessToken, token);

        for (final raw in capturedMessages) {
          final frame = json.decode(raw) as List;
          if (frame[3] == ChannelEvent.join.eventName()) {
            expect((frame[4] as Map)['access_token'], token);
          }
        }

        await socket.disconnect();
      },
    );

    test(
      'keeps the connection and joins with a newer token when the connect '
      'resolution times out after it was set',
      () async {
        final explicitToken = generateJwt();
        final joinSent = Completer<Map<dynamic, dynamic>>();
        final streamController = StreamController<dynamic>.broadcast();

        final mockedChannel = MockIOWebSocketChannel();
        final mockedSink = MockWebSocketSink();
        when(() => mockedChannel.sink).thenReturn(mockedSink);
        when(() => mockedChannel.ready).thenAnswer((_) => Future.value());
        when(
          () => mockedChannel.stream,
        ).thenAnswer((_) => streamController.stream);
        when(
          () => mockedSink.close(any(), any()),
        ).thenAnswer((_) => Future.value());
        when(() => mockedSink.close()).thenAnswer((_) => Future.value());
        when(() => mockedSink.add(any())).thenAnswer((invocation) {
          final frame =
              json.decode(invocation.positionalArguments.first as String)
                  as List;
          if (frame[3] == ChannelEvent.join.eventName() &&
              !joinSent.isCompleted) {
            joinSent.complete(frame[4] as Map);
          }
        });

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => mockedChannel,
          timeout: const Duration(milliseconds: 50),
          reconnectAfter: (tries) => const Duration(minutes: 5),
          customAccessToken: () => Completer<String?>().future,
        );

        final socketErrors = <Object>[];
        socket.onStatusChange.listen((_) {}, onError: socketErrors.add);

        socket.channel('realtime:test').subscribe();
        await Future<void>.delayed(Duration.zero);
        expect(socket.connectionState, SocketState.open);

        await socket.setAccessToken(explicitToken);

        final joinPayload = await joinSent.future.timeout(
          const Duration(seconds: 5),
        );

        expect(joinPayload['access_token'], explicitToken);
        expect(socket.accessToken, explicitToken);
        expect(socketErrors, isEmpty);
        expect(socket.connectionState, SocketState.open);
        verifyNever(
          () => mockedSink.close(
            RealtimeConstants.webSocketCloseNormal,
            'access token resolution failed',
          ),
        );

        await socket.disconnect();
        await streamController.close();
      },
    );

    test(
      'ignores a token resolution that completes after a disconnect',
      () async {
        final tokenCompleter = Completer<String?>();
        final capturedMessages = <String>[];
        final streamController = StreamController<dynamic>.broadcast();

        final mockedChannel = MockIOWebSocketChannel();
        final mockedSink = MockWebSocketSink();
        when(() => mockedChannel.sink).thenReturn(mockedSink);
        when(() => mockedChannel.ready).thenAnswer((_) => Future.value());
        when(
          () => mockedChannel.stream,
        ).thenAnswer((_) => streamController.stream);
        when(
          () => mockedSink.close(any(), any()),
        ).thenAnswer((_) => Future.value());
        when(() => mockedSink.close()).thenAnswer((_) => Future.value());
        when(() => mockedSink.add(any())).thenAnswer((invocation) {
          capturedMessages.add(invocation.positionalArguments.first as String);
        });

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => mockedChannel,
          reconnectAfter: (tries) => const Duration(minutes: 5),
          customAccessToken: () => tokenCompleter.future,
        );

        final channel = socket.channel('realtime:test');
        channel.subscribe();

        // Let the connection open and the token resolution start.
        await Future<void>.delayed(Duration.zero);
        expect(socket.connectionState, SocketState.open);

        await socket.disconnect();
        tokenCompleter.complete(generateJwt());
        await Future<void>.delayed(Duration.zero);

        // The stale resolution did not overwrite the identity of the socket
        // and nothing was rejoined or flushed with it.
        expect(socket.accessToken, isNull);
        expect(capturedMessages, isEmpty);

        await streamController.close();
      },
    );

    test(
      'does not surface a provider error that completes after a disconnect',
      () async {
        final tokenCompleter = Completer<String?>();
        final capturedMessages = <String>[];
        final streamController = StreamController<dynamic>.broadcast();

        final mockedChannel = MockIOWebSocketChannel();
        final mockedSink = MockWebSocketSink();
        when(() => mockedChannel.sink).thenReturn(mockedSink);
        when(() => mockedChannel.ready).thenAnswer((_) => Future.value());
        when(
          () => mockedChannel.stream,
        ).thenAnswer((_) => streamController.stream);
        when(
          () => mockedSink.close(any(), any()),
        ).thenAnswer((_) => Future.value());
        when(() => mockedSink.close()).thenAnswer((_) => Future.value());
        when(() => mockedSink.add(any())).thenAnswer((invocation) {
          capturedMessages.add(invocation.positionalArguments.first as String);
        });

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => mockedChannel,
          reconnectAfter: (tries) => const Duration(minutes: 5),
          customAccessToken: () => tokenCompleter.future,
        );

        final socketErrors = <Object>[];
        socket.onStatusChange.listen((_) {}, onError: socketErrors.add);

        final channel = socket.channel('realtime:test');
        final channelErrors = <RealtimeSubscribeStatusChange>[];
        channel.onStatusChange
            .where(
              (change) => change.status == RealtimeSubscribeStatus.channelError,
            )
            .listen(channelErrors.add);
        channel.subscribe();

        // Let the connection open and the token resolution start.
        await Future<void>.delayed(Duration.zero);
        expect(socket.connectionState, SocketState.open);

        await socket.disconnect();
        tokenCompleter.completeError(
          Exception('provider failed late'),
          StackTrace.current,
        );
        await Future<void>.delayed(Duration.zero);

        // The stale error is not surfaced for a user-initiated disconnect and
        // the failure close is never issued.
        expect(channelErrors, isEmpty);
        expect(socketErrors, isEmpty);
        expect(capturedMessages, isEmpty);
        verifyNever(
          () => mockedSink.close(
            RealtimeConstants.webSocketCloseNormal,
            'access token resolution failed',
          ),
        );

        await streamController.close();
      },
    );

    test(
      'ignores a stale token resolution once a newer connection owns the '
      'socket',
      () async {
        final staleToken = generateJwt(4102444800);
        final freshToken = generateJwt(4102448400);
        var tokenCallbackCalls = 0;
        final staleCompleter = Completer<String?>();

        final capturedMessages = <String>[];
        final joinSent = Completer<Map<dynamic, dynamic>>();
        final controllers = <StreamController<dynamic>>[];

        WebSocketChannel makeConnection() {
          final mockedChannel = MockIOWebSocketChannel();
          final mockedSink = MockWebSocketSink();
          final controller = StreamController<dynamic>.broadcast();
          controllers.add(controller);
          when(() => mockedChannel.sink).thenReturn(mockedSink);
          when(() => mockedChannel.ready).thenAnswer((_) => Future.value());
          when(
            () => mockedChannel.stream,
          ).thenAnswer((_) => controller.stream);
          when(() => mockedSink.close()).thenAnswer((_) async {
            await controller.close();
          });
          when(() => mockedSink.close(any(), any())).thenAnswer((_) async {
            await controller.close();
          });
          when(() => mockedSink.add(any())).thenAnswer((invocation) {
            final raw = invocation.positionalArguments.first as String;
            capturedMessages.add(raw);
            final frame = json.decode(raw) as List;
            if (frame[3] == ChannelEvent.join.eventName() &&
                !joinSent.isCompleted) {
              joinSent.complete(frame[4] as Map);
            }
          });
          return mockedChannel;
        }

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => makeConnection(),
          reconnectAfter: (tries) => const Duration(milliseconds: 10),
          customAccessToken: () {
            tokenCallbackCalls++;
            if (tokenCallbackCalls == 1) {
              return staleCompleter.future;
            }
            return Future.value(freshToken);
          },
        );

        final channel = socket.channel('realtime:test');
        channel.subscribe();

        // Let the first connection open; its token resolution stays pending.
        await Future<void>.delayed(Duration.zero);
        expect(socket.connectionState, SocketState.open);
        expect(tokenCallbackCalls, 1);

        // Drop the first connection so the client reconnects and resolves the
        // fresh token on the replacement connection.
        await controllers.first.close();
        final joinPayload = await joinSent.future.timeout(
          const Duration(seconds: 5),
        );
        expect(joinPayload['access_token'], freshToken);

        // The stale resolution completing now must not overwrite the identity
        // of the replacement connection.
        staleCompleter.complete(staleToken);
        await Future<void>.delayed(Duration.zero);

        expect(socket.accessToken, freshToken);
        for (final raw in capturedMessages) {
          final frame = json.decode(raw) as List;
          if (frame[3] == ChannelEvent.join.eventName()) {
            expect((frame[4] as Map)['access_token'], freshToken);
          }
        }

        await socket.disconnect();
      },
    );

    test(
      'restarts the reconnect backoff at every open while the access token '
      'provider keeps failing',
      () async {
        final triesSeen = <int>[];

        WebSocketChannel makeConnection() {
          final mockedChannel = MockIOWebSocketChannel();
          final mockedSink = MockWebSocketSink();
          final controller = StreamController<dynamic>.broadcast();
          when(() => mockedChannel.sink).thenReturn(mockedSink);
          when(() => mockedChannel.ready).thenAnswer((_) => Future.value());
          when(
            () => mockedChannel.stream,
          ).thenAnswer((_) => controller.stream);
          when(() => mockedSink.close()).thenAnswer((_) async {
            await controller.close();
          });
          when(() => mockedSink.close(any(), any())).thenAnswer((_) async {
            await controller.close();
          });
          return mockedChannel;
        }

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => makeConnection(),
          reconnectAfter: (tries) {
            triesSeen.add(tries);
            return const Duration(milliseconds: 10);
          },
          customAccessToken: () async {
            throw Exception('provider is persistently down');
          },
        );
        socket.onStatusChange.listen((_) {}, onError: (_) {});

        unawaited(socket.connect());

        // Each socket opens before its resolution fails, and the attempt
        // count resets on open, so every reconnect is attempt 1.
        final deadline = DateTime.now().add(const Duration(seconds: 5));
        while (triesSeen.length < 3 && DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }

        expect(triesSeen.length, greaterThanOrEqualTo(3));
        expect(triesSeen.sublist(0, 3), [1, 1, 1]);

        await socket.disconnect();
      },
    );
  });

  group('sendHeartbeat', () {
    IOWebSocketChannel mockedSocketChannel;
    late RealtimeClient mockedSocket;
    late WebSocketSink mockedSink;
    final data = json.encode([null, '1', 'phoenix', 'heartbeat', {}]);

    setUp(() {
      mockedSocketChannel = MockIOWebSocketChannel();
      mockedSocket = RealtimeClient(
        socketEndpoint,
        transport: (url, headers) {
          return mockedSocketChannel;
        },
      );
      mockedSink = MockWebSocketSink();

      when(() => mockedSocketChannel.sink).thenReturn(mockedSink);
      when(() => mockedSink.close()).thenAnswer((_) => Future.value());
      when(() => mockedSocketChannel.ready).thenAnswer((_) => Future.value());
      when(
        () => mockedSocketChannel.stream,
      ).thenAnswer((_) => StreamController<dynamic>.broadcast().stream);
    });

    //! Unimplemented Test: closes socket when heartbeat is not ack'd within
    //! heartbeat window

    test('pushes heartbeat data when connected', () async {
      await mockedSocket.connect();

      await mockedSocket.sendHeartbeat();

      verify(() => mockedSink.add(captureAny(that: equals(data)))).called(1);
    });

    test('no ops when not connected', () async {
      await mockedSocket.sendHeartbeat();

      verifyNever(() => mockedSink.add(any()));
    });
  });

  group('connect/disconnect race condition', () {
    test(
      'connect does not crash if disconnect nullifies connection during await '
      'ready',
      () async {
        final readyCompleter = Completer<void>();
        final mockedSocketChannel = MockIOWebSocketChannel();
        final mockedSink = MockWebSocketSink();

        when(
          () => mockedSocketChannel.ready,
        ).thenAnswer((_) => readyCompleter.future);
        when(() => mockedSocketChannel.sink).thenReturn(mockedSink);
        when(
          () => mockedSink.close(any(), any()),
        ).thenAnswer((_) => Future.value());
        when(() => mockedSink.close()).thenAnswer((_) => Future.value());

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => mockedSocketChannel,
        );

        // Start connect — it will suspend at await ready
        final connectFuture = socket.connect();

        // Start disconnect (also suspends on ready since state is connecting)
        final disconnectFuture = socket.disconnect();

        // Now complete the ready future — both connect and disconnect can
        // proceed
        readyCompleter.complete();
        await disconnectFuture;
        await connectFuture;

        // Should NOT have transitioned to open because disconnect nullified
        // connection
        expect(socket.connectionState, isNot(SocketState.open));
        expect(socket.connection, isNull);
      },
    );

    test(
      'connect bails out when connectionState changes during await ready',
      () async {
        final readyCompleter = Completer<void>();
        final mockedSocketChannel = MockIOWebSocketChannel();
        final mockedSink = MockWebSocketSink();

        when(
          () => mockedSocketChannel.ready,
        ).thenAnswer((_) => readyCompleter.future);
        when(() => mockedSocketChannel.sink).thenReturn(mockedSink);
        when(
          () => mockedSink.close(any(), any()),
        ).thenAnswer((_) => Future.value());
        when(() => mockedSink.close()).thenAnswer((_) => Future.value());

        final socket = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) => mockedSocketChannel,
        );

        // Start connect
        final connectFuture = socket.connect();

        // Start disconnect — also awaits ready
        final disconnectFuture = socket.disconnect();

        // Complete ready — both proceed
        readyCompleter.complete();
        await disconnectFuture;
        await connectFuture;

        expect(socket.connectionState, isNot(SocketState.open));
      },
    );

    test('rapid connect-disconnect-connect cycle does not crash', () async {
      final readyCompleter1 = Completer<void>();
      final mockedSocketChannel1 = MockIOWebSocketChannel();
      final mockedSink1 = MockWebSocketSink();

      when(
        () => mockedSocketChannel1.ready,
      ).thenAnswer((_) => readyCompleter1.future);
      when(() => mockedSocketChannel1.sink).thenReturn(mockedSink1);
      when(
        () => mockedSink1.close(any(), any()),
      ).thenAnswer((_) => Future.value());
      when(() => mockedSink1.close()).thenAnswer((_) => Future.value());

      final readyCompleter2 = Completer<void>();
      final mockedSocketChannel2 = MockIOWebSocketChannel();
      final mockedSink2 = MockWebSocketSink();
      final streamController2 = StreamController<dynamic>.broadcast();

      when(
        () => mockedSocketChannel2.ready,
      ).thenAnswer((_) => readyCompleter2.future);
      when(() => mockedSocketChannel2.sink).thenReturn(mockedSink2);
      when(
        () => mockedSocketChannel2.stream,
      ).thenAnswer((_) => streamController2.stream);
      when(
        () => mockedSink2.close(any(), any()),
      ).thenAnswer((_) => Future.value());
      when(() => mockedSink2.close()).thenAnswer((_) => Future.value());

      var callCount = 0;
      final socket = RealtimeClient(
        socketEndpoint,
        transport: (url, headers) {
          callCount++;
          if (callCount == 1) return mockedSocketChannel1;
          return mockedSocketChannel2;
        },
      );

      // First connect — suspends at await ready
      final connectFuture1 = socket.connect();

      // Start disconnect (also suspends on ready)
      final disconnectFuture = socket.disconnect();

      // Complete the first ready — both proceed, connect bails out
      readyCompleter1.complete();
      await disconnectFuture;
      await connectFuture1;

      // Second connect with a fresh mock
      readyCompleter2.complete();
      await socket.connect();

      expect(socket.connectionState, SocketState.open);
      expect(socket.connection, mockedSocketChannel2);

      await socket.disconnect();
      await streamController2.close();
    });
  });
}

class _FormatCounter {
  int count = 0;

  @override
  String toString() {
    count++;
    return 'formatted';
  }
}

/// Enables finest logging for the rest of the test and collects the finest
/// records of the realtime logger.
List<String> _recordFinestLogs() {
  final previousLevel = Logger.root.level;
  addTearDown(() => Logger.root.level = previousLevel);
  Logger.root.level = Level.FINEST;
  final records = <String>[];
  final subscription = Logger.root.onRecord
      .where(
        (record) =>
            record.loggerName == 'supabase.realtime' &&
            record.level == Level.FINEST,
      )
      .map((record) => record.message)
      .listen(records.add);
  addTearDown(subscription.cancel);
  return records;
}

Matcher _isPayloadFreeRecord(String prefix) => allOf(
  startsWith(prefix),
  isNot(contains('<redacted>')),
  isNot(contains('formatted')),
  isNot(contains('secret')),
);

class _IterationCountingMap extends MapBase<String, Object?> {
  _IterationCountingMap(this._entries);

  final Map<String, Object?> _entries;
  int iterations = 0;

  @override
  Object? operator [](Object? key) => _entries[key];

  @override
  void operator []=(String key, Object? value) => _entries[key] = value;

  @override
  void clear() => _entries.clear();

  @override
  Iterable<String> get keys {
    iterations++;
    return _entries.keys;
  }

  @override
  Object? remove(Object? key) => _entries.remove(key);
}
