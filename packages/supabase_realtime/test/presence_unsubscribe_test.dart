import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  test(
    'unsubscribing leaves every presence and syncs an empty state',
    () async {
      final realtime = MockRealtimeTransport();
      final client = RealtimeClient(
        'ws://localhost:0',
        transport: realtime.call,
      );
      addTearDown(client.disconnect);
      final channel = client.channel('room');
      final leaves = <String>[];
      final syncedSizes = <int>[];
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

      await channel.unsubscribe();
      await pumpEventQueue();

      expect(leaves, ['u1 (a)', 'u2 (b, c)']);
      expect(syncedSizes, [2, 0]);
      expect(channel.presenceState(), isEmpty);
    },
  );
}
