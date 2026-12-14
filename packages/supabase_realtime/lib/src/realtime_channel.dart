import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart';
import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_realtime/src/constants.dart';
import 'package:supabase_realtime/src/join_error.dart';
import 'package:supabase_realtime/src/logger.dart';
import 'package:supabase_realtime/src/push.dart';
import 'package:supabase_realtime/src/realtime_presence.dart';
import 'package:supabase_realtime/src/retry_timer.dart';
import 'package:supabase_realtime/src/serializer.dart';
import 'package:supabase_realtime/src/transformers.dart';
import 'package:supabase_realtime/src/types.dart';

/// A subscription to a Realtime topic, created with [RealtimeClient.channel].
///
/// Register listeners with [onPostgresChanges], [onBroadcast], and the
/// presence `on*` members, then call [subscribe] to join the topic on the
/// server.
class RealtimeChannel {
  /// Creates a channel for [topic] on [socket].
  ///
  /// Use [RealtimeClient.channel] instead of calling this directly.
  RealtimeChannel(
    this.topic,
    this.socket, {
    this.config = const RealtimeChannelConfig(),
  }) : _timeout = socket.timeout,
       subTopic = topic.replaceFirst(
         RegExp(r"^realtime:", caseSensitive: false),
         "",
       ) {
    broadcastEndpointUrl = '${httpEndpointUrl(socket.endpoint)}/api/broadcast';

    _joinPush = Push.lazy(
      this,
      ChannelEvent.join,
      () => _joinPayload.toJson(),
      _timeout,
    );
    _rejoinTimer = RetryTimer(
      () => rejoinUntilConnected(),
      RetryTimer.rejoinBackoff,
    );
    _joinPush.receive(PushStatus.ok, (_) {
      _state = ChannelState.joined;
      _rejoinTimer.reset();
      _refreshedTokenForRejoin = false;
      for (final pushEvent in _pushBuffer) {
        pushEvent.send();
      }
      _pushBuffer = [];
    });

    _onClose(() {
      _rejoinTimer.reset();
      realtimeLogger.fine('Channel close: $topic $joinRef');
      _state = ChannelState.closed;
      socket.remove(this);
      final droppedPushes = _pushBuffer;
      _pushBuffer = [];
      for (final droppedPush in droppedPushes) {
        droppedPush.trigger(PushStatus.error, {});
      }
      _failPresencePushes();
      // Deferred so that bindings registered after this one (such as the
      // status forwarding set up in [subscribe]) still run for this close
      // event before their controllers are closed.
      scheduleMicrotask(_closeStreamControllers);
    });

    _onError((reason, ref) {
      if (isLeaving || isClosed || _isJoinRejected) {
        return;
      }
      realtimeLogger.warning('Channel error: $topic (${reason.runtimeType})');
      _state = ChannelState.errored;
      _failPresencePushes();
      if (socket.isConnected) {
        // A phx_error from the server, which carries the join ref, fails a
        // join in flight that the rejoin sends again, so its reply is not
        // worth waiting for. An error the client raises itself has no ref and
        // keeps the join timeout, which reports an outage.
        if (ref != null) {
          _joinPush.destroy();
        }
        _rejoinTimer.scheduleTimeout();
      }
    });

    _joinPush.receive(PushStatus.error, (error) {
      if (!isJoining) {
        return;
      }
      _state = ChannelState.errored;
      final reason = _joinErrorReason(error);
      final recovery = JoinRecovery.classify(reason);
      final refreshedToken = _refreshedTokenForRejoin;
      _refreshedTokenForRejoin = false;
      if (recovery == JoinRecovery.fail ||
          (recovery == JoinRecovery.refreshToken && refreshedToken)) {
        _rejectJoin(reason);
        return;
      }
      if (!socket.isConnected) {
        return;
      }
      if (recovery == JoinRecovery.refreshToken) {
        _refreshedTokenForRejoin = true;
        unawaited(_refreshTokenAndRejoin(reason));
        return;
      }
      _rejoinTimer.scheduleTimeout(
        delay: recovery == JoinRecovery.backOff
            ? RetryTimer.rateLimitedRejoinDelay
            : null,
      );
    });

    _joinPush.receive(PushStatus.timeout, (_) {
      if (!isJoining) {
        return;
      }
      realtimeLogger.warning(
        'Channel join timeout: $topic after ${_joinPush.timeout}',
      );
      _state = ChannelState.errored;
      _refreshedTokenForRejoin = false;
      if (socket.isConnected) {
        _rejoinTimer.scheduleTimeout();
      }
    });

    onEvents(ChannelEvent.reply.eventName(), const ChannelFilter(), (
      payload,
      ref,
    ) {
      trigger(replyEventName(ref), payload);
    });

    _presence = RealtimePresence(this);
  }
  final Map<String, List<Binding>> _bindings = {};
  final Duration _timeout;
  ChannelState _state = ChannelState.closed;
  bool _joinedOnce = false;

  /// Whether [subscribe] has been called on this channel.
  @internal
  bool get joinedOnce => _joinedOnce;

  late final Push _joinPush;

  /// The push used to join this channel, exposed so tests can inspect and
  /// trigger replies on it.
  @internal
  @visibleForTesting
  Push get joinPush => _joinPush;

  /// The number of pushes waiting for the channel to join.
  @internal
  @visibleForTesting
  int get pushBufferLength => _pushBuffer.length;

  late final RetryTimer _rejoinTimer;
  List<Push> _pushBuffer = [];

  /// The presence pushes waiting for their reply.
  final _presencePushes = <Push>{};
  late final RealtimePresence _presence;

  /// The endpoint used for [httpSend].
  @internal
  late final String broadcastEndpointUrl;

  /// [topic] with the leading `realtime:` stripped.
  @internal
  final String subTopic;

  /// The full topic this channel subscribes to, for example
  /// `realtime:room`.
  final String topic;

  /// The client this channel was created on.
  @internal
  final RealtimeClient socket;

  /// The options this channel was created with.
  @internal
  final RealtimeChannelConfig config;

  final _statusController =
      StreamController<RealtimeSubscribeStatusChange>.broadcast();

  /// Controllers backing the event streams handed out by the `on*` members,
  /// closed when the channel closes.
  final List<StreamController<Object>> _eventControllers = [];

  Stream<RealtimePresenceSyncPayload>? _presenceSyncStream;
  Stream<RealtimePresenceJoinPayload>? _presenceJoinStream;
  Stream<RealtimePresenceLeavePayload>? _presenceLeaveStream;
  Stream<RealtimeSystemPayload>? _systemEventsStream;

  /// Streams handed out by [onPostgresChanges], keyed by their filter, so
  /// that repeated calls with the same arguments reuse one binding.
  final Map<ChannelFilter, Stream<PostgresChangePayload>>
  _postgresChangeStreams = {};

  /// Streams handed out by [onBroadcast], keyed by the event name, so that
  /// repeated calls with the same event reuse one binding.
  final Map<String, Stream<BroadcastMessage>> _broadcastStreams = {};

