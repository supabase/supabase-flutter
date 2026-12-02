import 'dart:async';
import 'dart:convert';

import 'package:logging/logging.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:test/test.dart';

import 'socket_test_stubs.dart';

void main() {
  late RealtimeClient client;
  late int connections;
  late Future<void> Function() closeSink;

  setUp(() {
    connections = 0;
    closeSink = Future.value;
    client = RealtimeClient(
      'wss://localhost:0/',
      transport: (url, headers) {
        connections++;
        final channel = MockIOWebSocketChannel();
        final sink = MockWebSocketSink();
        when(() => channel.sink).thenReturn(sink);
        when(() => channel.ready).thenAnswer((_) => Future.value());
        when(
          () => channel.stream,
        ).thenAnswer((_) => StreamController<dynamic>.broadcast().stream);
        when(() => channel.closeCode).thenReturn(null);
        when(() => channel.closeReason).thenReturn(null);
        when(() => sink.add(any())).thenAnswer((_) {});
        when(() => sink.close()).thenAnswer((_) => closeSink());
        when(() => sink.close(any(), any())).thenAnswer((_) => closeSink());
        return channel;
      },
    );
  });

  test('disconnects and closes the event streams', () async {
    await client.connect();
    final streamsDone = Future.wait([
      expectLater(client.onStatusChange, emitsThrough(emitsDone)),
      expectLater(client.onMessage, emitsDone),
      expectLater(client.onHeartbeat, emitsDone),
    ]);

    await client.dispose();

    await streamsDone;
    expect(client.connectionState, SocketState.disconnected);
  });

  test('closes the event streams when closing the socket fails', () async {
    await client.connect();
    closeSink = () => Future.error(StateError('close failed'));
    final streamsDone = Future.wait([
      expectLater(client.onStatusChange, emitsThrough(emitsDone)),
      expectLater(client.onMessage, emitsDone),
      expectLater(client.onHeartbeat, emitsDone),
    ]);

    await expectLater(client.dispose(), throwsStateError);

    await streamsDone;
  });

  test('can be called more than once', () async {
    await client.connect();

    await client.dispose();
    await client.dispose();

    expect(client.connectionState, SocketState.disconnected);
  });

  test('does not connect again once disposed', () async {
    await client.dispose();

    await client.connect();

    expect(connections, 0);
    expect(client.connectionState, isNull);
  });

  test('drops a message that arrives after dispose', () async {
    final warnings = <LogRecord>[];
    final subscription = Logger('supabase.realtime').onRecord
        .where((record) => record.level >= Level.WARNING)
        .listen(warnings.add);
    addTearDown(subscription.cancel);
    await client.connect();
    await client.dispose();

    client.onConnectionMessage(
      jsonEncode([
        null,
        null,
        'realtime:room',
        'broadcast',
        <String, dynamic>{},
      ]),
    );
    await pumpEventQueue();

    expect(warnings, isEmpty);
  });
}
