// The composed helpers of this package legitimately build on its own
// test-only primitives outside of a test directory.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:supabase/supabase.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'realtime_frames.dart';

/// A realtime server in memory, plugged into a `RealtimeClient` as its
/// WebSocket transport, so channels and `stream()` can be tested without a
/// running stack.
///
/// The transport answers what the client sends, joins, heartbeats, leaves and
/// pushes, the way the server does, confirms the `postgres_changes` of a join
/// with a `system` event, records every message the client sent in
/// [sent], and lets a test push server events with [emitPostgresChange],
/// [emitBroadcast], [emitPresenceState], [emitPresenceDiff] and [emit]:
///
/// ```dart
/// final realtime = MockRealtimeTransport();
/// final supabase = testSupabaseClient(
///   httpClient: httpClient,
///   realtimeTransport: realtime.call,
/// );
///
/// final channel = supabase.channel('todos');
/// final changes = channel.onPostgresChanges(
///   event: PostgresChangeEvent.insert,
///   schema: 'public',
///   table: 'todos',
/// );
/// channel.subscribe();
///
/// realtime.emitPostgresChange(
///   table: 'todos',
///   event: PostgresChangeEvent.insert,
///   newRecord: {'id': 1, 'task': 'Ship it'},
/// );
/// await expectLater(changes, emits(anything));
/// ```
///
/// Filters of a `postgres_changes` subscription are not evaluated: a change
/// reaches every joined channel bound to its table and event, so emit only
/// the changes the code under test should see.
@visibleForTesting
class MockRealtimeTransport {
  final _connections = <_MockWebSocketChannel>[];

  /// Every message the client sent over any connection, oldest first.
  ///
  /// A broadcast the client sends as a binary frame is decoded into the
  /// `payload` map of its JSON counterpart, with its frame metadata, such as
  /// `persist`, next to `type` and `event`.
  final sent = <RealtimeMessage>[];

  /// The `postgres_changes` bindings of each joined topic, as the server
  /// echoed them in the join reply, with the ids it assigned.
  final _postgresBindings = <String, List<Map<String, dynamic>>>{};

  final _joinedTopics = <String>{};

  /// The error replies the next joins of each topic are rejected with,
  /// oldest first.
  final _joinRejections = <String, List<Map<String, dynamic>>>{};

  /// The error codes the next acknowledged broadcasts of each topic are
  /// rejected with, oldest first.
  final _broadcastRejections = <String, List<String>>{};

  var _nextBindingId = 1;

  var _nextPresenceRef = 1;

  /// The presences emitted per topic and key, as the JSON of their payload
  /// and the ref they joined with.
  final _presenceRefs = <String, Map<String, List<(String, String)>>>{};

  /// How many WebSocket connections the client has opened, so a test can
  /// assert on a reconnect.
  int get connectionCount => _connections.length;

  /// Whether the client currently holds an open connection.
  bool get isConnected =>
      _connections.isNotEmpty && !_connections.last.isClosed;

  /// The topics the client has joined and not left, with their `realtime:`
  /// prefix.
  List<String> get joinedTopics => _joinedTopics.toList();

  /// Opens a connection; hand this method to
  /// `RealtimeClientOptions.transport`, or the whole object to
  /// `testSupabaseClient`.
  WebSocketChannel call(String url, Map<String, String> headers) {
    final connection = _MockWebSocketChannel(
      onMessage: _onClientMessage,
      onClosed: _onConnectionClosed,
    );
    _connections.add(connection);
    return connection;
  }

  /// Answers the next join of the channel [topic], given with or without its
  /// `realtime:` prefix, with an error carrying [reason], the way the server
  /// rejects a join, for example
  /// `Unauthorized: You do not have permissions to read from this Channel`.
  /// [retryable] is sent as the reply's `retryable` field when given, and
  /// `false` ends the subscription instead of rejoining it.
  ///
  /// Each call rejects one more join, so a channel that rejoins after the
  /// rejections is joined again.
  void rejectNextJoin(String topic, {required String reason, bool? retryable}) {
    _joinRejections.putIfAbsent(_prefixed(topic), () => []).add({
      'reason': reason,
      'retryable': ?retryable,
    });
  }

  /// Answers the next broadcast sent on the channel [topic], given with or
  /// without its `realtime:` prefix, that asks for an acknowledgement with an
  /// error reply carrying [error], the way the server reports a broadcast it
  /// did not store, for example `persistence_unauthorized`.
  ///
  /// Each call rejects one more broadcast.
  void rejectNextBroadcast(String topic, {required String error}) {
    _broadcastRejections.putIfAbsent(_prefixed(topic), () => []).add(error);
  }