  /// Whether the server rejected the last join with an error that a retry
  /// cannot fix, so the channel waits for [subscribe] or a new access token
  /// instead of rejoining.
  bool _isJoinRejected = false;

  /// Whether the access token was already refreshed for a join rejected with
  /// an expired token, so a second expired token rejection is final.
  bool _refreshedTokenForRejoin = false;

  /// Whether the joins of the current subscription ask the server for
  /// presence, fixed when [subscribe] runs so every rejoin asks the same.
  bool _joinsWithPresence = false;

  /// Whether the server sends presence events to the current join, because
  /// the join asked for them or a track succeeded since.
  bool _hasPresence = false;

  /// The access token sent with the join.
  String? _joinAccessToken;

  /// The client version sent with the join.
  String? _joinVersion;

  /// Whether the server rejected the last join with an error that a retry
  /// cannot fix, such as a row level security policy denying the topic.
  @internal
  bool get isJoinRejected => _isJoinRejected;

  /// The `reason` of a join error reply, which the server sends as
  /// `<code>: <message>` or as a bare message.
  static String _joinErrorReason(Object? error) => switch (error) {
    {'reason': final String reason} => reason,
    _ => '',
  };

  void _rejectJoin(String reason) {
    realtimeLogger.warning('Channel join rejected: $topic ($reason)');
    _isJoinRejected = true;
    _rejoinTimer.reset();
  }

  /// Rejoins with a fresh access token after a join rejected for an expired
  /// one, or gives up when the refresh did not produce a new token.
  Future<void> _refreshTokenAndRejoin(String reason) async {
    realtimeLogger.fine('Channel join token expired: $topic, refreshing it');
    final expiredToken = socket.accessToken;
    await socket.refreshAccessToken();
    if (!isErrored || _isJoinRejected || !socket.isConnected) {
      return;
    }
    if (socket.accessToken == expiredToken) {
      _refreshedTokenForRejoin = false;
      _rejectJoin(reason);
      return;
    }
    rejoin();
  }

  /// Clears a rejected join so the channel rejoins like any errored channel,
  /// and returns whether the join was rejected.
  ///
  /// The retry starts the subscription over, so it asks for presence when a
  /// presence listener was added since the rejection.
  @internal
  bool clearJoinRejection() {
    final wasRejected = _isJoinRejected;
    _isJoinRejected = false;
    if (wasRejected) {
      _joinsWithPresence = _presenceRequested;
    }
    return wasRejected;
  }

  /// Resets the rejoin attempt count and cancels a waiting rejoin, for when
  /// the socket opens and errored channels rejoin at once.
  @internal
  void resetRejoinAttempts() => _rejoinTimer.reset();

  /// Sends a [rejoin] when the rejoin delay ends and the socket is open.
  ///
  /// A join that is still waiting for its reply is not sent again. The join's
  /// failure or timeout schedules the next rejoin, so each failed join counts
  /// as one attempt, and the client rejoins errored channels when the socket
  /// opens.
  @internal
  void rejoinUntilConnected() {
    if (_isJoinRejected) {
      return;
    }
    if (socket.isConnected && !(isJoining && _joinPush.isAwaitingReply)) {
      rejoin();
    }
  }

  /// Whether the channel asks for presence when a subscription starts.
  bool get _presenceRequested =>
      config.presenceEnabled || (_bindings['presence']?.isNotEmpty ?? false);

  /// The payload of the next join, built from [config], the presence flag of
  /// the subscription, the bindings registered so far and the access token.
  ChannelJoinPayload get _joinPayload => ChannelJoinPayload(
    config: config,
    presenceEnabled: _joinsWithPresence,
    postgresChanges: [
      for (final binding in _bindings['postgres_changes'] ?? <Binding>[])
        binding.filter,
    ],
    accessToken: _joinAccessToken,
    version: _joinVersion,
  );

  /// Subscribes to receive real-time changes
  ///
  /// Listen to [onStatusChange] to react to different status changes.
  ///
  /// [timeout] parameter can be used to override the default timeout set on
  /// [RealtimeClient]. With [RealtimeChannelConfig.waitForPostgresChanges],
  /// the join waits at least as long as the server does.
  ///
  /// Calling it again on a channel that has not closed does nothing, so a
  /// channel returned by [RealtimeClient.channel] for a name already in use
  /// can be subscribed without checking its state first.
  ///
  /// A join that fails or times out is retried with backoff. A join the
  /// server rejects for good, for example because a row level security
  /// policy denies the topic, reports
  /// [RealtimeSubscribeStatus.channelError] and stops. Call [subscribe] again
  /// to retry it once the cause is fixed; a new access token retries it as
  /// well.
  RealtimeChannel subscribe([Duration? timeout]) {
    if (socket.isDisposed) {
      throw StateError('tried to subscribe a channel of a disposed client');
    }
    if (!socket.isConnected) {
      unawaited(socket.connect());
    }
    if (clearJoinRejection() && socket.isConnected) {
      rejoin(timeout ?? _timeout);
    }
    if (_joinedOnce && !isClosed) {
      return this;
    }
    if (_joinedOnce) {
      throw StateError(
        "tried to subscribe a closed channel. Create a new channel with "
        "'RealtimeClient.channel' instead",
      );
    }

    _onError((e, _) {
      if (!_isJoinRejected) {
        _addStatus(RealtimeSubscribeStatus.channelError, e);
      }
    });
    _onClose(() {
      _addStatus(RealtimeSubscribeStatus.closed);
    });

    // A `postgres_changes` subscription's replication setup happens
    // asynchronously on the server, AFTER the phoenix join succeeds. The join
    // reply optimistically echoes the requested config (with server-assigned
    // binding ids), so the join is reported as `subscribed` before the
    // replication is actually live. If that setup then fails (e.g. RLS denies
    // under a stale/expired token, or the server declines), the verdict
    // arrives on a later `system` event with status `error` -- which is
    // otherwise only exposed via `onSystemEvents` (for debugging) and never
    // reaches the status stream. The result is a channel that reports
    // `subscribed` yet delivers nothing. Forward it as `channelError` so
    // consumers can detect and recover from the failed subscription.
    onEvents('system', const ChannelFilter(), (payload, _) {
      if (payload is! Map<String, dynamic>) {
        return;
      }
      final system = RealtimeSystemPayload.fromJson(payload);
      if (system.status == 'error') {
        _addStatus(
          RealtimeSubscribeStatus.channelError,
          RealtimeException(
            system.message.isEmpty
                ? 'postgres_changes subscription failed'
                : system.message,
          ),
        );
      }
    });

    _joinAccessToken = socket.accessToken ?? _joinAccessToken;
    _joinsWithPresence = _presenceRequested;

    _joinedOnce = true;
    rejoin(timeout ?? _timeout);

    _joinPush
        .receive(
          PushStatus.ok,
          (response) => _handleJoinOk(
            jsonObject(response, description: 'the join reply'),
          ),
        )
        .receive(PushStatus.error, (error) {
          _state = ChannelState.errored;
          final reply = jsonObject(error, description: 'the join error');
          _addStatus(
            RealtimeSubscribeStatus.channelError,
            RealtimeException(
              reply.isNotEmpty ? reply.values.join(', ') : 'error',
              errorCode: joinErrorCode(_joinErrorReason(error)),
            ),
          );
        })
        .receive(PushStatus.timeout, (_) {
          _addStatus(RealtimeSubscribeStatus.timedOut);
        });
    return this;
  }

