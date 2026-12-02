import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late MockRealtimeTransport realtime;
  late RealtimeChannel channel;
  late List<String> leaves;
  late List<int> syncedSizes;

  setUp(() async {
    realtime = MockRealtimeTransport();
    final client = RealtimeClient('ws://localhost:0', transport: realtime.call);
    addTearDown(client.disconnect);
    channel = client.channel('room');
    leaves = [];
    syncedSizes = [];
    channel.onPresenceLeave.listen((leave) {
      final names = leave.leftPresences.map((left) => left.payload['name']);
      leaves.add('${leave.key} $names');
    });
    channel.onPresenceSync.listen(
      (_) => syncedSizes.add(channel.presenceState().length),
    );
    final subscribed = channel.onStatusChange.firstWhere(
      (change) => change.status == RealtimeSubscribeStatus.subscribed,
    );
    channel.subscribe();
    await subscribed;
    realtime.emitPresenceState('room', {
      'u1': [
        {'name': 'a'},
      ],
      'u2': [
        {'name': 'b'},
        {'name': 'c'},
      ],
    });
    await pumpEventQueue();
    expect(syncedSizes, [2]);
  });

  test(
    'unsubscribing leaves every presence and syncs an empty state',
    () async {
      await channel.unsubscribe();
      await pumpEventQueue();

      expect(leaves, ['u1 (a)', 'u2 (b, c)']);
      expect(syncedSizes, [2, 0]);
      expect(channel.presenceState(), isEmpty);
    },
  );

  test('unsubscribing while disconnected clears the presence state', () async {
    await realtime.closeConnection();
    await pumpEventQueue();
    expect(channel.presenceState(), hasLength(2));

    await channel.unsubscribe();
    await pumpEventQueue();

    expect(leaves, ['u1 (a)', 'u2 (b, c)']);
    expect(syncedSizes, [2, 0]);
    expect(channel.presenceState(), isEmpty);
  });

  test('a close from the server keeps the presence state', () async {
    realtime.emit(
      RealtimeMessage(
        topic: 'realtime:room',
        event: 'phx_close',
        payload: const {},
      ),
    );
    await pumpEventQueue();

    expect(leaves, isEmpty);
    expect(syncedSizes, [2]);
    expect(channel.presenceState(), hasLength(2));
  });
}