  /// Sends [message] to the client as if the server had sent it.
  void emit(RealtimeMessage message) {
    _emitFrame(jsonEncode(message.toJson()));
  }

  /// Sends a `postgres_changes` event for a row of [table] in [schema] to
  /// every joined channel bound to that table and [event], including channels
  /// bound to the whole schema without naming a table.
  ///
  /// [newRecord] is the row after the change and [oldRecord] the row before
  /// it, as the code under test expects them in `newRecord` and `oldRecord`
  /// of the payload. [columns] describe the column types the way the server
  /// reports them; when omitted the values are delivered as given. [errors]
  /// are what the server reports for a change it could not send in full,
  /// such as `Error 413: Payload Too Large`.
  void emitPostgresChange({
    required String table,
    required PostgresChangeEvent event,
    String schema = 'public',
    Map<String, dynamic> newRecord = const {},
    Map<String, dynamic> oldRecord = const {},
    DateTime? commitTimestamp,
    List<Map<String, dynamic>> columns = const [],
    List<String>? errors,
  }) {
    if (event == PostgresChangeEvent.all) {
      throw ArgumentError.value(
        event,
        'event',
        'A change is an insert, an update or a delete',
      );
    }
    final type = event.name.toUpperCase();
    final data = {
      'schema': schema,
      'table': table,
      'commit_timestamp': (commitTimestamp ?? DateTime.now().toUtc())
          .toIso8601String(),
      'type': type,
      'record': newRecord,
      'old_record': oldRecord,
      'columns': columns,
      'errors': errors,
    };
    var delivered = false;
    for (final MapEntry(key: topic, value: bindings)
        in _postgresBindings.entries) {
      final ids = [
        for (final binding in bindings)
          if (binding['schema'] == schema &&
              (binding['table'] == null || binding['table'] == table) &&
              (binding['event'] == '*' || binding['event'] == type))
            binding['id'] as int,
      ];
      if (ids.isEmpty) {
        continue;
      }
      delivered = true;
      _emitFrame(postgresChangesFrame(topic, ids: ids, data: data));
    }
    if (!delivered) {
      throw StateError(
        'No joined channel listens to $type on $schema.$table. '
        'Joined topics: ${joinedTopics.isEmpty ? '(none)' : joinedTopics}',
      );
    }
  }

  /// Sends a broadcast message with [event] and [payload] to the channel
  /// [topic], given with or without its `realtime:` prefix.
  void emitBroadcast(
    String topic, {
    required String event,
    required Map<String, dynamic> payload,
  }) {
    emit(
      RealtimeMessage(
        topic: _prefixed(topic),
        event: 'broadcast',
        payload: {'event': event, 'payload': payload, 'type': 'broadcast'},
      ),
    );
  }

  /// Sends the full presence state of the channel [topic], given with or
  /// without its `realtime:` prefix, as the server does right after a join.
  ///
  /// [presences] maps each presence key to the payloads tracked under it, and
  /// the code under test receives them through `onPresenceSync` and
  /// `onPresenceJoin`. Send it before any [emitPresenceDiff], since the
  /// client holds diffs back until the state of the join has arrived.
  void emitPresenceState(
    String topic,
    Map<String, List<Map<String, dynamic>>> presences,
  ) {
    emit(
      RealtimeMessage(
        topic: _prefixed(topic),
        event: 'presence_state',
        payload: _presenceMetas(topic, presences, joining: true),
      ),
    );
  }

  /// Sends a presence change of the channel [topic], given with or without
  /// its `realtime:` prefix: the payloads in [joins] were tracked under their
  /// keys and the ones in [leaves] untracked, as the code under test receives
  /// them through `onPresenceJoin` and `onPresenceLeave`.
  void emitPresenceDiff(
    String topic, {
    Map<String, List<Map<String, dynamic>>> joins = const {},
    Map<String, List<Map<String, dynamic>>> leaves = const {},
  }) {
    emit(
      RealtimeMessage(
        topic: _prefixed(topic),
        event: 'presence_diff',
        payload: {
          'joins': _presenceMetas(topic, joins, joining: true),
          'leaves': _presenceMetas(topic, leaves, joining: false),
        },
      ),
    );
  }