  /// Emits every status change of this channel's subscription, along with the
  /// error that caused it for [RealtimeSubscribeStatus.channelError].
  ///
  /// ```dart
  /// channel.onStatusChange.listen((change) {
  ///   print('channel status: ${change.status}');
  /// });
  /// channel.subscribe();
  /// ```
  Stream<RealtimeSubscribeStatusChange> get onStatusChange =>
      _statusController.stream;

  void _addStatus(RealtimeSubscribeStatus status, [Object? error]) {
    if (!_statusController.isClosed) {
      _statusController.add(RealtimeSubscribeStatusChange(status, error));
    }
  }

  void _failPresencePushes() {
    final pushes = _presencePushes.toList();
    _presencePushes.clear();
    for (final push in pushes) {
      push.trigger(PushStatus.error, {});
    }
  }

  void _closeStreamControllers() {
    unawaited(_statusController.close());
    for (final controller in _eventControllers) {
      unawaited(controller.close());
    }
  }

  void _handleJoinOk(Map<String, dynamic> response) {
    final serverPostgresFilters = response['postgres_changes'];
    if (serverPostgresFilters == null) {
      _addStatus(RealtimeSubscribeStatus.subscribed);
      return;
    }
    final echoedBindings = switch (serverPostgresFilters) {
      final List<dynamic> filters => filters,
      _ => const <dynamic>[],
    };
    final newPostgresBindings = <Binding>[];

    for (final (i, clientPostgresBinding)
        in (_bindings['postgres_changes'] ?? <Binding>[]).indexed) {
      final echo = switch (echoedBindings.elementAtOrNull(i)) {
        null => null,
        final Object echoed => jsonObject(
          echoed,
          description: 'element $i of "postgres_changes"',
        ),
      };

      // NOTE: `select` is intentionally not part of this equality check
      // (mirroring supabase-js), so a server that echoes `select` back in a
      // slightly different shape does not force a spurious unsubscribe. The
      // client binding keeps its own `select` regardless.
      if (echo == null ||
          !_listensToSameRows(
            ChannelFilter.fromJson(echo),
            clientPostgresBinding.filter,
          )) {
        unawaited(unsubscribe());
        _addStatus(
          RealtimeSubscribeStatus.channelError,
          const RealtimeException(
            'mismatch between server and client bindings for postgres '
            'changes',
          ),
        );
        return;
      }
      newPostgresBindings.add(
        clientPostgresBinding.copyWith(id: _bindingId(echo['id'])),
      );
    }

    _bindings['postgres_changes'] = newPostgresBindings;

    _addStatus(RealtimeSubscribeStatus.subscribed);
  }

  /// Whether [a] and [b] listen to the same rows, whatever columns each
  /// selects.
  static bool _listensToSameRows(ChannelFilter a, ChannelFilter b) =>
      (a.event, a.schema, a.table, a.filter) ==
      (b.event, b.schema, b.table, b.filter);

  /// The id the server assigned to a binding in its join reply.
  static int? _bindingId(Object? value) => switch (value) {
    final num id => id.toInt(),
    final String id => int.tryParse(id),
    _ => null,
  };

  /// The current presence state, with one entry per presence key.
  List<SinglePresenceState> presenceState() {
    return _presence.state.entries
        .map(
          (entry) => SinglePresenceState(
            key: entry.key,
            presences: List.unmodifiable(entry.value),
          ),
        )
        .toList();
  }

  /// Shares [payload] with every other client tracking presence on this
  /// channel.
  ///
  /// Resolves with [ChannelResponse.error] without sending anything while the
  /// channel is not joined, including while it rejoins. The server drops this
  /// client's presence when the channel leaves, so track again each time the
  /// channel reports [RealtimeSubscribeStatus.subscribed].
  ///
  /// [timeout] bounds how long to wait for the server to acknowledge it, and
  /// defaults to the client's timeout. When the channel closes or errors
  /// first, it resolves with [ChannelResponse.error] at once.
  ///
  /// A successful track turns presence on until the channel rejoins, so
  /// presence listeners can be added to it afterwards.
  Future<ChannelResponse> track(
    Map<String, dynamic> payload, {
    Duration? timeout,
  }) async {
    final trackedJoinRef = joinRef;
    final response = await send(
      type: RealtimeListenType.presence,
      payload: {
        'event': 'track',
        'payload': payload,
      },
      timeout: timeout,
    );
    if (response == ChannelResponse.ok &&
        isJoined &&
        joinRef == trackedJoinRef) {
      _hasPresence = true;
    }
    return response;
  }

  /// Stops sharing this client's presence on this channel.
  ///
  /// Resolves with [ChannelResponse.error] without sending anything while the
  /// channel is not joined.
  ///
  /// [timeout] bounds how long to wait for the server to acknowledge it, and
  /// defaults to the client's timeout. When the channel closes or errors
  /// first, it resolves with [ChannelResponse.error] at once.
  Future<ChannelResponse> untrack({Duration? timeout}) {
    return send(
      type: RealtimeListenType.presence,
      payload: {
        'event': 'untrack',
      },
      timeout: timeout,
    );
  }

  /// Registers a callback that will be executed when the channel closes.
  void _onClose(void Function() callback) {
    onEvents(
      ChannelEvent.close.eventName(),
      const ChannelFilter(),
      (_, _) => callback(),
    );
  }

  /// Registers a callback that will be executed when the channel encounters an
  /// error, with the ref of the server's `phx_error`, or `null` for an error
  /// the client raises itself when its connection fails or closes.
  void _onError(BindingCallback callback) {
    onEvents(ChannelEvent.error.eventName(), const ChannelFilter(), callback);
  }

