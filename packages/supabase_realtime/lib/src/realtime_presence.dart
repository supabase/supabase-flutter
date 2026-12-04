import 'dart:collection';

import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart'
    show JsonFields, jsonObject;
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_realtime/src/types.dart';

/// A single shared state between users with Realtime Presence.
class Presence {
  const Presence({
    required this.presenceReference,
    required this.payload,
  });

  factory Presence.fromJson(Map<String, dynamic> map) {
    final ref = map.field<String?>('presence_ref');
    // Create a new map without presence_ref to avoid mutating the input
    final payload = Map<String, dynamic>.of(map)..remove('presence_ref');
    return Presence(
      presenceReference: ref ?? '',
      payload: payload,
    );
  }

  /// Reference to the presence object.
  final String presenceReference;

  /// The payload shared by users.
  final Map<String, dynamic> payload;

  /// Returns a copy of this presence whose [payload] shares no maps or lists
  /// with the original.
  ///
  /// The copies are typed like decoded JSON, so a nested `List<String>` comes
  /// back as a `List<dynamic>`.
  Presence deepClone() {
    return Presence(
      presenceReference: presenceReference,
      payload: _deepCopy(payload) as Map<String, dynamic>,
    );
  }

  static Object? _deepCopy(Object? value) => switch (value) {
    final Map<String, dynamic> map => <String, dynamic>{
      for (final entry in map.entries) entry.key: _deepCopy(entry.value),
    },
    final Map<dynamic, dynamic> map => {
      for (final entry in map.entries) entry.key: _deepCopy(entry.value),
    },
    final List<dynamic> list => [for (final item in list) _deepCopy(item)],
    _ => value,
  };

  @override
  String toString() =>
      'Presence(presenceReference: $presenceReference, payload: $payload)';
}

@internal
typedef PresenceChooser<T> = T Function(String key, dynamic presence);

@internal
typedef PresenceOnJoinCallback =
    void Function(String? key, dynamic currentPresences, dynamic newPresences);

@internal
typedef PresenceOnLeaveCallback =
    void Function(String? key, dynamic currentPresences, dynamic newPresences);

@internal
class PresenceOptions {
  const PresenceOptions({required this.events});
  final PresenceEvents events;
}

@internal
class PresenceEvents {
  const PresenceEvents({required this.state, required this.diff});
  final String state;
  final String diff;
}

/// Internal bookkeeping for the presence state of a [RealtimeChannel].
///
/// Not part of the public API: the [onJoin], [onLeave], and [onSync] setters
/// hold a single callback slot each, and the [RealtimePresence] constructor
/// installs the forwarders that feed the channel presence streams through
/// them, so replacing a callback silently disables those streams.
///
/// To observe presence, listen to [RealtimeChannel.onPresenceSync],
/// [RealtimeChannel.onPresenceJoin], and [RealtimeChannel.onPresenceLeave],
/// and read the current state with [RealtimeChannel.presenceState].
@internal
class RealtimePresence {
  RealtimePresence(this.channel, [PresenceOptions? options]) {
    final events =
        options?.events ??
        PresenceEvents(state: 'presence_state', diff: 'presence_diff');

    channel.onEvents(events.state, const ChannelFilter(), (newState, _) {
      final onJoin = _caller['onJoin'];
      final onLeave = _caller['onLeave'];
      final onSync = _caller['onSync'];

      _joinRef = channel.joinRef;

      // The state and its buffered diffs are one change, reported once.
      var nextState = RealtimePresence.syncState(
        _state,
        jsonObject(newState, description: 'the presence state'),
      );
      for (final diff in _pendingDiffs) {
        nextState = RealtimePresence.syncDiff(nextState, diff);
      }
      _report(_state, nextState, onJoin, onLeave);
      _state = nextState;

      _pendingDiffs = [];

      onSync();
    });

    channel.onEvents(events.diff, const ChannelFilter(), (diff, _) {
      final onJoin = _caller['onJoin'];
      final onLeave = _caller['onLeave'];
      final onSync = _caller['onSync'];

      final presenceDiff = jsonObject(diff, description: 'the presence diff');
      if (inPendingSyncState()) {
        _pendingDiffs.add(presenceDiff);
      } else {
        _state = RealtimePresence.syncDiff(
          _state,
          presenceDiff,
          onJoin,
          onLeave,
        );

        onSync();
      }
    });

    onJoin((key, currentPresences, newPresences) {
      channel.trigger(
        'presence',
        {
          'event': 'join',
          'key': key,
          'currentPresences': currentPresences,
          'newPresences': newPresences,
        },
      );
    });

    onLeave((key, currentPresences, leftPresences) {
      channel.trigger(
        'presence',
        {
          'event': 'leave',
          'key': key,
          'currentPresences': currentPresences,
          'leftPresences': leftPresences,
        },
      );
    });

    onSync(() => channel.trigger('presence', {'event': 'sync'}));
  }
  Map<String, List<Presence>> _state = <String, List<Presence>>{};