  /// The wire shape of presences, where each key holds its payloads as
  /// `metas` carrying a `phx_ref` the client keys them by.
  ///
  /// A joining payload gets a new ref, and a leaving one the ref it joined
  /// with, so the client removes the presence it tracked.
  Map<String, dynamic> _presenceMetas(
    String topic,
    Map<String, List<Map<String, dynamic>>> presences, {
    required bool joining,
  }) {
    final tracked = _presenceRefs.putIfAbsent(_prefixed(topic), () => {});
    return {
      for (final MapEntry(:key, value: payloads) in presences.entries)
        key: {
          'metas': [
            for (final payload in payloads)
              {
                'phx_ref': joining
                    ? _track(tracked, key, payload)
                    : _untrack(tracked, key, payload),
                ...payload,
              },
          ],
        },
    };
  }

  String _track(
    Map<String, List<(String, String)>> tracked,
    String key,
    Map<String, dynamic> payload,
  ) {
    final ref = '${_nextPresenceRef++}';
    tracked.putIfAbsent(key, () => []).add((jsonEncode(payload), ref));
    return ref;
  }

  String _untrack(
    Map<String, List<(String, String)>> tracked,
    String key,
    Map<String, dynamic> payload,
  ) {
    final explicit = payload['phx_ref'];
    if (explicit is String) {
      return explicit;
    }
    final encoded = jsonEncode(payload);
    final refs = tracked[key] ?? [];
    final index = refs.indexWhere((entry) => entry.$1 == encoded);
    if (index == -1) {
      return '${_nextPresenceRef++}';
    }
    return refs.removeAt(index).$2;
  }

  /// Closes the open connection from the server side with [code] and
  /// [reason], so the code under test observes the disconnect and the client
  /// reconnects on its schedule.
  Future<void> closeConnection({int code = 1000, String? reason}) {
    return _openConnection().closeFromServer(code, reason);
  }

  _MockWebSocketChannel _openConnection() {
    if (!isConnected) {
      throw StateError(
        'No realtime connection is open. Subscribe a channel first, and give '
        'the client a turn of the event loop to connect.',
      );
    }
    return _connections.last;
  }

  void _emitFrame(String frame) {
    _openConnection().deliver(frame);
  }

  String _prefixed(String topic) =>
      topic.startsWith('realtime:') ? topic : 'realtime:$topic';

  /// Whichever side closed the connection, its channels are gone with it.
  void _onConnectionClosed(_MockWebSocketChannel connection) {
    if (_connections.isNotEmpty && connection == _connections.last) {
      _joinedTopics.clear();
      _postgresBindings.clear();
      _presenceRefs.clear();
    }
  }

  void _onClientMessage(_MockWebSocketChannel connection, Object? frame) {
    final message = switch (frame) {
      String() => RealtimeMessage.fromJson(jsonDecode(frame)),
      List<int>() => _decodeBroadcastPush(Uint8List.fromList(frame)),
      _ => throw ArgumentError.value(frame, 'frame', 'Unsupported frame'),
    };
    sent.add(message);
    final payload = message.payload;
    Map<String, dynamic> response = const {};
    final rejections = _joinRejections[message.topic];
    if (message.event == 'phx_join' &&
        rejections != null &&
        rejections.isNotEmpty) {
      _postgresBindings.remove(message.topic);
      _joinedTopics.remove(message.topic);
      _replyTo(connection, message, 'error', rejections.removeAt(0));
      return;
    }
    switch (message.event) {
      case 'phx_join':
        final config = payload is Map ? payload['config'] : null;
        final requested = config is Map ? config['postgres_changes'] : null;
        final bindings = <Map<String, dynamic>>[
          if (requested is List)
            for (final filter in requested)
              {
                ...Map<String, dynamic>.from(filter as Map),
                'id': _nextBindingId++,
              },
        ];
        _postgresBindings[message.topic] = bindings;
        _joinedTopics.add(message.topic);
        response = {'postgres_changes': bindings};
      case 'phx_leave':
        _postgresBindings.remove(message.topic);
        _joinedTopics.remove(message.topic);
    }
    if (message.ref == null) {
      return;
    }
    final broadcastRejections = _broadcastRejections[message.topic];
    if (message.event == 'broadcast' &&
        broadcastRejections != null &&
        broadcastRejections.isNotEmpty) {
      _replyTo(connection, message, 'error', {
        'error': broadcastRejections.removeAt(0),
      });
      return;
    }
    _replyTo(connection, message, 'ok', response);
    if (message.event == 'phx_join' &&
        (_postgresBindings[message.topic]?.isNotEmpty ?? false)) {
      connection.deliver(
        jsonEncode(
          RealtimeMessage(
            topic: message.topic,
            event: 'system',
            payload: {
              'extension': 'postgres_changes',
              'status': 'ok',
              'message': 'Subscribed to PostgreSQL',
              'channel': message.topic.replaceFirst('realtime:', ''),
            },
          ).toJson(),
        ),
      );
    }
  }
}