  /// Sets up a listener on your Supabase database.
  ///
  /// [event] determines whether you listen to `insert`, `update`, `delete`, or
  /// all of the events.
  ///
  /// [schema] is the schema of the database on which to set up the listener,
  /// `public` if omitted.
  ///
  /// [table] is the table of the database on which to setup the listener. The
  /// listener will return all changes from every listenable table if omitted.
  ///
  /// [filter] can be used to further control which rows to listen to within the
  /// given [schema] and [table].
  ///
  /// [filters] combines multiple [PostgresChangeFilter]s with an `AND`. Provide
  /// either [filter] or [filters], not both.
  ///
  /// [select] restricts the change payload to a subset of columns instead of
  /// the full row (reducing payload size). The listed columns must be
  /// selectable by the subscribing role.
  ///
  /// Returns a broadcast stream of the matching changes. The stream has to be
  /// created before calling [subscribe], because the requested changes are
  /// part of the subscription setup, but it can be listened to at any point.
  /// Repeated calls with the same arguments return the same stream.
  ///
  /// ```dart
  /// final channel = supabase.channel('my_channel');
  /// channel
  ///     .onPostgresChanges(
  ///       event: PostgresChangeEvent.all,
  ///       schema: 'public',
  ///       table: 'messages',
  ///       filter: PostgresChangeFilter(
  ///         type: PostgresChangeFilterType.eq,
  ///         column: 'room_id',
  ///         value: 200,
  ///       ),
  ///     )
  ///     .listen((payload) {
  ///       print(payload);
  ///     });
  /// channel.subscribe();
  /// ```
  Stream<PostgresChangePayload> onPostgresChanges({
    required PostgresChangeEvent event,
    String schema = 'public',
    String? table,
    PostgresChangeFilter? filter,
    List<PostgresChangeFilter>? filters,
    List<String>? select,
  }) {
    assert(
      filter == null || filters == null,
      'Provide either `filter` or `filters`, not both.',
    );

    final allFilters = [
      ?filter,
      ...?filters,
    ];
    final filterString = allFilters.isEmpty ? null : allFilters.join(',');

    final channelFilter = ChannelFilter(
      event: event.toRealtimeEvent(),
      schema: schema,
      table: table,
      filter: filterString,
      select: select == null ? null : List.unmodifiable(select),
    );

    return _postgresChangeStreams.putIfAbsent(
      channelFilter,
      () => _eventStream(
        'postgres_changes',
        channelFilter,
        (payload) => PostgresChangePayload.fromJson(
          jsonObject(payload, description: 'the postgres_changes payload'),
        ),
      ),
    );
  }

  /// Sets up a listener for realtime broadcast messages.
  ///
  /// [event] is the broadcast event name to which you want to listen.
  ///
  /// Returns a broadcast stream of the matching messages. Repeated calls with
  /// the same [event] return the same stream.
  ///
  /// A message from a v2 client, which has its data next to `type` and
  /// `event`, arrives with that data as its [JsonBroadcastPayload] as well,
  /// unless the data has a `payload` key of its own, in which case only the
  /// value of that key is read.
  ///
  /// ```dart
  /// final channel = supabase.channel('my_channel');
  /// channel.onBroadcast(event: 'position').listen((message) {
  ///   switch (message.payload) {
  ///     case JsonBroadcastPayload(:final value):
  ///       print('moved to $value');
  ///     case BinaryBroadcastPayload(:final bytes):
  ///       print('received ${bytes.length} bytes');
  ///   }
  /// });
  /// channel.subscribe();
  /// ```
  Stream<BroadcastMessage> onBroadcast({required String event}) {
    return _broadcastStreams.putIfAbsent(
      event,
      () => _eventStream(
        'broadcast',
        ChannelFilter(event: event),
        (payload) => _broadcastMessage(
          jsonObject(payload, description: 'the broadcast payload'),
        ),
      ),
    );
  }

  /// The broadcasts of [event] on this channel, with payloads of type [T].
  ///
  /// Listen with [TypedBroadcast.stream], and send with [TypedBroadcast.send]
  /// or [TypedBroadcast.httpSend]. The event name and the payload type both
  /// come from [event], so a payload of the wrong type does not compile.
  ///
  /// ```dart
  /// final cursors = channel.broadcast(cursorEvent);
  /// cursors.stream().listen(
  ///   (message) => print('cursor moved to ${message.payload.x}'),
  ///   onError: (Object error) => print('unreadable cursor: $error'),
  /// );
  /// channel.subscribe();
  ///
  /// await cursors.send(const Cursor(30));
  /// ```
  TypedBroadcast<T> broadcast<T>(BroadcastEvent<T> event) =>
      TypedBroadcast._(this, event);

  static const _broadcastEnvelopeKeys = {'type', 'event', 'meta'};
  static const _v2ReservedBroadcastKeys = {
    ..._broadcastEnvelopeKeys,
    'payload',
    'ids',
    'persist',
  };

  /// Reads a received broadcast, or returns `null` for one without an event
  /// name.
  static BroadcastMessage? _broadcastMessage(Map<String, dynamic> message) {
    final event = message['event'];
    if (event is! String) {
      return null;
    }
    final data = message.containsKey('payload')
        ? message['payload']
        : {
            for (final MapEntry(:key, :value) in message.entries)
              if (!_broadcastEnvelopeKeys.contains(key)) key: value,
          };
    final meta = switch (message['meta']) {
      final Map<String, dynamic> object => object,
      _ => const <String, dynamic>{},
    };
    return BroadcastMessage(
      event: event,
      payload: switch (data) {
        final Uint8List bytes => BinaryBroadcastPayload(bytes),
        _ => JsonBroadcastPayload(data),
      },
      id: switch (meta['id']) {
        final String id => id,
        _ => null,
      },
      isReplayed: meta['replayed'] == true,
    );
  }

  /// Emits whenever the presence state of the channel is synced.
  ///
  /// ```dart
  /// final channel = supabase.channel('my_channel');
  /// channel.onPresenceSync.listen((payload) {
  ///   print('Synced presence state: ${channel.presenceState()}');
  /// });
  /// channel.subscribe();
  /// ```
  ///
  /// Throws a [StateError] when first read on a channel that is joining,
  /// joined or waiting to rejoin with presence off. Read it before
  /// [subscribe], set [RealtimeChannelConfig.presenceEnabled], or [track]
  /// first.
  Stream<RealtimePresenceSyncPayload> get onPresenceSync {
    return _presenceSyncStream ??= _presenceStream(
      PresenceEvent.sync,
      RealtimePresenceSyncPayload.fromJson,
    );
  }

  /// Emits whenever clients join the presence state of the channel.
  ///
  /// ```dart
  /// final channel = supabase.channel('my_channel');
  /// channel.onPresenceJoin.listen((payload) {
  ///   print('Newly joined presences: ${payload.newPresences}');
  /// });
  /// channel.subscribe();
  /// ```
  ///
  /// Throws a [StateError] when first read on a channel that is joining,
  /// joined or waiting to rejoin with presence off. Read it before
  /// [subscribe], set [RealtimeChannelConfig.presenceEnabled], or [track]
  /// first.
  Stream<RealtimePresenceJoinPayload> get onPresenceJoin {
    return _presenceJoinStream ??= _presenceStream(
      PresenceEvent.join,
      RealtimePresenceJoinPayload.fromJson,
    );
  }

  /// Emits whenever clients leave the presence state of the channel.
  ///
  /// ```dart
  /// final channel = supabase.channel('my_channel');
  /// channel.onPresenceLeave.listen((payload) {
  ///   print('Newly left presences: ${payload.leftPresences}');
  /// });
  /// channel.subscribe();
  /// ```
  ///
  /// Throws a [StateError] when first read on a channel that is joining,
  /// joined or waiting to rejoin with presence off. Read it before
  /// [subscribe], set [RealtimeChannelConfig.presenceEnabled], or [track]
  /// first.
  Stream<RealtimePresenceLeavePayload> get onPresenceLeave {
    return _presenceLeaveStream ??= _presenceStream(
      PresenceEvent.leave,
      RealtimePresenceLeavePayload.fromJson,
    );
  }

