import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late MockRealtimeTransport realtime;
  late RealtimeChannel channel;
  late List<String> joins;
  late List<String> leaves;

  String names(List<Presence> presences) =>
      presences.map((presence) => presence.payload['name']).join(',');

  Map<String, dynamic> metas(List<Map<String, dynamic>> metas) => {
    'metas': metas,
  };

  void emit(String event, Map<String, dynamic> payload, {String? joinRef}) =>
      realtime.emit(
        RealtimeMessage(
          topic: 'realtime:room',
          event: event,
          payload: payload,
          joinRef: joinRef,
        ),
      );

  setUp(() async {
    realtime = MockRealtimeTransport();
    final client = RealtimeClient('ws://localhost:0', transport: realtime.call);
    addTearDown(client.disconnect);
    channel = client.channel('room');
    joins = [];
    leaves = [];
    channel.onPresenceJoin.listen(
      (join) => joins.add('${join.key} ${names(join.newPresences)}'),
    );
    channel.onPresenceLeave.listen(
      (leave) => leaves.add('${leave.key} ${names(leave.leftPresences)}'),
    );
    final subscribed = channel.onStatusChange.firstWhere(
      (change) => change.status == RealtimeSubscribeStatus.subscribed,
    );
    channel.subscribe();
    await subscribed;
  });

  test('a diff buffered before the state is not reported again', () async {
    emit('presence_diff', {
      'joins': {
        'u1': metas([
          {'phx_ref': '1', 'name': 'a'},
        ]),
      },
      'leaves': {
        'u2': metas([
          {'phx_ref': '2'},
        ]),
      },
    });
    emit('presence_state', {
      'u1': metas([
        {'phx_ref': '1', 'name': 'a'},
      ]),
    });
    await pumpEventQueue();

    expect(joins, ['u1 a']);
    expect(leaves, isEmpty);
  });

  group('after the state', () {
    setUp(() async {
      emit('presence_state', {
        'u1': metas([
          {'phx_ref': '1', 'name': 'a'},
          {'phx_ref': '2', 'name': 'b'},
        ]),
      });
      await pumpEventQueue();
      joins.clear();
    });

    test('a diff reports only the joins the state did not hold', () async {
      emit('presence_diff', {
        'joins': {
          'u1': metas([
            {'phx_ref': '1', 'name': 'a'},
            {'phx_ref': '3', 'name': 'c'},
          ]),
        },
        'leaves': <String, dynamic>{},
      });
      await pumpEventQueue();

      expect(joins, ['u1 c']);
      expect(channel.presenceState().single.presences, hasLength(3));
    });

    test('a diff reports no leave for a presence not held', () async {
      emit('presence_diff', {
        'joins': <String, dynamic>{},
        'leaves': {
          'u1': metas([
            {'phx_ref': '9', 'name': 'z'},
          ]),
        },
      });
      await pumpEventQueue();

      expect(leaves, isEmpty);
      expect(channel.presenceState().single.presences, hasLength(2));
    });

    test('a leave carries the payload the state held', () async {
      emit('presence_diff', {
        'joins': <String, dynamic>{},
        'leaves': {
          'u1': metas([
            {'phx_ref': '1'},
          ]),
        },
      });
      await pumpEventQueue();

      expect(leaves, ['u1 a']);
      expect(channel.presenceState().single.presences, hasLength(1));
    });
  });

  group('a message from an earlier join', () {
    test('a state is not applied or reported', () async {
      emit('presence_state', {
        'u1': metas([
          {'phx_ref': '1', 'name': 'a'},
        ]),
      }, joinRef: 'abandoned');
      await pumpEventQueue();

      expect(joins, isEmpty);
      expect(channel.presenceState(), isEmpty);

      emit('presence_state', {
        'u2': metas([
          {'phx_ref': '2', 'name': 'b'},
        ]),
      }, joinRef: channel.joinRef);
      await pumpEventQueue();

      expect(joins, ['u2 b']);
      expect(leaves, isEmpty);
    });

    test('a diff is not applied or reported', () async {
      emit('presence_state', {
        'u1': metas([
          {'phx_ref': '1', 'name': 'a'},
        ]),
      }, joinRef: channel.joinRef);
      await pumpEventQueue();
      joins.clear();

      emit('presence_diff', {
        'joins': {
          'u2': metas([
            {'phx_ref': '2', 'name': 'b'},
          ]),
        },
        'leaves': {
          'u1': metas([
            {'phx_ref': '1'},
          ]),
        },
      }, joinRef: 'abandoned');
      await pumpEventQueue();

      expect(joins, isEmpty);
      expect(leaves, isEmpty);
      expect(channel.presenceState().single.key, 'u1');
    });
  });
}