  /// Ends the state when the app unsubscribes: every key it held leaves with
  /// all its metas, then `sync` reports the empty state.
  void clear() {
    final onJoin = _caller['onJoin'];
    final onLeave = _caller['onLeave'];
    final onSync = _caller['onSync'];

    _pendingDiffs = [];
    _state = RealtimePresence.syncState(_state, const {}, onJoin, onLeave);
    onSync();
  }

  /// The current presence state, keyed by presence key.
  Map<String, List<Presence>> get state => UnmodifiableMapView(
    _state.map((key, value) => MapEntry(key, List.unmodifiable(value))),
  );

  List<Map<String, dynamic>> _pendingDiffs = [];
  String? _joinRef;
  final Map<String, dynamic> _caller = {
    'onJoin': (_, _, _) {},
    'onLeave': (_, _, _) {},
    'onSync': () {},
  };

  final RealtimeChannel channel;

  /// Used to sync the list of presences on the server with the
  /// client's state.
  ///
  /// An optional `onJoin` and `onLeave` callback can be provided to
  /// react to changes in the client's local presences across
  /// disconnects and reconnects with the server.
  static Map<String, List<Presence>> syncState(
    Map<String, List<Presence>> currentState,
    Map<String, dynamic> newState, [
    PresenceOnJoinCallback? onJoin,
    PresenceOnLeaveCallback? onLeave,
  ]) {
    final state = _cloneDeep(currentState);
    final transformedState = _transformState(newState);
    final joins = <String, dynamic>{};
    final leaves = <String, dynamic>{};

    _map(state, (key, presence) {
      if (!transformedState.containsKey(key)) {
        leaves[key] = presence;
      }
    });

    _map(transformedState, (key, newPresences) {
      final currentPresences = state[key];

      if (currentPresences != null) {
        final newPresenceReferences = (newPresences as List)
            .map((m) => m.presenceReference as String)
            .toList();
        final currentPresenceReferences = currentPresences
            .map((m) => m.presenceReference)
            .toList();
        final joinedPresences =
            newPresences
                    .where(
                      (m) => !currentPresenceReferences.contains(
                        m.presenceReference,
                      ),
                    )
                    .toList()
                as List<Presence>;
        final leftPresences = currentPresences
            .where((m) => !newPresenceReferences.contains(m.presenceReference))
            .toList();

        if (joinedPresences.isNotEmpty) {
          joins[key] = joinedPresences;
        }

        if (leftPresences.isNotEmpty) {
          leaves[key] = leftPresences;
        }
      } else {
        joins[key] = newPresences;
      }
    });

    return syncDiff(state, {'joins': joins, 'leaves': leaves}, onJoin, onLeave);
  }

  /// Used to sync a diff of presence join and leave events from the
  /// server, as they happen.
  ///
  /// Like `syncState`, `syncDiff` accepts optional `onJoin` and
  /// `onLeave` callbacks to react to a user joining or leaving from a
  /// device.
  static Map<String, List<Presence>> syncDiff(
    Map<String, List<Presence>> state,
    Map<String, dynamic> diff, [
    PresenceOnJoinCallback? onJoin,
    PresenceOnLeaveCallback? onLeave,
  ]) {
    final joins = _transformState(diff.field<Map<String, dynamic>>('joins'));
    final leaves = _transformState(diff.field<Map<String, dynamic>>('leaves'));
    final changedKeys = {...joins.keys, ...leaves.keys};
    // The merge replaces the lists of these keys, it never edits them.
    final before = {for (final key in changedKeys) key: ?state[key]};

    _map(joins, (key, newPresences) {
      final currentPresences = state[key] ?? [];
      state[key] = (newPresences as List).map((presence) {
        return presence.deepClone() as Presence;
      }).toList();

      if (currentPresences.isNotEmpty) {
        final joinedPresenceReferences = state[key]!
            .map((m) => m.presenceReference)
            .toList();
        final remainingPresences = currentPresences
            .where(
              (m) => !joinedPresenceReferences.contains(m.presenceReference),
            )
            .toList();

        state[key]!.insertAll(0, remainingPresences);
      }
    });

    _map(leaves, (key, leftPresences) {
      var currentPresences = state[key];

      if (currentPresences == null) return;

      final presenceReferencesToRemove = (leftPresences as List)
          .map((leftPresence) => leftPresence.presenceReference as String)
          .toList();

      currentPresences = currentPresences
          .where(
            (presence) => !presenceReferencesToRemove.contains(
              presence.presenceReference,
            ),
          )
          .toList();

      if (currentPresences.isEmpty) {
        state.remove(key);
      } else {
        state[key] = currentPresences;
      }
    });

    _report(before, state, onJoin, onLeave, changedKeys);
    return state;
  }