  /// Creates the stream backing one of the presence getters.
  ///
  /// Throws a [StateError] on a channel that is joining, joined or waiting to
  /// rejoin with presence off, since the server would never send it presence
  /// events. A track that succeeded on the current join turns presence on
  /// until the next rejoin, and a rejected join accepts listeners for its
  /// retry.
  Stream<T> _presenceStream<T extends Object>(
    PresenceEvent event,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    final acceptsListener = switch (_state) {
      ChannelState.joining || ChannelState.joined => _hasPresence,
      ChannelState.errored => _isJoinRejected || _joinsWithPresence,
      ChannelState.closed || ChannelState.leaving => true,
    };
    if (!acceptsListener) {
      throw StateError(
        'cannot add presence listeners to $topic after `subscribe()` when '
        'presence is off. Add them before `subscribe()`, set '
        '`RealtimeChannelConfig.presenceEnabled`, or call `track()` first.',
      );
    }
    return _eventStream(
      'presence',
      ChannelFilter(event: event.name),
      (payload) =>
          fromJson(jsonObject(payload, description: 'the presence payload')),
    );
  }

  /// Emits realtime `system` events.
  ///
  /// Opt in to the replication-ready notification with
  /// [RealtimeChannelConfig.replicationReady] when creating the channel, then
  /// watch for `status == 'ok'` to know the Postgres replication connection is
  /// ready.
  ///
  /// ```dart
  /// final channel = supabase.channel(
  ///   'room1',
  ///   options: const RealtimeChannelConfig(replicationReady: true),
  /// );
  /// channel.onSystemEvents.listen((payload) {
  ///   if (payload.extension == 'system' && payload.status == 'ok') {
  ///     print('Replication connection is ready: ${payload.message}');
  ///   }
  /// });
  /// channel.subscribe();
  /// ```
  Stream<RealtimeSystemPayload> get onSystemEvents {
    return _systemEventsStream ??= _eventStream(
      'system',
      const ChannelFilter(),
      (payload) => payload is Map
          ? RealtimeSystemPayload.fromJson(
              jsonObject(payload, description: 'the system payload'),
            )
          : null,
    );
  }

  /// Registers a binding that forwards matching events into a broadcast
  /// stream.
  ///
  /// [transform] converts the raw payload into the emitted value; returning
  /// `null` drops the event. The controller is tracked so it can be closed
  /// when the channel closes.
  Stream<T> _eventStream<T extends Object>(
    String type,
    ChannelFilter filter,
    T? Function(Object? payload) transform,
  ) {
    final controller = StreamController<T>.broadcast();

    // Once a subscribed channel has closed it cannot be joined again, and the
    // one-shot cleanup that completes the event streams has already run, so
    // hand out an already-closed stream instead of one that never completes.
    if (_joinedOnce && isClosed) {
      unawaited(controller.close());
      return controller.stream;
    }

    onEvents(type, filter, (payload, _) {
      final value = transform(payload);
      if (value != null && !controller.isClosed) {
        controller.add(value);
      }
    });
    _eventControllers.add(controller);
    return controller.stream;
  }

  /// Registers [callback] for events of [type] matching [filter].
  @internal
  RealtimeChannel onEvents(
    String type,
    ChannelFilter filter,
    BindingCallback callback,
  ) {
    final typeLower = type.toLowerCase();

    if (_joinedOnce && typeLower == 'postgres_changes') {
      throw StateError(
        'cannot add `$typeLower` callbacks for $topic after `subscribe()`.',
      );
    }

    (_bindings[typeLower] ??= []).add(Binding(typeLower, filter, callback));

    return this;
  }

  /// Removes bindings of [type] registered with a matching [filter].
  @internal
  RealtimeChannel off(String type, ChannelFilter filter) {
    final typeLower = type.toLowerCase();

    final remaining = [
      for (final binding in _bindings[typeLower] ?? <Binding>[])
        if (binding.filter != filter) binding,
    ];
    if (remaining.isEmpty) {
      _bindings.remove(typeLower);
    } else {
      _bindings[typeLower] = remaining;
    }
    return this;
  }

  /// The event types that have at least one binding registered.
  @internal
  @visibleForTesting
  Iterable<String> get bindingTypes => _bindings.keys;

  /// Returns `true` if the socket is connected and the channel has been joined.
  @internal
  bool get canPush {
    return socket.isConnected && isJoined;
  }

  /// Sends [event] with [payload] over the channel.
  @internal
  Push push(
    ChannelEvent event,
    Map<String, dynamic> payload, [
    Duration? timeout,
  ]) {
    if (!_joinedOnce) {
      throw StateError(
        "tried to push '${event.eventName()}' to '$topic' before joining. "
        "Use channel.subscribe() before pushing events",
      );
    }
    final pushEvent = Push(this, event, payload, timeout ?? _timeout);
    if (canPush) {
      pushEvent.send();
    } else {
      pushEvent.startTimeout();
      // A push that timed out is never sent, so it does not wait for the join.
      pushEvent.receive(
        PushStatus.timeout,
        (_) => _pushBuffer.remove(pushEvent),
      );
      _pushBuffer.add(pushEvent);
    }

    return pushEvent;
  }

  /// Sends a broadcast message explicitly via REST API.
  ///
  /// This method always uses the REST API endpoint regardless of WebSocket
  /// connection state, so it is the way to broadcast without subscribing to
  /// the channel first. Use [httpSendBinary] to send bytes.
  ///
  /// [payload] is sent as JSON. Receivers get it as the [JsonBroadcastPayload]
  /// of the [BroadcastMessage] emitted by [onBroadcast], the same as messages
  /// sent with [sendBroadcastMessage].
  ///
  /// [event] is the name of the broadcast event.
  /// [timeout] bounds the whole call, including resolving the access token,
  /// and defaults to [RealtimeClient.timeout].
  /// [persist] stores the message so that it can be replayed, which requires
  /// a private channel.
  ///
  /// Requires a Realtime server running v2.97.0 or newer.
  ///
  /// Returns a [Future] that resolves when the message is sent successfully.
  /// It throws a [RealtimeApiException] when the endpoint rejects the message,
  /// a [RealtimeTransportException] when the call does not complete within
  /// [timeout], and an [AccessTokenException] when
  /// [RealtimeClient.customAccessToken] throws or does not complete within
  /// [RealtimeClient.timeout]. It throws a [RealtimeException] without
  /// sending anything when [persist] is set on a channel that is not private.
  ///
  /// ```dart
  /// try {
  ///   await channel.httpSend(
  ///     event: 'cursor-pos',
  ///     payload: {'x': 123, 'y': 456},
  ///   );
  /// } catch (error) {
  ///   print('Failed to send message: $error');
  /// }
  /// ```
  Future<void> httpSend({
    required String event,
    required Map<String, dynamic> payload,
    Duration? timeout,
    BroadcastPersistence? persist,
  }) async {
    await _httpSend(
      event: event,
      body: json.encode(payload),
      contentType: HttpMediaType.json,
      timeout: timeout,
      persist: persist,
    );
  }

