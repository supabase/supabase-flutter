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
  late MockSupabaseHttpClient httpClient;
  late RealtimeClient client;
  late RealtimeChannel channel;
  late TypedBroadcast<Cursor> cursors;

  setUp(() async {
    realtime = MockRealtimeTransport();
    httpClient = MockSupabaseHttpClient();
    client = RealtimeClient(
      'ws://localhost:54321/realtime/v1',
      transport: realtime.call,
      httpClient: httpClient,
    );
    addTearDown(client.disconnect);
    channel = client.channel('room');
    cursors = channel.broadcast(cursorEvent);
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
    final received = cursors.stream().first;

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
    cursors.stream().listen(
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
    final received = cursors.stream().first;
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

  test('send broadcasts the payload under the event name', () async {
    final status = await cursors.send(const Cursor(3));

    expect(status, ChannelResponse.ok);
    expect(
      realtime.sent
          .lastWhere((message) => message.event == 'broadcast')
          .payload,
      {
        'type': 'broadcast',
        'event': 'cursor',
        'payload': {'x': 3},
      },
    );
  });

  test('a payload sent with send is received as the same value', () async {
    final received = cursors.stream().first;

    await cursors.send(const Cursor(3));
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

  test('httpSend posts the payload to the event', () async {
    const path = '/api/broadcast/room/events/cursor';
    httpClient.stub(null, method: HttpMethod.post, statusCode: 202);

    await cursors.httpSend(const Cursor(4));

    expect(httpClient.requestsTo(path).single.jsonBody, {'x': 4});
  });

  test('send fails like sendBroadcastMessage on a public channel', () async {
    await expectLater(
      () => cursors.send(
        const Cursor(5),
        persist: const BroadcastPersistence(),
      ),
      throwsA(isA<RealtimeException>()),
    );
  });

  test('a toJson that throws fails the returned future', () async {
    final failing = channel.broadcast(
      BroadcastEvent(
        'cursor',
        fromJson: Cursor.fromJson,
        toJson: (_) => throw const FormatException('cannot encode'),
      ),
    );

    await expectLater(
      failing.send(const Cursor(6)),
      throwsFormatException,
    );
    await expectLater(
      failing.httpSend(const Cursor(6)),
      throwsFormatException,
    );
  });
}
