import 'dart:async';
import 'dart:convert';

import 'package:mocktail/mocktail.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_realtime/src/push.dart';
import 'package:test/test.dart';

import 'socket_test_stubs.dart';

void main() {
  late RealtimeClient client;
  late List<String> sentEvents;
  late List<List<dynamic>> sentFrames;

  setUp(() async {
    sentEvents = [];
    sentFrames = [];
    final mockedChannel = MockIOWebSocketChannel();
    final mockedSink = MockWebSocketSink();
    when(() => mockedChannel.sink).thenReturn(mockedSink);
    when(() => mockedChannel.ready).thenAnswer((_) => Future.value());
    when(
      () => mockedChannel.stream,
    ).thenAnswer((_) => StreamController<dynamic>.broadcast().stream);
    when(() => mockedSink.add(any())).thenAnswer((invocation) {
      final frame = jsonDecode(invocation.positionalArguments.first as String);
      sentFrames.add(frame as List);
      sentEvents.add(frame[3] as String);
    });
    when(() => mockedSink.close()).thenAnswer((_) => Future.value());
    when(
      () => mockedSink.close(any(), any()),
    ).thenAnswer((_) => Future.value());

    client = RealtimeClient(
      'wss://localhost:0/',
      transport: (url, headers) => mockedChannel,
    );
    await client.connect();
  });

  tearDown(() async {
    await client.removeAllChannels();
    await client.disconnect();
  });

  Future<RealtimeChannel> joinedChannel() async {
    final channel = client.channel('topic').subscribe();
    channel.joinPush.trigger(PushStatus.ok, {});
    await pumpEventQueue();
    expect(channel.isJoined, isTrue);
    return channel;
  }

  test('a rejoin keeps the channel on the client', () async {
    final channel = await joinedChannel();

    channel.rejoin();
    await pumpEventQueue();

    expect(client.channels, [channel]);
    expect(channel.isJoining, isTrue);
    expect(sentEvents, ['phx_join', 'phx_join']);
  });

  test('asking for a joined topic again keeps the joined channel', () async {
    final channel = await joinedChannel();
    final statuses = <RealtimeSubscribeStatus>[];
    channel.onStatusChange.listen((change) => statuses.add(change.status));

    expect(client.channel('topic'), same(channel));
    await pumpEventQueue();

    expect(channel.isJoined, isTrue);
    expect(statuses, isEmpty);
    expect(sentEvents, ['phx_join']);
  });

  test('adding a presence listener to a joined channel without presence '
      'throws and does not rejoin', () async {
    final channel = await joinedChannel();

    expect(() => channel.onPresenceSync, throwsStateError);
    await pumpEventQueue();

    expect(channel.isJoined, isTrue);
    expect(sentEvents, ['phx_join']);
  });

  test('a successful track lets presence listeners be added', () async {
    final channel = await joinedChannel();

    final tracked = channel.track({'online': true});
    await pumpEventQueue();
    final trackFrame = sentFrames.last;
    expect(trackFrame[3], 'presence');
    channel.trigger('phx_reply', {
      'status': 'ok',
      'response': <String, dynamic>{},
    }, trackFrame[1] as String);
    expect(await tracked, ChannelResponse.ok);

    expect(() => channel.onPresenceSync, returnsNormally);
    await pumpEventQueue();
    expect(sentEvents, ['phx_join', 'presence']);
  });

  test('a rejoin after a track keeps presence off', () async {
    final channel = await joinedChannel();

    final tracked = channel.track({'online': true});
    await pumpEventQueue();
    channel.trigger('phx_reply', {
      'status': 'ok',
      'response': <String, dynamic>{},
    }, sentFrames.last[1] as String);
    expect(await tracked, ChannelResponse.ok);
    channel.onPresenceSync.listen((_) {});

    channel.rejoin();
    await pumpEventQueue();

    final rejoinFrame = sentFrames.last;
    expect(rejoinFrame[3], 'phx_join');
    final payload = rejoinFrame[4] as Map<String, dynamic>;
    expect(payload['config']['presence']['enabled'], isFalse);
    expect(() => channel.onPresenceJoin, throwsStateError);
  });

  test('a failed track keeps presence listeners rejected', () async {
    final channel = await joinedChannel();

    final tracked = channel.track({'online': true});
    await pumpEventQueue();
    channel.trigger('phx_reply', {
      'status': 'error',
      'response': <String, dynamic>{},
    }, sentFrames.last[1] as String);
    expect(await tracked, ChannelResponse.error);

    expect(() => channel.onPresenceSync, throwsStateError);
  });

  final presenceCalls =
      <String, Future<ChannelResponse> Function(RealtimeChannel)>{
        'track': (channel) => channel.track({'online': true}),
        'untrack': (channel) => channel.untrack(),
      };

  for (final MapEntry(key: name, value: call) in presenceCalls.entries) {
    for (final event in ['phx_close', 'phx_error']) {
      test('a $name waiting for its reply fails at once on a $event', () async {
        final channel = await joinedChannel();
        ChannelResponse? response;
        unawaited(call(channel).then((result) => response = result));
        await pumpEventQueue();

        final joinRef = channel.joinRef;
        channel.trigger(event, <String, dynamic>{}, joinRef);
        await pumpEventQueue();

        expect(response, ChannelResponse.error);
      });
    }

    test('a $name waiting for its reply fails at once on a channel error '
        'the client raises', () async {
      final channel = await joinedChannel();
      ChannelResponse? response;
      unawaited(call(channel).then((result) => response = result));
      await pumpEventQueue();

      channel.trigger('phx_error', 'socket closed');
      await pumpEventQueue();

      expect(response, ChannelResponse.error);
    });

    test(
      'a $name waiting for its reply fails at once on a disconnect',
      () async {
        final channel = await joinedChannel();
        ChannelResponse? response;
        unawaited(call(channel).then((result) => response = result));
        await pumpEventQueue();

        await client.disconnect();
        await pumpEventQueue();

        expect(response, ChannelResponse.error);
      },
    );
  }

  test('a track reply that arrives after a rejoin keeps presence listeners '
      'rejected', () async {
    final channel = await joinedChannel();
    final tracked = channel.track({'online': true});
    await pumpEventQueue();
    final trackRef = sentFrames.last[1] as String;

    channel.rejoin();
    channel.joinPush.trigger(PushStatus.ok, {});
    await pumpEventQueue();
    channel.trigger('phx_reply', {
      'status': 'ok',
      'response': <String, dynamic>{},
    }, trackRef);
    expect(await tracked, ChannelResponse.ok);

    expect(() => channel.onPresenceSync, throwsStateError);
  });

  test('a rejoin after a track turns presence off again', () async {
    final channel = await joinedChannel();
    final tracked = channel.track({'online': true});
    await pumpEventQueue();
    channel.trigger('phx_reply', {
      'status': 'ok',
      'response': <String, dynamic>{},
    }, sentFrames.last[1] as String);
    await tracked;

    channel.rejoin();
    channel.joinPush.trigger(PushStatus.ok, {});
    await pumpEventQueue();

    expect(() => channel.onPresenceSync, throwsStateError);
  });

  test('the rejoin timer does not resend a join awaiting its reply', () async {
    final channel = client.channel('topic').subscribe();

    channel.rejoinUntilConnected();
    await pumpEventQueue();

    expect(client.channels, [channel]);
    expect(channel.isJoining, isTrue);
    expect(sentEvents, ['phx_join']);
  });

  test('the rejoin timer resends a join answered with an error', () async {
    final channel = client.channel('topic').subscribe();
    channel.joinPush.trigger(PushStatus.error, {});

    channel.rejoinUntilConnected();
    await pumpEventQueue();

    expect(client.channels, [channel]);
    expect(channel.isJoining, isTrue);
    expect(sentEvents, ['phx_join', 'phx_join']);
  });
}