  /// Sends [bytes] as a broadcast message via REST API, with the
  /// `application/octet-stream` content type.
  ///
  /// Receivers get the bytes as the [BinaryBroadcastPayload] of the
  /// [BroadcastMessage] emitted by [onBroadcast]. Everything else works as
  /// for [httpSend].
  ///
  /// ```dart
  /// await channel.httpSendBinary(
  ///   event: 'file',
  ///   bytes: Uint8List.fromList([1, 2, 3]),
  /// );
  /// ```
  Future<void> httpSendBinary({
    required String event,
    required Uint8List bytes,
    Duration? timeout,
    BroadcastPersistence? persist,
  }) async {
    await _httpSend(
      event: event,
      body: bytes,
      contentType: HttpMediaType.octetStream,
      timeout: timeout,
      persist: persist,
    );
  }

  Future<void> _httpSend({
    required String event,
    required Object body,
    required HttpMediaType contentType,
    Duration? timeout,
    BroadcastPersistence? persist,
  }) async {
    if (persist != null && !config.private) {
      throw _persistOnPublicChannel;
    }

    final query = {
      if (config.private) 'private': 'true',
      ...?persist?.toQueryParameters(),
    };
    final url = Uri.parse(
      '$broadcastEndpointUrl/${Uri.encodeComponent(subTopic)}/events/'
      '${Uri.encodeComponent(event)}',
    ).replace(queryParameters: query.isEmpty ? null : query);

    final request = Request(HttpMethod.post.value, url)
      ..headers.addAll(_broadcastHeaders)
      ..headers[HttpHeader.contentType] = contentType.value;
    switch (body) {
      case final String text:
        request.body = text;
      case final List<int> bytes:
        request.bodyBytes = bytes;
    }

    final callTimeout = timeout ?? _timeout;
    var timedOut = false;
    Future<Response> authorizeAndSend() async {
      final accessToken = await resolveAccessToken(socket.resolveAccessToken);
      if (timedOut) {
        throw TimeoutException(null, callTimeout);
      }
      if (accessToken != null) {
        request.headers[HttpHeader.authorization] = 'Bearer $accessToken';
      }
      return Response.fromStream(await request.sendWith(socket.httpClient));
    }

    final Response response;
    try {
      response = await authorizeAndSend().timeout(
        callTimeout,
        onTimeout: () {
          timedOut = true;
          throw TimeoutException(
            'httpSend() did not complete within $callTimeout',
            callTimeout,
          );
        },
      );
    } on SupabaseException {
      rethrow;
    } on Exception catch (error) {
      throw RealtimeTransportException(
        'Request failed: ${loggableErrorText(error)}',
        traceId: request.headers.traceId,
        cause: error,
      );
    }

    if (response.statusCode == 202) {
      return;
    }

    final requestId = response.headers.requestId;
    final traceId = request.headers.traceId;
    throw RealtimeApiException(
      switch (tryDecodeJsonObject(response.body)) {
        {'error': final String message} ||
        {'message': final String message} => message,
        _ when response.statusCode == 404 =>
          'httpSend() requires Realtime server v2.97.0 or newer; the endpoint '
              'returned 404. Update your Supabase CLI to a recent version, or '
              'upgrade the Realtime server in your self-hosted setup.',
        _ => response.reasonPhrase ?? 'HTTP ${response.statusCode}',
      },
      statusCode: response.statusCode,
      requestId: requestId,
      traceId: traceId,
      headers: response.headers,
      body: response.body,
    );
  }

  static const _persistOnPublicChannel = RealtimeException(
    'Cannot store a broadcast message on a public channel. Set '
    'RealtimeChannelConfig.private to persist it.',
  );

  /// Sends a realtime broadcast message over the WebSocket.
  ///
  /// The channel has to be subscribed first, otherwise this throws. Use
  /// [httpSend] to broadcast over the REST API without subscribing, and
  /// [sendBinaryBroadcastMessage] to send bytes.
  ///
  /// [payload] is sent as JSON. Receivers get it as the [JsonBroadcastPayload]
  /// of the [BroadcastMessage] emitted by [onBroadcast], the same as messages
  /// sent with [httpSend], from the database or from other Supabase clients.
  /// With [RealtimeChannelConfig.v2BroadcastCompatibility], the entries of
  /// [payload] are also sent next to `type` and `event`, except for the
  /// reserved keys listed there, which are only sent under `payload`.
  ///
  /// [persist] stores the message so that it can be replayed, which requires
  /// a private channel without
  /// [RealtimeChannelConfig.v2BroadcastCompatibility], otherwise this throws a
  /// [RealtimeException] without sending anything. Set
  /// [RealtimeChannelConfig.ack] to learn whether the
  /// message was stored: the server then answers with
  /// [ChannelResponse.persistenceUnauthorized],
  /// [ChannelResponse.persistenceFailed] or
  /// [ChannelResponse.persistenceInvalidExpiry] when it was not.
  ///
  /// ```dart
  /// await channel.sendBroadcastMessage(
  ///   event: 'cursor-pos',
  ///   payload: {'x': 123, 'y': 456},
  /// );
  /// ```
  Future<ChannelResponse> sendBroadcastMessage({
    required String event,
    required Map<String, dynamic> payload,
    BroadcastPersistence? persist,
  }) {
    if (persist != null && config.v2BroadcastCompatibility) {
      return Future.error(
        const RealtimeException(
          'Cannot store a broadcast message with '
          'RealtimeChannelConfig.v2BroadcastCompatibility, since the stored '
          'message only holds the payload that v3 clients read.',
        ),
      );
    }
    return send(
      type: RealtimeListenType.broadcast,
      event: event,
      payload: {
        if (config.v2BroadcastCompatibility)
          for (final MapEntry(:key, :value) in payload.entries)
            if (!_v2ReservedBroadcastKeys.contains(key)) key: value,
        'payload': payload,
      },
      persist: persist,
    );
  }

  /// Sends [bytes] as a realtime broadcast message in a WebSocket binary
  /// frame.
  ///
  /// Receivers get the bytes as the [BinaryBroadcastPayload] of the
  /// [BroadcastMessage] emitted by [onBroadcast]. Everything else works as
  /// for [sendBroadcastMessage]. Use [httpSendBinary] to send bytes without
  /// subscribing.
  ///
  /// ```dart
  /// await channel.sendBinaryBroadcastMessage(
  ///   event: 'file',
  ///   bytes: Uint8List.fromList([1, 2, 3]),
  /// );
  /// ```
  Future<ChannelResponse> sendBinaryBroadcastMessage({
    required String event,
    required Uint8List bytes,
    BroadcastPersistence? persist,
  }) {
    return send(
      type: RealtimeListenType.broadcast,
      event: event,
      payload: {'payload': bytes},
      persist: persist,
    );
  }