void _replyTo(
  _MockWebSocketChannel connection,
  RealtimeMessage message,
  String status,
  Map<String, dynamic> response,
) {
  connection.deliver(
    jsonEncode(
      RealtimeMessage(
        topic: message.topic,
        event: 'phx_reply',
        payload: {'status': status, 'response': response},
        ref: message.ref,
        joinRef: message.joinRef,
      ).toJson(),
    ),
  );
}

const _kindUserBroadcastPush = 3;
const _broadcastPushHeaderLength = 7;
const _jsonEncoding = 1;

/// Decodes the binary frame a client sends for a broadcast with a binary
/// payload or frame metadata: a kind byte, the sizes of the join ref, ref,
/// topic, user event and metadata, the payload encoding, those fields in that
/// order, and the payload bytes.
RealtimeMessage _decodeBroadcastPush(Uint8List frame) {
  if (frame.isEmpty || frame[0] != _kindUserBroadcastPush) {
    throw FormatException('Unknown binary realtime frame', frame);
  }
  var offset = _broadcastPushHeaderLength;
  String read(int size) {
    final value = utf8.decode(
      Uint8List.sublistView(frame, offset, offset + size),
    );
    offset += size;
    return value;
  }

  final joinRef = read(frame[1]);
  final ref = read(frame[2]);
  final topic = read(frame[3]);
  final event = read(frame[4]);
  final metadata = read(frame[5]);
  return RealtimeMessage(
    topic: topic,
    event: 'broadcast',
    payload: {
      'type': 'broadcast',
      'event': event,
      if (metadata.isNotEmpty) ...jsonDecode(metadata) as Map<String, dynamic>,
      'payload': frame[6] == _jsonEncoding
          ? jsonDecode(utf8.decode(Uint8List.sublistView(frame, offset)))
          : Uint8List.sublistView(frame, offset),
    },
    ref: ref.isEmpty ? null : ref,
    joinRef: joinRef.isEmpty ? null : joinRef,
  );
}

class _MockWebSocketChannel extends StreamChannelMixin<dynamic>
    implements WebSocketChannel {
  _MockWebSocketChannel({required this.onMessage, required this.onClosed}) {
    _sink = _MockWebSocketSink(this);
  }

  final void Function(_MockWebSocketChannel connection, Object? frame)
  onMessage;
  final void Function(_MockWebSocketChannel connection) onClosed;
  final _toClient = StreamController<dynamic>();
  late final _MockWebSocketSink _sink;

  @override
  int? closeCode;

  @override
  String? closeReason;

  bool get isClosed => _toClient.isClosed;

  @override
  Future<void> get ready => Future.value();

  @override
  String? get protocol => null;

  @override
  WebSocketSink get sink => _sink;

  @override
  Stream<dynamic> get stream => _toClient.stream;

  void deliver(String frame) {
    if (!_toClient.isClosed) {
      _toClient.add(frame);
    }
  }

  void receive(Object? frame) {
    onMessage(this, frame);
  }

  Future<void> closeFromServer(int code, String? reason) async {
    closeCode = code;
    closeReason = reason;
    await _close();
  }

  Future<void> _close() async {
    _sink.markDone();
    if (!_toClient.isClosed) {
      onClosed(this);
      await _toClient.close();
    }
  }
}

class _MockWebSocketSink implements WebSocketSink {
  _MockWebSocketSink(this._channel);

  final _MockWebSocketChannel _channel;
  final _done = Completer<void>();

  void markDone() {
    if (!_done.isCompleted) {
      _done.complete();
    }
  }

  @override
  void add(dynamic data) {
    _channel.receive(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<dynamic> stream) async {
    await for (final frame in stream) {
      add(frame);
    }
  }

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {
    _channel.closeCode = closeCode ?? 1000;
    _channel.closeReason = closeReason;
    await _channel._close();
  }

  @override
  Future<void> get done => _done.future;
}