  /// Reports the change from [before] to [after] by entry, a key and a
  /// presence ref: every join, then every leave, carrying the payload that
  /// [before] held. Only [keys] are compared, every key when it is null.
  static void _report(
    Map<String, List<Presence>> before,
    Map<String, List<Presence>> after,
    PresenceOnJoinCallback? onJoin,
    PresenceOnLeaveCallback? onLeave, [
    Set<String>? keys,
  ]) {
    keys ??= {...before.keys, ...after.keys};
    for (final key in keys) {
      final held = before[key];
      final joined = _missing(after[key], held);
      if (joined.isNotEmpty) {
        onJoin?.call(key, held ?? <Presence>[], joined);
      }
    }
    for (final key in keys) {
      final remaining = after[key];
      final left = _missing(before[key], remaining);
      if (left.isNotEmpty) {
        onLeave?.call(key, remaining ?? <Presence>[], left);
      }
    }
  }

  /// The [presences] whose presence ref is not in [from].
  static List<Presence> _missing(
    List<Presence>? presences,
    List<Presence>? from,
  ) {
    if (presences == null) return [];
    final refs = {...?from?.map((presence) => presence.presenceReference)};
    return presences
        .where((presence) => !refs.contains(presence.presenceReference))
        .toList();
  }

  /// Returns the array of presences, with selected metadata.
  static List<T> _list<T>(
    Map<String, dynamic> presences, [
    PresenceChooser<T>? chooser,
  ]) {
    chooser ??= (key, presence) => presence;

    return _map(presences, (key, presence) => chooser!(key, presence));
  }

  static List<T> _map<T>(
    Map<String, dynamic> presencesByKey,
    PresenceChooser<T> func,
  ) {
    return presencesByKey.keys
        .map((key) => func(key, presencesByKey[key]))
        .toList();
  }

  /// Remove 'metas' key
  /// Change 'phx_ref' to 'presence_ref'
  /// Remove 'phx_ref' and 'phx_ref_prev'
  ///
  /// @example
  /// // returns {
  ///  abc123: [
  ///    { presence_ref: '2', user_id: 1 },
  ///    { presence_ref: '3', user_id: 2 }
  ///  ]
  /// }
  /// RealtimePresence.transformState({
  ///  abc123: {
  ///    metas: [
  ///      { phx_ref: '2', phx_ref_prev: '1' user_id: 1 },
  ///      { phx_ref: '3', user_id: 2 }
  ///    ]
  ///  }
  /// })
  static Map<String, dynamic> _transformState(Map<String, dynamic> state) {
    final Map<String, List<Presence>> newStateMap = {};

    for (final key in state.keys) {
      final presences = state[key];

      newStateMap[key] = switch (presences) {
        final List<Presence> internalPresences => internalPresences,
        _ =>
          jsonObject(
                presences,
                description: 'the presences of "$key"',
              )
              .requiredListOf<Map<String, dynamic>>('metas')
              .map(_presenceFromMeta)
              .toList(),
      };
    }
    return newStateMap;
  }

  static Presence _presenceFromMeta(Map<String, dynamic> meta) {
    meta['presence_ref'] = meta.field<String>('phx_ref');

    meta.remove('phx_ref');
    meta.remove('phx_ref_prev');

    return Presence.fromJson(meta);
  }

  static Map<String, List<Presence>> _cloneDeep(
    Map<String, List<Presence>> presencesByKey,
  ) {
    return Map.fromEntries(
      presencesByKey.entries.map(
        (entry) => MapEntry(
          entry.key,
          entry.value.map((presence) => presence.deepClone()).toList(),
        ),
      ),
    );
  }

  void onJoin(PresenceOnJoinCallback callback) {
    _caller['onJoin'] = callback;
  }

  void onLeave(PresenceOnLeaveCallback callback) {
    _caller['onLeave'] = callback;
  }

  void onSync(void Function() callback) {
    _caller['onSync'] = callback;
  }

  List<T> list<T>([PresenceChooser<T>? by]) {
    return RealtimePresence._list(_state, by);
  }

  bool inPendingSyncState() {
    return _joinRef == null || _joinRef != channel.joinRef;
  }
}