  /// Sends a `postgres_changes`, broadcast, or presence message over the
  /// channel, resolving once the server acknowledges, rejects, or times out.
  ///
  /// A broadcast sent without requesting an acknowledgement (the default)
  /// resolves with [ChannelResponse.ok] once it is written to the socket
  /// instead of waiting for the server. Until the channel is joined it is
  /// buffered, and resolves with [ChannelResponse.timedOut] if the join takes
  /// longer than the timeout. A message on a channel that is leaving or has
  /// closed resolves with [ChannelResponse.error] without being sent, as does
  /// a buffered one when the channel closes. A presence message is never
  /// buffered: it resolves with [ChannelResponse.error] without being sent
  /// unless the channel is joined.
  ///
  /// With the built-in codec, a payload that cannot be encoded, for example
  /// one holding a [DateTime], completes the future with the encode error
  /// instead of being dropped.
  @internal
  Future<ChannelResponse> send({
    required RealtimeListenType type,
    String? event,
    required Map<String, dynamic> payload,
    Duration? timeout,
    BroadcastPersistence? persist,
  }) {
    if (persist != null && !config.private) {
      return Future.error(_persistOnPublicChannel);
    }

    if (_joinedOnce && (isLeaving || isClosed)) {
      return Future.value(ChannelResponse.error);
    }

    final completer = Completer<ChannelResponse>();

    final message = <String, dynamic>{
      ...payload,
      'type': type.channelEvent.eventName(),
      'event': ?event,
      'persist': ?persist?.toJson(),
    };

    if (socket.encode == null) {
      try {
        const Serializer().encode(
          RealtimeMessage.outgoing(
            topic: topic,
            event: type.channelEvent,
            payload: message,
          ),
        );
      } catch (error, stackTrace) {
        return Future.error(error, stackTrace);
      }
    }

    if (type == RealtimeListenType.presence && !canPush) {
      return Future.value(ChannelResponse.error);
    }

    final isUnacknowledgedBroadcast =
        type == RealtimeListenType.broadcast && !config.ack;
    final sendsImmediately = canPush;

    final Push push;
    try {
      push = this.push(type.channelEvent, message, timeout ?? _timeout);
    } catch (error, stackTrace) {
      return Future.error(error, stackTrace);
    }

    void complete(ChannelResponse response) {
      _presencePushes.remove(push);
      if (!completer.isCompleted) {
        completer.complete(response);
      }
    }

    if (isUnacknowledgedBroadcast) {
      // No reply will arrive, so the reply binding and the timeout are only
      // kept while the message waits in the buffer.
      void completeSent() {
        push.destroy();
        complete(ChannelResponse.ok);
      }

      if (sendsImmediately) {
        completeSent();
        return completer.future;
      }
      push.onSent = completeSent;
    }

    push
      ..receive(PushStatus.ok, (_) => complete(ChannelResponse.ok))
      ..receive(
        PushStatus.error,
        (response) => complete(
          persist == null
              ? ChannelResponse.error
              : _persistenceResponse(response),
        ),
      )
      ..receive(PushStatus.timeout, (_) => complete(ChannelResponse.timedOut));

    if (type == RealtimeListenType.presence) {
      _presencePushes.add(push);
    }

    return completer.future;
  }

  static ChannelResponse _persistenceResponse(Object? response) {
    final code = response is Map ? response['error'] : null;
    return switch (code) {
      'persistence_unauthorized' => ChannelResponse.persistenceUnauthorized,
      'persistence_failed' => ChannelResponse.persistenceFailed,
      'persistence_invalid_ttl' => ChannelResponse.persistenceInvalidExpiry,
      _ => ChannelResponse.error,
    };
  }

  Map<String, String> get _broadcastHeaders => {
    if (socket.parameters['apikey'] != null)
      HttpHeader.apiKey: socket.parameters['apikey']!,
    ...socket.headers,
  };

  /// Sends [accessToken] with the next join, and [version] as the client
  /// version when given.
  @internal
  void updateJoinAccessToken(String accessToken, {String? version}) {
    _joinAccessToken = accessToken;
    _joinVersion = version ?? _joinVersion;
  }

  /// Leaves the channel
  ///
  /// Unsubscribes from server events, and instructs channel to terminate on
  /// server. Triggers onClose() hooks.
  ///
  /// Resolves once the leave is sent, without waiting for the server to
  /// acknowledge it, so the result is normally [ChannelResponse.ok]. The
  /// channel is closed and removed from [RealtimeClient.channels] by then.
  /// Its presence state is cleared: [onPresenceLeave] reports every presence
  /// it held, then [onPresenceSync] the empty state.
  /// ```dart
  /// final response = await channel.unsubscribe();
  /// print(response); // ChannelResponse.ok
  /// ```
  Future<ChannelResponse> unsubscribe([Duration? timeout]) {
    _state = ChannelState.leaving;
    void onClose() {
      realtimeLogger.fine('Channel leave: $topic');
      _presence.clear();
      trigger(ChannelEvent.close.eventName(), 'leave', joinRef);
    }

    // Destroy joinPush to avoid connection timeouts during unsubscription phase
    _joinPush.destroy();

    final completer = Completer<ChannelResponse>();

    final leavePush = Push(this, ChannelEvent.leave, {}, timeout ?? _timeout);

    leavePush
        .receive(PushStatus.ok, (_) {
          onClose();
          if (!completer.isCompleted) {
            completer.complete(ChannelResponse.ok);
          }
        })
        .receive(PushStatus.timeout, (_) {
          if (!completer.isCompleted) {
            onClose();
          }
          completer.complete(ChannelResponse.timedOut);
        })
        .receive(PushStatus.error, (_) {
          onClose();
          if (!completer.isCompleted) {
            completer.complete(ChannelResponse.error);
          }
        });

    // Without a connection the server has already dropped the channel, and a
    // buffered leave would reach it after a newer join on the same topic.
    if (socket.isConnected) {
      leavePush.send();
    } else {
      leavePush.startTimeout();
    }

    if (!canPush) {
      leavePush.trigger(PushStatus.ok, {});
    }

    return completer.future;
  }

  /// Whether this channel's [topic] matches [otherTopic].
  @internal
  bool isMember(String? otherTopic) {
    return topic == otherTopic;
  }

  /// The reference of [joinPush].
  @internal
  String get joinRef => _joinPush.ref;

  /// Resends [joinPush] to tell the server we join this channel again and
  /// marks the channel as [ChannelState.joining].
  @internal
  void rejoin([Duration? timeout]) {
    if (isLeaving) {
      return;
    }
    _state = ChannelState.joining;
    _hasPresence = _joinsWithPresence;
    _joinPush.resend(_joinTimeout(timeout ?? _timeout));
  }

  /// [timeout], raised to outlast the server's wait for the Postgres changes
  /// subscription and the backoff it takes before rejecting the join, so
  /// that its rejection arrives before the join times out.
  Duration _joinTimeout(Duration timeout) {
    if (!config.waitForPostgresChanges ||
        (_bindings['postgres_changes'] ?? []).isEmpty) {
      return timeout;
    }
    final waitTimeout =
        (config.postgresChangesWaitTimeout ??
            RealtimeConstants.defaultPostgresChangesWaitTimeout) +
        RealtimeConstants.postgresChangesWaitErrorGrace;
    return waitTimeout > timeout ? waitTimeout : timeout;
  }

