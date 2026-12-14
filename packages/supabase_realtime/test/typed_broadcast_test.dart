import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_realtime/src/serializer.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

final class Cursor {
  const Cursor(this.x);

  factory Cursor.fromJson(Map<String, dynamic> json) =>
      Cursor(json['x'] as int);

  final int x;

  Map<String, dynamic> toJson() => {'x': x};

  @override
  bool operator ==(Object other) => other is Cursor && other.x == x;

  @override
  int get hashCode => x.hashCode;
}

final cursorEvent = BroadcastEvent<Cursor>(
  'cursor',
  fromJson: Cursor.fromJson,
  toJson: (cursor) => cursor.toJson(),
);

void main() {
  late MockRealtimeTransport realtime;
  late RealtimeClient client;
  late RealtimeChannel channel;

  setUp(() async {
    realtime = MockRealtimeTransport();
    client = RealtimeClient(
      'ws://localhost:54321/realtime/v1',
      transport: realtime.call,
    );
    addTearDown(client.disconnect);
    channel = client.channel('room');
    final subscribed = channel.onStatusChange.firstWhere(
      (change) => change.status == RealtimeSubscribeStatus.subscribed,
    );
    channel.subscribe();
    await subscribed;
  });

  void emitBroadcast(String event, Object payload, {Object? meta}) {
    realtime.emit(
      RealtimeMessage(
        topic: 'realtime:room',
        event: 'broadcast',
        payload: {
          'type': 'broadcast',
          'event': event,
          'payload': payload,
          'meta': ?meta,
        },
      ),
    );
  }

  test('decodes the payload of the event through fromJson', () async {
    final received = channel.onTypedBroadcast(cursorEvent).first;

    emitBroadcast('position', {'x': 2});
    emitBroadcast('cursor', {'x': 1}, meta: {'id': 'abc', 'replayed': true});

    expect(
      await received,
      const TypedBroadcastMessage(
        event: 'cursor',
        payload: Cursor(1),
        id: 'abc',
        isReplayed: true,
      ),
    );
  });

  test('a payload that does not decode arrives as an error event and the '
      'stream keeps going', () async {
    final payloads = <Cursor>[];
    final errors = <Object>[];
    final done = Completer<void>();
    channel.onTypedBroadcast(cursorEvent).listen(
      (message) {
        payloads.add(message.payload);
        if (payloads.length == 2) done.complete();
      },
      onError: errors.add,
    );

    emitBroadcast('cursor', {'x': 1});
    emitBroadcast('cursor', {'x': 'not a number'});
    emitBroadcast('cursor', [1, 2]);
    emitBroadcast('cursor', {'x': 2});
    await done.future;

    expect(payloads, const [Cursor(1), Cursor(2)]);
    expect(errors, [isA<TypeError>(), isA<FormatException>()]);
  });

  test('a binary payload arrives as a FormatException', () async {
    final received = channel.onTypedBroadcast(cursorEvent).first;
    final topic = utf8.encode('realtime:room');
    final event = utf8.encode('cursor');

    client.onConnectionMessage(
      Uint8List.fromList([
        Serializer.kindUserBroadcast,
        topic.length,
        event.length,
        0,
        Serializer.binaryEncoding,
        ...topic,
        ...event,
        1,
        2,
      ]),
    );

    await expectLater(received, throwsFormatException);
  });

  test('a payload sent with toJson is received as the same value', () async {
    final received = channel.onTypedBroadcast(cursorEvent).first;

    await channel.sendBroadcastMessage(
      event: cursorEvent.name,
      payload: cursorEvent.toJson(const Cursor(3)),
    );
    final sent = realtime.sent.lastWhere(
      (message) => message.event == 'broadcast',
    );
    realtime.emit(
      RealtimeMessage(
        topic: 'realtime:room',
        event: 'broadcast',
        payload: sent.payload,
      ),
    );

    expect((await received).payload, const Cursor(3));
  });
}
