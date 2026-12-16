@Tags(['integration'])
library;

import 'dart:async';

import 'package:postgres/postgres.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:test/test.dart';

import 'utils/realtime_proxy.dart';
import 'utils/realtime_test_utils.dart';

/// Integration tests for how the client recovers from dropped and stalled
/// connections and changing access tokens, against the Realtime server of the
/// local stack.
void main() {
  setUpAll(waitForRealtimeServer);

  group('connection recovery', () {
    late RealtimeProxy proxy;
    late RealtimeClient sender;

    setUp(() async {
      proxy = await RealtimeProxy.start();
      sender = createRealtimeClient();
    });

    tearDown(() async {
      await sender.removeAllChannels();
      await sender.disconnect();
      await proxy.close();
    });

    test('rejoins its channels after the socket drops', () async {
      const topic = 'recovery-drop';
      final client = createRealtimeClient(endpoint: proxy.realtimeUrl);
      addTearDown(() => _dispose(client));
      final statuses = <RealtimeConnectionStatus>[];
      client.onStatusChange.listen(
        (change) => statuses.add(change.status),
        onError: (Object _) {},
      );
      final channel = client.channel(topic);
      final received = _firstBroadcast(channel, 'after-drop');
      await subscribeChannel(channel);
      final senderChannel = sender.channel(topic);
      await subscribeChannel(senderChannel);

      final rejoined = _nextSubscribed(channel);
      proxy.dropConnections();
      await rejoined;
      await senderChannel.sendBroadcastMessage(
        event: 'after-drop',
        payload: {'value': 1},
      );

      final message = await received.timeout(const Duration(seconds: 15));
      expect(message.payload, const JsonBroadcastPayload({'value': 1}));
      expect(statuses, [
        RealtimeConnectionStatus.open,
        RealtimeConnectionStatus.closed,
        RealtimeConnectionStatus.open,
      ]);
      expect(proxy.connectionCount, 2);
    });

    test('reconnects and rejoins after a heartbeat timeout', () async {
      const topic = 'recovery-heartbeat';
      final client = RealtimeClient(
        proxy.realtimeUrl,
        parameters: {'apikey': generateRealtimeToken()},
        heartbeatInterval: const Duration(seconds: 1),
      );
      addTearDown(() => _dispose(client));
      final channel = client.channel(topic);
      final received = _firstBroadcast(channel, 'after-timeout');
      await subscribeChannel(channel);
      final senderChannel = sender.channel(topic);
      await subscribeChannel(senderChannel);

      proxy.stallConnections();
      final timedOut = client.onHeartbeat.firstWhere(
        (status) => status == RealtimeHeartbeatStatus.timeout,
      );
      final rejoined = _nextSubscribed(channel);
      await timedOut.timeout(const Duration(seconds: 10));
      await rejoined;
      await senderChannel.sendBroadcastMessage(
        event: 'after-timeout',
        payload: {'value': 1},
      );

      final message = await received.timeout(const Duration(seconds: 15));
      expect(message.payload, const JsonBroadcastPayload({'value': 1}));
      expect(proxy.connectionCount, greaterThanOrEqualTo(2));
    });
  });

  group('private channel access tokens', () {
    const topicPrefix = 'access-token-';
    late Connection database;
    var topicCount = 0;

    String uniqueTopic() =>
        '$topicPrefix${DateTime.now().microsecondsSinceEpoch}-${topicCount++}';

    setUpAll(() async {
      database = await openPostgresConnection();
      await _dropPolicies(database);
      await database.execute('''
        create policy access_token_test_read on realtime.messages
          for select to authenticated
          using (realtime.topic() like '$topicPrefix%')''');
      await database.execute('''
        create policy access_token_test_write on realtime.messages
          for insert to authenticated
          with check (realtime.topic() like '$topicPrefix%')''');
    });

    tearDownAll(() async {
      await _dropPolicies(database);
      await database.close();
    });

    test('subscribes once setAccessToken grants a denied join', () async {
      final client = createRealtimeClient();
      addTearDown(() => _dispose(client));
      final channel = client.channel(
        uniqueTopic(),
        const RealtimeChannelConfig(private: true),
      );
      final denied = channel.onStatusChange.firstWhere(
        (change) => change.status == RealtimeSubscribeStatus.channelError,
      );
      final subscribed = channel.onStatusChange.firstWhere(
        (change) => change.status == RealtimeSubscribeStatus.subscribed,
      );
      channel.subscribe();
      await denied.timeout(const Duration(seconds: 15));

      await client.setAccessToken(generateRealtimeToken(role: 'authenticated'));

      await subscribed.timeout(const Duration(seconds: 15));
      expect(channel.isJoined, isTrue);
    });

    test('stays joined past the expiry of a refreshed token', () async {
      const lifetime = Duration(seconds: 4);
      final client = createRealtimeClient();
      addTearDown(() => _dispose(client));
      await client.setAccessToken(
        generateRealtimeToken(role: 'authenticated', expiresIn: lifetime),
      );
      final channel = client.channel(
        uniqueTopic(),
        const RealtimeChannelConfig(private: true, self: true, ack: true),
      );
      final changes = <RealtimeSubscribeStatusChange>[];
      channel.onStatusChange.listen(changes.add);
      final received = channel.onBroadcast(event: 'tick').first;
      await subscribeChannel(channel);

      await client.setAccessToken(generateRealtimeToken(role: 'authenticated'));
      await Future<void>.delayed(lifetime + const Duration(seconds: 2));
      final status = await channel.sendBroadcastMessage(
        event: 'tick',
        payload: {'value': 1},
      );

      expect(status, ChannelResponse.ok);
      final message = await received.timeout(const Duration(seconds: 15));
      expect(message.payload, const JsonBroadcastPayload({'value': 1}));
      expect(changes.map((change) => change.status), [
        RealtimeSubscribeStatus.subscribed,
      ]);
    });

    test(
      'rejoins with the token the heartbeat refreshes after an expired one',
      () async {
        var tokenRequests = 0;
        final client = RealtimeClient(
          localStackRealtimeUrl,
          parameters: {'apikey': generateRealtimeToken()},
          heartbeatInterval: const Duration(seconds: 5),
          customAccessToken: () async => generateRealtimeToken(
            role: 'authenticated',
            expiresIn: tokenRequests++ == 0
                ? const Duration(minutes: -1)
                : const Duration(hours: 1),
          ),
        );
        addTearDown(() => _dispose(client));
        final channel = client.channel(
          uniqueTopic(),
          const RealtimeChannelConfig(private: true),
        );
        final changes = <RealtimeSubscribeStatusChange>[];
        channel.onStatusChange.listen(changes.add);
        final subscribed = _nextSubscribed(channel);

        channel.subscribe();
        await subscribed;

        expect(changes.last.status, RealtimeSubscribeStatus.subscribed);
        expect(
          changes.first,
          isA<RealtimeSubscribeStatusChange>()
              .having(
                (change) => change.status,
                'status',
                RealtimeSubscribeStatus.channelError,
              )
              .having(
                (change) => change.error,
                'error',
                isA<RealtimeException>().having(
                  (error) => error.errorCode,
                  'errorCode',
                  'InvalidJWTToken',
                ),
              ),
        );
        expect(tokenRequests, greaterThanOrEqualTo(2));
      },
    );
  });

  group('presence', () {
    test('syncs the state of three clients', () async {
      const topic = 'presence-three-clients';
      const keys = ['user-a', 'user-b', 'user-c'];
      final clients = [for (final _ in keys) createRealtimeClient()];
      for (final client in clients) {
        addTearDown(() => _dispose(client));
      }
      final channels = [
        for (final (index, key) in keys.indexed)
          clients[index].channel(
            topic,
            RealtimeChannelConfig(presenceKey: key),
          ),
      ];
      final leaves = [<String>[], <String>[]];
      for (final (index, channel) in channels.take(2).indexed) {
        channel.onPresenceLeave.listen(
          (payload) => leaves[index].add(payload.key),
        );
      }

      for (final (index, channel) in channels.indexed) {
        await subscribeChannel(channel);
        await channel.track({'name': keys[index]});
      }

      Set<String> presentKeys(RealtimeChannel channel) => {
        for (final state in channel.presenceState()) state.key,
      };
      for (final channel in channels) {
        await waitUntil(() => presentKeys(channel).length == keys.length);
        expect(presentKeys(channel), keys.toSet());
      }

      await channels.last.untrack();

      for (final (index, channel) in channels.take(2).indexed) {
        await waitUntil(() => leaves[index].contains('user-c'));
        expect(presentKeys(channel), {'user-a', 'user-b'});
      }
    });
  });
}

Future<void> _dispose(RealtimeClient client) async {
  await client.removeAllChannels();
  await client.disconnect();
}

Future<void> _dropPolicies(Connection database) async {
  await database.execute(
    'drop policy if exists access_token_test_read on realtime.messages',
  );
  await database.execute(
    'drop policy if exists access_token_test_write on realtime.messages',
  );
}

/// Completes with the first broadcast of [event] on [channel].
Future<BroadcastMessage> _firstBroadcast(
  RealtimeChannel channel,
  String event,
) {
  final message = channel.onBroadcast(event: event).first;
  message.ignore();
  return message;
}

/// Completes when [channel] next reports that it subscribed.
Future<void> _nextSubscribed(RealtimeChannel channel) {
  return channel.onStatusChange
      .firstWhere(
        (change) => change.status == RealtimeSubscribeStatus.subscribed,
      )
      .timeout(const Duration(seconds: 30));
}