  /// Closes this channel without sending a leave, for a client that is being
  /// disposed and closes the socket the channel was joined on.
  @internal
  void closeOnDispose() {
    _state = ChannelState.leaving;
    _joinPush.destroy();
    trigger(ChannelEvent.close.eventName(), 'leave', joinRef);
  }

  /// Marks a subscribed channel as errored without reporting an error, so
  /// that the client rejoins it on its next connection, after
  /// [RealtimeClient.disconnect] closed the one it was joined on.
  ///
  /// Cancels the pending join reply and the rejoin backoff, since neither can
  /// complete until the client connects again.
  @internal
  void markForRejoin() {
    if (!isJoined && !isJoining && !isErrored) {
      return;
    }
    _joinPush.destroy();
    _rejoinTimer.reset();
    _state = ChannelState.errored;
    _failPresencePushes();
  }

  /// Dispatches an incoming [type] event with [payload] to every matching
  /// binding registered through [onEvents].
  ///
  /// A `system`, `presence_state` or `presence_diff` event whose
  /// [messageJoinRef] belongs to an earlier join of this topic is dropped.
  @internal
  void trigger(
    String type, [
    Object? payload,
    String? ref,
    String? messageJoinRef,
  ]) {
    final typeLower = type.toLowerCase();

    if (const {
          'system',
          'presence_state',
          'presence_diff',
        }.contains(typeLower) &&
        messageJoinRef != null &&
        messageJoinRef != joinRef) {
      return;
    }

    final events = [
      ChannelEvent.close,
      ChannelEvent.error,
      ChannelEvent.leave,
      ChannelEvent.join,
    ].map((e) => e.eventName()).toSet();

    if (ref != null && events.contains(typeLower) && ref != joinRef) {
      return;
    }

    if (const ['insert', 'update', 'delete'].contains(typeLower)) {
      final bindings = (_bindings['postgres_changes'] ?? <Binding>[])
          .where(
            (bind) =>
                bind.filter.event == '*' ||
                bind.filter.event?.toLowerCase() == typeLower,
          )
          .toList();
      if (bindings.isEmpty) {
        return;
      }
      final enrichedPayload = getEnrichedPayload(
        jsonObject(payload, description: 'the $typeLower payload'),
      );
      for (final bind in bindings) {
        bind.callback(enrichedPayload, ref);
      }
      return;
    }

    final bindings = (_bindings[typeLower] ?? <Binding>[]).where((bind) {
      if (!const [
        'broadcast',
        'presence',
        'postgres_changes',
      ].contains(typeLower)) {
        return true;
      }
      final bindEvent = bind.filter.event?.toLowerCase();
      final bindId = bind.id;
      if (bindId != null) {
        final changes = jsonObject(
          payload,
          description: 'the $typeLower payload',
        );
        final ids = changes.field<List<dynamic>?>('ids');
        if (ids?.contains(bindId) != true) {
          return false;
        }
        if (bindEvent == '*') {
          return true;
        }
        final data = changes.field<Map<String, dynamic>?>('data');
        return bindEvent == data?.field<String?>('type')?.toLowerCase();
      }
      if (bindEvent == '*') {
        return true;
      }
      final event = payload == null
          ? null
          : jsonObject(
              payload,
              description: 'the $typeLower payload',
            ).field<String?>('event');
      return bindEvent == event?.toLowerCase();
    }).toList();
    if (bindings.isEmpty) {
      return;
    }
    final dispatchedPayload =
        typeLower == 'postgres_changes' &&
            payload is Map<String, dynamic> &&
            payload.containsKey('ids')
        ? getEnrichedPayload(payload)
        : payload;
    for (final bind in bindings) {
      bind.callback(dispatchedPayload, ref);
    }
  }

  /// The event name a reply to the push referenced by [ref] is sent under.
  @internal
  String replyEventName(String? ref) {
    return 'chan_reply_$ref';
  }

  /// The current state of the channel.
  ///
  /// Listen to [onStatusChange] to be told when the subscription changes.
  ChannelState get state => _state;

  /// Whether the channel has been closed.
  @internal
  bool get isClosed => _state == ChannelState.closed;

  /// Whether the channel is in an errored state.
  @internal
  bool get isErrored => _state == ChannelState.errored;

  /// Whether the channel is joined and receiving events.
  @internal
  bool get isJoined => _state == ChannelState.joined;

  /// Whether a join request is in flight.
  @internal
  bool get isJoining => _state == ChannelState.joining;

  /// Whether the channel is in the process of leaving.
  @internal
  bool get isLeaving => _state == ChannelState.leaving;
}

/// A [BroadcastEvent] bound to a [RealtimeChannel], returned by
/// [RealtimeChannel.broadcast].
final class TypedBroadcast<T> {
  const TypedBroadcast._(this._channel, this._event);

  final RealtimeChannel _channel;
  final BroadcastEvent<T> _event;

  /// The broadcasts of the event, like [RealtimeChannel.onBroadcast] with
  /// each payload decoded through [BroadcastEvent.fromJson].
  ///
  /// A message whose payload is not a JSON object, or that `fromJson` throws
  /// on, arrives as an error event and the stream keeps going, so one bad
  /// message from another client does not stop the listener. Pass `onError`
  /// to [Stream.listen] to handle it, since without one the error goes to the
  /// uncaught error handler of the zone.
  Stream<TypedBroadcastMessage<T>> stream() {
    return _channel
        .onBroadcast(event: _event.name)
        .map(
          (message) => TypedBroadcastMessage(
            event: message.event,
            payload: switch (message.payload) {
              JsonBroadcastPayload(value: final Map<String, dynamic> json) =>
                _event.fromJson(json),
              final payload => throw FormatException(
                'Expected the payload of the "${message.event}" broadcast to '
                'be a JSON object, got $payload',
              ),
            },
            id: message.id,
            isReplayed: message.isReplayed,
          ),
        );
  }

  /// Sends [payload] over the WebSocket, encoded with
  /// [BroadcastEvent.toJson].
  ///
  /// Works and fails as [RealtimeChannel.sendBroadcastMessage] does.
  Future<ChannelResponse> send(
    T payload, {
    BroadcastPersistence? persist,
  }) => Future.sync(
    () => _channel.sendBroadcastMessage(
      event: _event.name,
      payload: _event.toJson(payload),
      persist: persist,
    ),
  );

  /// Sends [payload] over the REST API, encoded with [BroadcastEvent.toJson],
  /// so the channel does not have to be subscribed.
  ///
  /// Works and fails as [RealtimeChannel.httpSend] does.
  Future<void> httpSend(
    T payload, {
    Duration? timeout,
    BroadcastPersistence? persist,
  }) => Future.sync(
    () => _channel.httpSend(
      event: _event.name,
      payload: _event.toJson(payload),
      timeout: timeout,
      persist: persist,
    ),
  );
}
