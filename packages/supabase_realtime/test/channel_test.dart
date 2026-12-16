import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' show ClientException;
import 'package:http/testing.dart';
import 'package:supabase_common/supabase_common.dart' show AccessTokenException;
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_realtime/src/push.dart';
import 'package:supabase_realtime/src/types.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  late RealtimeClient socket;
  late RealtimeChannel channel;

  const defaultRef = '1';

  test('channel should be initially closed', () {
    final localChannel = RealtimeChannel('topic', RealtimeClient('endpoint'));
    expect(localChannel.isClosed, isTrue);
    localChannel.rejoin(const Duration(seconds: 5));
    expect(localChannel.isJoining, isTrue);
  });

  group('constructor', () {
    setUp(() {
      socket = RealtimeClient('', timeout: const Duration(milliseconds: 1234));
      channel = RealtimeChannel(
        'topic',
        socket,
        config: RealtimeChannelConfig(),
      );
    });

    test('sets defaults', () {
      expect(channel.isClosed, isTrue);
      expect(channel.topic, 'topic');
      expect(channel.joinPush.payload, {
        'config': {
          'broadcast': {'ack': false, 'self': false},
          'presence': {'key': '', 'enabled': false},
          'postgres_changes': <Object>[],
          'private': false,
        },
      });
      expect(channel.socket, socket);
    });

    test('sets up joinPush object with private defined', () {
      channel = RealtimeChannel(
        'topic',
        socket,
        config: RealtimeChannelConfig(
          private: true,
        ),
      );
      final Push joinPush = channel.joinPush;

      expect(joinPush.payload, {
        'config': {
          'broadcast': {'ack': false, 'self': false},
          'presence': {'key': '', 'enabled': false},
          'postgres_changes': <Object>[],
          'private': true,
        },
      });
    });

    test('sends the replay start in milliseconds since the epoch', () {
      channel = RealtimeChannel(
        'topic',
        socket,
        config: RealtimeChannelConfig(
          replay: ReplayOption(
            since: DateTime.utc(2026, 1, 2, 3, 4, 5, 6),
            limit: 10,
          ),
        ),
      );

      expect(channel.joinPush.payload['config']['broadcast']['replay'], {
        'since': 1767323045006,
        'limit': 10,
      });
    });

    test('forwards broadcast.replication_ready when opted in', () {
      channel = RealtimeChannel(
        'topic',
        socket,
        config: RealtimeChannelConfig(replicationReady: true),
      );

      expect(channel.joinPush.payload, {
        'config': {
          'broadcast': {
            'ack': false,
            'self': false,
            'replication_ready': true,
          },
          'presence': {'key': '', 'enabled': false},
          'postgres_changes': <Object>[],
          'private': false,
        },
      });
    });
  });

  group('waitForPostgresChanges', () {
    setUp(() {
      socket = RealtimeClient('', timeout: const Duration(seconds: 10));
    });

    RealtimeChannel waitingChannel({
      bool wait = true,
      Duration? waitTimeout,
      bool listen = true,
    }) {
      final waiting = RealtimeChannel(
        'topic',
        socket,
        config: RealtimeChannelConfig(
          waitForPostgresChanges: wait,
          postgresChangesWaitTimeout: waitTimeout,
        ),
      );
      if (listen) {
        waiting.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'todos',
        );
      }
      return waiting;
    }

    test('is not sent when off', () {
      final payload = waitingChannel(wait: false).joinPush.payload;

      expect(payload['config'], isNot(contains('postgres_changes_options')));
    });

    test('sends wait and leaves the timeout to the server', () {
      final payload = waitingChannel().joinPush.payload;

      expect(payload['config']['postgres_changes_options'], {'wait': true});
    });

    test('sends the wait timeout in milliseconds', () {
      final payload = waitingChannel(
        waitTimeout: const Duration(seconds: 20),
      ).joinPush.payload;

      expect(payload['config']['postgres_changes_options'], {
        'wait': true,
        'timeout': 20000,
      });
    });

    test('extends the join timeout past the server default wait', () {
      final waiting = waitingChannel()..subscribe();

      expect(waiting.joinPush.timeout, const Duration(seconds: 25));
    });

    test('extends the join timeout past the configured wait', () {
      final waiting = waitingChannel(waitTimeout: const Duration(seconds: 20))
        ..subscribe();

      expect(waiting.joinPush.timeout, const Duration(seconds: 30));
    });

    test('keeps a longer subscribe timeout', () {
      final waiting = waitingChannel(waitTimeout: const Duration(seconds: 5))
        ..subscribe(const Duration(seconds: 40));

      expect(waiting.joinPush.timeout, const Duration(seconds: 40));
    });

    test('keeps the join timeout without postgres changes listeners', () {
      final waiting = waitingChannel(listen: false)..subscribe();

      expect(waiting.joinPush.timeout, const Duration(seconds: 10));
    });

    test('keeps the join timeout when off', () {
      final waiting = waitingChannel(wait: false)..subscribe();

      expect(waiting.joinPush.timeout, const Duration(seconds: 10));
    });
  });

  group('join', () {
    setUp(() {
      socket = RealtimeClient('wss://example.com/socket');
      channel = socket.channel('topic');
    });

    test('sets state to joining', () {
      channel.subscribe();

      expect(channel.isJoining, isTrue);
    });

    test('sets joinedOnce to true', () {
      expect(channel.joinedOnce, isFalse);

      channel.subscribe();

      expect(channel.joinedOnce, isTrue);
    });

    test('a second subscribe on a channel that has not closed does '
        'nothing', () {
      channel.subscribe();
      final joinRef = channel.joinRef;

      expect(channel.subscribe(), same(channel));
      expect(channel.joinRef, joinRef);
    });

    test('throws when subscribing a closed channel', () async {
      channel.subscribe();
      await channel.unsubscribe();

      expect(() => channel.subscribe(), throwsStateError);
    });

    test('can set timeout on joinPush', () {
      const newTimeout = Duration(milliseconds: 2000);
      final joinPush = channel.joinPush;

      expect(joinPush.timeout, RealtimeConstants.defaultTimeout);

      channel.subscribe(newTimeout);

      expect(joinPush.timeout, newTimeout);
    });

    test(
      'reports a declined join as a status change, not a stream error',
      () async {
        final changes = <RealtimeSubscribeStatusChange>[];
        final errors = <Object>[];
        channel.onStatusChange.listen(changes.add, onError: errors.add);
        channel.subscribe();

        channel.joinPush.trigger(PushStatus.error, {'reason': 'Unauthorized'});
        await Future<void>.delayed(Duration.zero);

        expect(errors, isEmpty);
        expect(
          changes,
          contains(
            isA<RealtimeSubscribeStatusChange>()
                .having(
                  (change) => change.status,
                  'status',
                  RealtimeSubscribeStatus.channelError,
                )
                .having(
                  (change) => change.error,
                  'error',
                  isA<RealtimeException>(),
                ),
          ),
        );
      },
    );

    test('moves out of joining when the server declines the join', () {
      channel.subscribe();
      expect(channel.state, ChannelState.joining);

      channel.joinPush.trigger(PushStatus.error, {'reason': 'Unauthorized'});

      expect(channel.state, ChannelState.errored);
    });
  });

  test(
    'a join reply keeps an access token resolution in flight',
    () async {
      final pendingToken = Completer<String?>();
      final localSocket = RealtimeClient(
        'wss://example.com/socket',
        parameters: {'apikey': 'api-key'},
        customAccessToken: () => pendingToken.future,
      );
      final localChannel = localSocket.channel('topic');
      localChannel.subscribe();

      final resolution = localSocket.setAccessToken(null);
      localChannel.joinPush.trigger(PushStatus.ok, {});
      pendingToken.complete('fresh-token');
      await resolution;

      expect(localSocket.accessToken, 'fresh-token');
    },
  );

  group('join with postgres_changes filter matching', () {
    setUp(() {
      socket = RealtimeClient('wss://example.com/socket');
      channel = socket.channel('topic');
    });

    test('rejects listening for an unknown event', () {
      expect(
        () => channel.onPostgresChanges(
          event: PostgresChangeEvent.unknown,
          schema: 'public',
        ),
        throwsArgumentError,
      );
    });

    test('matches changes against a binding id the server echoed back as a '
        'string', () async {
      final changes = channel
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'todos',
          )
          .first;
      channel.subscribe();
      final sentFilter =
          (channel.joinPush.payload['config']['postgres_changes'] as List)[0]
              as Map<String, dynamic>;
      channel.joinPush.trigger(PushStatus.ok, {
        'postgres_changes': [
          {...sentFilter, 'id': '7'},
        ],
      });

      channel.trigger('postgres_changes', {
        'ids': [7],
        'data': {
          'schema': 'public',
          'table': 'todos',
          'commit_timestamp': '2026-01-01T00:00:00Z',
          'type': 'INSERT',
          'columns': [
            {'name': 'id', 'type': 'int4'},
          ],
          'record': {'id': '1'},
        },
      });

      expect((await changes).newRecord, {'id': 1});
    });

    test('subscribes when the server echoes back an `in` filter with escaped '
        'quotes and backslashes', () async {
      RealtimeSubscribeStatus? status;
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'todos',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.inFilter,
          column: 'name',
          value: [r'a"b\c'],
        ),
      );

      channel.onStatusChange.listen((change) => status = change.status);
      channel.subscribe();

      final sentFilter =
          (channel.joinPush.payload['config']['postgres_changes'] as List)[0]
              as Map<String, dynamic>;
      expect(sentFilter['filter'], r'name=in.("a\"b\\c")');

      channel.joinPush.trigger(PushStatus.ok, {
        'postgres_changes': [
          {'id': 1, ...sentFilter},
        ],
      });
      await Future<void>.delayed(Duration.zero);

      expect(status, RealtimeSubscribeStatus.subscribed);
    });

    test('reports a channelError when the server echoes back a different '
        'filter', () async {
      RealtimeSubscribeStatus? status;
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'todos',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.inFilter,
          column: 'name',
          value: [r'a"b\c'],
        ),
      );

      Object? error;
      channel.onStatusChange.listen((change) {
        status = change.status;
        error = change.error;
      });
      channel.subscribe();

      final sentFilter =
          (channel.joinPush.payload['config']['postgres_changes'] as List)[0]
              as Map<String, dynamic>;

      channel.joinPush.trigger(PushStatus.ok, {
        'postgres_changes': [
          {...sentFilter, 'id': 1, 'filter': 'name=in.("a"b\\c")'},
        ],
      });
      await Future<void>.delayed(Duration.zero);

      expect(status, RealtimeSubscribeStatus.channelError);
      expect(
        error,
        isA<RealtimeException>().having(
          (exception) => exception.message,
          'message',
          contains('mismatch between server and client bindings'),
        ),
      );
    });

    test(
      'reports a channelError with the reason the server declined',
      () async {
        Object? error;
        channel.onStatusChange.listen((change) => error = change.error);
        channel.subscribe();

        channel.joinPush.trigger(PushStatus.error, {
          'reason': 'Unauthorized: token expired',
          'retryable': true,
        });
        await Future<void>.delayed(Duration.zero);

        expect(
          error,
          isA<RealtimeException>().having(
            (exception) => exception.message,
            'message',
            'Unauthorized: token expired',
          ),
        );
      },
    );

    test('sends the public schema when none is given', () {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        table: 'todos',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'id',
          value: 1,
        ),
      );

      channel.subscribe();

      final sentFilter =
          (channel.joinPush.payload['config']['postgres_changes'] as List)[0]
              as Map<String, dynamic>;
      expect(sentFilter['schema'], 'public');
    });

    test('forwards `select` columns in the join payload', () {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'users',
        select: ['id', 'first_name'],
      );

      channel.subscribe();

      final sentFilter =
          (channel.joinPush.payload['config']['postgres_changes'] as List)[0]
              as Map<String, dynamic>;
      expect(sentFilter['select'], ['id', 'first_name']);
    });

    test('joins multiple filters with commas as an AND condition', () {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'orders',
        filters: [
          PostgresChangeFilter(
            type: PostgresChangeFilterType.gt,
            column: 'amount',
            value: 100,
          ),
          PostgresChangeFilter(
            type: PostgresChangeFilterType.inFilter,
            column: 'status',
            value: ['open', 'pending'],
          ),
        ],
      );

      channel.subscribe();

      final sentFilter =
          (channel.joinPush.payload['config']['postgres_changes'] as List)[0]
              as Map<String, dynamic>;
      expect(sentFilter['filter'], 'amount=gt.100,status=in.(open,pending)');
    });
  });

  group('onError', () {
    setUp(() {
      socket = RealtimeClient('/socket');
      channel = socket.channel('topic');
      channel.subscribe();
    });

    test("sets state to 'errored'", () {
      expect(channel.isErrored, isFalse);

      channel.trigger('phx_error');

      expect(channel.isErrored, isTrue);
    });
  });

  group('onClose', () {
    setUp(() {
      socket = RealtimeClient('/socket');
      channel = socket.channel('topic');
      channel.subscribe();
    });

    test("sets state to 'closed'", () {
      expect(channel.isClosed, isFalse);

      channel.trigger('phx_close');

      expect(channel.isClosed, isTrue);
    });
  });

  group('onSystemEvents', () {
    setUp(() {
      socket = RealtimeClient('/socket');
      channel = socket.channel('topic');
    });

    test(
      'forwards a system error to the status stream as channelError',
      () async {
        RealtimeSubscribeStatus? status;
        Object? error;
        channel.onStatusChange.listen((change) {
          status = change.status;
          error = change.error;
        });
        channel.subscribe();

        channel.trigger('system', {
          'status': 'error',
          'message': 'Unable to subscribe to changes with given parameters',
        });
        await Future<void>.delayed(Duration.zero);

        expect(status, RealtimeSubscribeStatus.channelError);
        expect(
          error,
          isA<RealtimeException>().having(
            (exception) => exception.message,
            'message',
            'Unable to subscribe to changes with given parameters',
          ),
        );
      },
    );

    test(
      'falls back to a default message when the system error has none',
      () async {
        Object? error;
        channel.onStatusChange.listen((change) => error = change.error);
        channel.subscribe();

        channel.trigger('system', {'status': 'error'});
        await Future<void>.delayed(Duration.zero);

        expect(error, isA<Exception>());
        expect(
          error?.toString(),
          contains('postgres_changes subscription failed'),
        );
      },
    );

    test(
      'ignores a system error from a superseded join of the topic',
      () async {
        final statuses = <RealtimeSubscribeStatus>[];
        channel.onStatusChange.listen((change) => statuses.add(change.status));
        channel.subscribe();

        channel.trigger(
          'system',
          {'status': 'error', 'message': 'stale'},
          null,
          'superseded-join-ref',
        );
        await Future<void>.delayed(Duration.zero);

        expect(statuses, isNot(contains(RealtimeSubscribeStatus.channelError)));
      },
    );

    test('forwards a system error from the current join', () async {
      RealtimeSubscribeStatus? status;
      channel.onStatusChange.listen((change) => status = change.status);
      channel.subscribe();
      final currentJoinRef = channel.joinRef;

      channel.trigger(
        'system',
        {'status': 'error', 'message': 'current'},
        null,
        currentJoinRef,
      );
      await Future<void>.delayed(Duration.zero);

      expect(status, RealtimeSubscribeStatus.channelError);
    });

    test('does not surface a system ok event as an error', () async {
      RealtimeSubscribeStatus? status;
      channel.onStatusChange.listen((change) => status = change.status);
      channel.subscribe();

      channel.trigger('system', {
        'status': 'ok',
        'message': 'Subscribed to PostgreSQL',
      });
      await Future<void>.delayed(Duration.zero);

      expect(status, isNot(RealtimeSubscribeStatus.channelError));
    });

    test('emits a typed RealtimeSystemPayload', () async {
      RealtimeSystemPayload? received;
      channel.onSystemEvents.listen((payload) => received = payload);

      channel.trigger('system', {
        'extension': 'system',
        'status': 'ok',
        'message': 'Replication connection established',
        'channel': 'topic',
      });
      await Future<void>.delayed(Duration.zero);

      expect(received, isA<RealtimeSystemPayload>());
      expect(received!.extension, 'system');
      expect(received!.status, 'ok');
      expect(received!.message, 'Replication connection established');
      expect(received!.channel, 'topic');
    });
  });

  group('on', () {
    setUp(() {
      channel = RealtimeChannel('topic', RealtimeClient('endpoint'));
    });

    test('delivers a legacy insert event to every matching postgres changes '
        'stream', () async {
      final received = <PostgresChangePayload>[];
      channel
          .onPostgresChanges(event: PostgresChangeEvent.all, table: 'todos')
          .listen(received.add);
      channel
          .onPostgresChanges(event: PostgresChangeEvent.insert, table: 'todos')
          .listen(received.add);

      channel.trigger('insert', {
        'schema': 'public',
        'table': 'todos',
        'type': 'INSERT',
        'commit_timestamp': '2026-01-01T00:00:00Z',
        'columns': [
          {'name': 'id', 'type': 'int4'},
        ],
        'record': {'id': '1'},
      });
      await Future<void>.delayed(Duration.zero);

      expect(received, hasLength(2));
      for (final payload in received) {
        expect(payload.eventType, PostgresChangeEvent.insert);
        expect(payload.newRecord, {'id': 1});
      }
    });

    test('sets up callback for event', () {
      var callbackCalled = 0;
      channel.onEvents(
        'event',
        ChannelFilter(),
        (payload, ref) => callbackCalled++,
      );

      channel.trigger('event', {});
      expect(callbackCalled, 1);
    });

    test('other event callbacks are ignored', () {
      var eventCallbackCalled = 0;
      var otherEventCallbackCalled = 0;
      channel.onEvents(
        'event',
        ChannelFilter(),
        (payload, ref) => eventCallbackCalled++,
      );
      channel.onEvents(
        'otherEvent',
        ChannelFilter(),
        (payload, ref) => otherEventCallbackCalled++,
      );

      channel.trigger('event', {});
      expect(eventCallbackCalled, 1);
      expect(otherEventCallbackCalled, 0);
    });

    test('"*" bind all events', () {
      var callbackCalled = 0;
      channel.onEvents(
        'realtime',
        ChannelFilter(event: '*'),
        (payload, ref) => callbackCalled++,
      );

      channel.trigger('realtime', {'event': 'INSERT'});
      channel.trigger('realtime', {'event': 'UPDATE'});
      channel.trigger('realtime', {'event': 'DELETE'});
      expect(callbackCalled, 3);
    });
  });

  group('event stream reuse', () {
    setUp(() {
      socket = RealtimeClient('wss://example.com/socket');
      channel = socket.channel('topic');
    });

    test(
      'returns the same stream for identical postgres_changes arguments',
      () {
        final first = channel.onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'todos',
        );
        final second = channel.onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'todos',
        );
        final other = channel.onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'todos',
        );

        expect(identical(first, second), isTrue);
        expect(identical(first, other), isFalse);
      },
    );

    test('returns the same stream for the same broadcast event', () {
      final first = channel.onBroadcast(event: 'cursor');
      final second = channel.onBroadcast(event: 'cursor');
      final other = channel.onBroadcast(event: 'position');

      expect(identical(first, second), isTrue);
      expect(identical(first, other), isFalse);
    });

    test(
      'streams created after the channel closed complete immediately',
      () async {
        channel.subscribe();
        channel.trigger('phx_close');
        // Wait for the deferred controller cleanup to run.
        await Future<void>.delayed(Duration.zero);
        expect(channel.isClosed, isTrue);

        await expectLater(channel.onBroadcast(event: 'cursor'), emitsDone);
        await expectLater(channel.onPresenceSync, emitsDone);
      },
    );

    test('reused streams deliver events to every listener', () async {
      var firstEvents = 0;
      var secondEvents = 0;
      channel.onBroadcast(event: 'cursor').listen((_) => firstEvents++);
      channel.onBroadcast(event: 'cursor').listen((_) => secondEvents++);
      channel.subscribe();

      channel.trigger('broadcast', {
        'event': 'cursor',
        'payload': {'x': 1},
      });
      await Future<void>.delayed(Duration.zero);

      expect(firstEvents, 1);
      expect(secondEvents, 1);
    });
  });

  group('blocking listeners after subscribe', () {
    setUp(() {
      socket = RealtimeClient('wss://example.com/socket');
      channel = socket.channel('topic');
    });

    test('throws when adding postgres_changes listener while joining', () {
      channel.subscribe();
      expect(channel.isJoining, isTrue);

      expect(
        () => channel.onPostgresChanges(event: PostgresChangeEvent.all),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('cannot add `postgres_changes` callbacks'),
          ),
        ),
      );
    });

    test('throws when adding postgres_changes listener after join', () {
      channel.subscribe();
      channel.joinPush.trigger(PushStatus.ok, {});
      expect(channel.isJoined, isTrue);

      expect(
        () => channel.onPostgresChanges(event: PostgresChangeEvent.all),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('cannot add `postgres_changes` callbacks'),
          ),
        ),
      );
    });

    test('allows adding postgres_changes listener before subscribe', () {
      expect(
        () => channel.onPostgresChanges(event: PostgresChangeEvent.all),
        returnsNormally,
      );
    });

    test('does not block broadcast listeners after subscribe', () {
      channel.subscribe();
      expect(channel.isJoining, isTrue);

      expect(
        () => channel.onBroadcast(event: 'test'),
        returnsNormally,
      );
    });
  });

  group('off', () {
    setUp(() {
      socket = RealtimeClient('/socket');

      channel = socket.channel('topic');
    });

    test('removes all callbacks for event', () {
      var callBackEventCalled1 = 0;
      var callbackEventCalled2 = 0;
      var callbackOtherCalled = 0;

      channel.onEvents(
        'event',
        ChannelFilter(),
        (payload, ref) => callBackEventCalled1++,
      );
      channel.onEvents(
        'event',
        ChannelFilter(),
        (payload, ref) => callbackEventCalled2++,
      );
      channel.onEvents(
        'other',
        ChannelFilter(),
        (payload, ref) => callbackOtherCalled++,
      );

      channel.off('event', const ChannelFilter());

      channel.trigger('event', {}, defaultRef);
      channel.trigger('other', {}, defaultRef);

      expect(callBackEventCalled1, 0);
      expect(callbackEventCalled2, 0);
      expect(callbackOtherCalled, 1);
    });

    test('maintains type safety after off() - '
        'reproduces web hot restart issue', () {
      // This test reproduces the issue where .where().toList() returns
      // List<dynamic> on Flutter web during hot restart, causing a
      // TypeError when the result is assigned back to
      // Map<String, List<Binding>>

      // Add multiple bindings
      channel.onEvents(
        'postgres_changes',
        ChannelFilter(),
        (payload, ref) {},
      );
      channel.onEvents(
        'postgres_changes',
        ChannelFilter(),
        (payload, ref) {},
      );
      channel.onEvents(
        'broadcast',
        ChannelFilter(),
        (payload, ref) {},
      );

      // Call off() which internally uses .where().toList()
      // Without explicit type cast, this would fail on web with:
      // TypeError: Instance of 'JSArray<dynamic>': type 'List<dynamic>' is
      // not a subtype of type 'List<Binding>'
      expect(
        () => channel.off('postgres_changes', const ChannelFilter()),
        returnsNormally,
      );

      // Verify the bindings map still has proper type after off()
      // This would throw a type error if off() returned List<dynamic>
      channel.onEvents(
        'postgres_changes',
        ChannelFilter(),
        (payload, ref) {},
      );

      // Verify functionality still works
      var broadcastCalled = 0;
      channel.onEvents(
        'broadcast',
        ChannelFilter(),
        (payload, ref) => broadcastCalled++,
      );
      channel.trigger('broadcast', <String, dynamic>{}, defaultRef);
      expect(broadcastCalled, 1);
    });
  });

  group('leave', () {
    setUp(() {
      socket = RealtimeClient('/socket');

      channel = socket.channel('topic');
      channel.subscribe();
      channel.joinPush.trigger(PushStatus.ok, {});
    });

    test("closes channel on 'ok' from server", () {
      final anotherChannel = socket.channel('another');
      expect(socket.channels, hasLength(2));

      unawaited(channel.unsubscribe());
      channel.joinPush.trigger(PushStatus.ok, {});

      expect(socket.channels, hasLength(1));
      expect(socket.channels[0].topic, anotherChannel.topic);
    });

    test("sets state to closed on 'ok' event", () {
      expect(channel.isClosed, isFalse);

      unawaited(channel.unsubscribe());
      channel.joinPush.trigger(PushStatus.ok, {});

      expect(channel.isClosed, isTrue);
    });

    test("able to unsubscribe from * subscription", () {
      channel.onEvents('*', ChannelFilter(), (payload, [ref]) {});
      expect(socket.channels, hasLength(1));

      unawaited(channel.unsubscribe());
      channel.joinPush.trigger(PushStatus.ok, {});

      expect(socket.channels, isEmpty);
    });
  });

  group('send', () {
    late HttpServer mockServer;

    setUp(() async {
      mockServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        headers: {'apikey': 'supabaseKey'},
        parameters: {'apikey': 'supabaseKey'},
      );

      channel = socket.channel('myTopic', RealtimeChannelConfig(private: true));
    });

    tearDown(() async {
      unawaited(socket.disconnect());
      await channel.unsubscribe();
    });

    test('sets endpoint', () {
      expect(
        channel.broadcastEndpointUrl,
        'http://${mockServer.address.host}:${mockServer.port}/realtime/v1/api/broadcast',
      );
      expect(channel.subTopic, 'myTopic');
    });

    test('send message via WebSocket when subscribed to channel', () async {
      final subscribed = channel.onStatusChange.firstWhere(
        (change) => change.status == RealtimeSubscribeStatus.subscribed,
      );
      channel.subscribe();

      // Accept the websocket the client opens on subscribe, then reply to the
      // channel join so it transitions to subscribed.
      final serverSocket = await mockServer.first.then(
        WebSocketTransformer.upgrade,
      );
      final broadcast = Completer<List<dynamic>>();
      serverSocket.listen((frame) {
        final message = jsonDecode(frame as String) as List;
        switch (message[3]) {
          case 'phx_join':
            serverSocket.add(
              jsonEncode([
                message[0],
                message[1],
                message[2],
                'phx_reply',
                {'status': 'ok', 'response': <String, dynamic>{}},
              ]),
            );
          case 'broadcast':
            broadcast.complete(message);
        }
      });
      await subscribed;

      // Once subscribed, broadcasts are pushed over the websocket instead of
      // falling back to the REST endpoint.
      final sendResult = await channel.send(
        type: RealtimeListenType.broadcast,
        payload: {'myKey': 'myValue'},
      );
      expect(sendResult, ChannelResponse.ok);

      final message = await broadcast.future;
      expect(message[2], 'realtime:myTopic');
      expect(message[3], 'broadcast');
      expect(message[4], containsPair('myKey', 'myValue'));
    });

    test('buffers the message while the channel is still joining', () async {
      channel.subscribe();
      unawaited(
        channel.send(
          type: RealtimeListenType.broadcast,
          payload: {'myKey': 'myValue'},
        ),
      );

      final serverSocket = await mockServer.first.then(
        WebSocketTransformer.upgrade,
      );
      final broadcast = Completer<List<dynamic>>();
      serverSocket.listen((frame) {
        final message = jsonDecode(frame as String) as List;
        switch (message[3]) {
          case 'phx_join':
            serverSocket.add(
              jsonEncode([
                message[0],
                message[1],
                message[2],
                'phx_reply',
                {'status': 'ok', 'response': <String, dynamic>{}},
              ]),
            );
          case 'broadcast':
            broadcast.complete(message);
        }
      });

      final message = await broadcast.future;
      expect(message[4], containsPair('myKey', 'myValue'));
    });

    test('fails a presence track before subscribing', () async {
      expect(
        await channel.track({'online_at': 'now'}),
        ChannelResponse.error,
      );
    });

    test(
      'fails a presence message while joining instead of buffering it',
      () async {
        final subscribed = channel.onStatusChange.firstWhere(
          (change) => change.status == RealtimeSubscribeStatus.subscribed,
        );
        channel.subscribe();

        expect(
          await channel.track({'online_at': 'early'}),
          ChannelResponse.error,
        );
        expect(await channel.untrack(), ChannelResponse.error);

        final serverSocket = await mockServer.first.then(
          WebSocketTransformer.upgrade,
        );
        final presenceMessages = <List<dynamic>>[];
        serverSocket.listen((frame) {
          final message = jsonDecode(frame as String) as List;
          if (message[3] == 'presence') presenceMessages.add(message);
          if (message[3] case 'phx_join' || 'presence') {
            serverSocket.add(
              jsonEncode([
                message[0],
                message[1],
                message[2],
                'phx_reply',
                {'status': 'ok', 'response': <String, dynamic>{}},
              ]),
            );
          }
        });
        await subscribed;

        expect(
          await channel.track({'online_at': 'joined'}),
          ChannelResponse.ok,
        );
        expect(presenceMessages, hasLength(1));
        expect(
          presenceMessages.single[4],
          containsPair('payload', {'online_at': 'joined'}),
        );
      },
    );

    test('throws instead of falling back to REST when not subscribed', () {
      return expectLater(
        channel.send(
          type: RealtimeListenType.broadcast,
          payload: {'myKey': 'myValue'},
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('before joining'),
          ),
        ),
      );
    });
  });

  group('presence', () {
    setUp(() {
      socket = RealtimeClient('', timeout: const Duration(milliseconds: 1234));
      channel = RealtimeChannel(
        'topic',
        socket,
        config: RealtimeChannelConfig(),
      );
    });

    test('emits presence events on the presence streams', () async {
      bool syncCalled = false, joinCalled = false, leaveCalled = false;
      channel.onPresenceSync.listen((payload) {
        syncCalled = true;
      });
      channel.onPresenceJoin.listen((payload) {
        joinCalled = true;
      });
      channel.onPresenceLeave.listen((payload) {
        leaveCalled = true;
      });
      channel.subscribe();

      channel.trigger('presence', {'event': 'sync'}, '1');
      await Future<void>.delayed(Duration.zero);
      expect(syncCalled, isTrue);
      channel.trigger('presence', {
        'event': 'join',
        'key': 'joinKey',
        'newPresences': <Presence>[],
        'currentPresences': <Presence>[],
      }, '2');
      await Future<void>.delayed(Duration.zero);
      expect(joinCalled, isTrue);
      channel.trigger('presence', {
        'event': 'leave',
        'key': 'leaveKey',
        'leftPresences': <Presence>[],
        'currentPresences': <Presence>[],
      }, '3');
      await Future<void>.delayed(Duration.zero);
      expect(leaveCalled, isTrue);
    });
  });

  group('presence timeout forwarding', () {
    late _OptionsCapturingChannel capturingChannel;

    setUp(() {
      socket = RealtimeClient('', timeout: const Duration(milliseconds: 1234));
      capturingChannel = _OptionsCapturingChannel('topic', socket);
    });

    test('track forwards the timeout to send', () async {
      await capturingChannel.track(
        {'id': 123},
        timeout: const Duration(milliseconds: 2500),
      );

      expect(
        capturingChannel.capturedTimeout,
        const Duration(milliseconds: 2500),
      );
    });

    test('track leaves the default timeout to send', () async {
      await capturingChannel.track({'id': 123});

      expect(capturingChannel.capturedTimeout, isNull);
    });

    test('untrack forwards the timeout to send', () async {
      await capturingChannel.untrack(
        timeout: const Duration(milliseconds: 2500),
      );

      expect(
        capturingChannel.capturedTimeout,
        const Duration(milliseconds: 2500),
      );
    });
  });

  group('presence enabled', () {
    setUp(() {
      socket = RealtimeClient('', timeout: const Duration(milliseconds: 1234));
    });

    test(
      'should enable presence when config.presence.enabled is true even '
      'without bindings',
      () {
        channel = RealtimeChannel(
          'topic',
          socket,
          config: const RealtimeChannelConfig(presenceEnabled: true),
        );

        channel.subscribe();

        final joinPayload = channel.joinPush.payload;
        expect(joinPayload['config']['presence']['enabled'], isTrue);
      },
    );

    test('should enable presence when presence listeners exist', () {
      channel = RealtimeChannel(
        'topic',
        socket,
        config: const RealtimeChannelConfig(),
      );

      channel.onPresenceSync.listen((payload) {});
      channel.subscribe();

      final joinPayload = channel.joinPush.payload;
      expect(joinPayload['config']['presence']['enabled'], isTrue);
    });

    test(
      'should enable presence when both bindings exist and '
      'config.presence.enabled is true',
      () {
        channel = RealtimeChannel(
          'topic',
          socket,
          config: const RealtimeChannelConfig(presenceEnabled: true),
        );

        channel.onPresenceSync.listen((payload) {});
        channel.subscribe();

        final joinPayload = channel.joinPush.payload;
        expect(joinPayload['config']['presence']['enabled'], isTrue);
      },
    );

    test(
      'should not enable presence when neither bindings exist nor '
      'config.presence.enabled is true',
      () {
        channel = RealtimeChannel(
          'topic',
          socket,
          config: const RealtimeChannelConfig(),
        );

        channel.subscribe();

        final joinPayload = channel.joinPush.payload;
        expect(joinPayload['config']['presence']['enabled'], isFalse);
      },
    );

    test('should enable presence when join listener exists', () {
      channel = RealtimeChannel(
        'topic',
        socket,
        config: const RealtimeChannelConfig(),
      );

      channel.onPresenceJoin.listen((payload) {});
      channel.subscribe();

      final joinPayload = channel.joinPush.payload;
      expect(joinPayload['config']['presence']['enabled'], isTrue);
    });

    test('should enable presence when leave listener exists', () {
      channel = RealtimeChannel(
        'topic',
        socket,
        config: const RealtimeChannelConfig(),
      );

      channel.onPresenceLeave.listen((payload) {});
      channel.subscribe();

      final joinPayload = channel.joinPush.payload;
      expect(joinPayload['config']['presence']['enabled'], isTrue);
    });
  });

  group('presence listener after subscribe', () {
    setUp(() {
      socket = RealtimeClient('', timeout: const Duration(milliseconds: 1234));
    });

    Matcher throwsPresenceOff() => throwsA(
      isA<StateError>().having(
        (error) => error.message,
        'message',
        contains('presence is off'),
      ),
    );

    test('is rejected on a joined channel with presence off', () {
      channel = RealtimeChannel('topic', socket);
      channel.subscribe();
      channel.joinPush.trigger(PushStatus.ok, {});
      final joinRef = channel.joinRef;

      expect(() => channel.onPresenceSync, throwsPresenceOff());
      expect(() => channel.onPresenceJoin, throwsPresenceOff());
      expect(() => channel.onPresenceLeave, throwsPresenceOff());

      expect(channel.bindingTypes, isNot(contains('presence')));
      expect(channel.isJoined, isTrue);
      expect(channel.joinRef, joinRef);
    });

    test('is rejected while a join without presence is in flight', () {
      channel = RealtimeChannel('topic', socket);
      channel.subscribe();
      expect(channel.isJoining, isTrue);

      expect(() => channel.onPresenceSync, throwsPresenceOff());
      expect(channel.bindingTypes, isNot(contains('presence')));
    });

    test('keeps a rejected getter rejected on later calls', () {
      channel = RealtimeChannel('topic', socket);
      channel.subscribe();
      channel.joinPush.trigger(PushStatus.ok, {});

      expect(() => channel.onPresenceSync, throwsPresenceOff());
      expect(() => channel.onPresenceSync, throwsPresenceOff());
    });

    test('is accepted when the channel config enables presence', () async {
      channel = RealtimeChannel(
        'topic',
        socket,
        config: const RealtimeChannelConfig(presenceEnabled: true),
      );
      channel.subscribe();
      channel.joinPush.trigger(PushStatus.ok, {});
      final joinRef = channel.joinRef;

      var syncCount = 0;
      channel.onPresenceSync.listen((_) => syncCount++);
      channel.trigger('presence', {'event': 'sync'});
      await pumpEventQueue();

      expect(syncCount, 1);
      expect(channel.joinRef, joinRef);
    });

    test('is accepted when a presence listener was added before '
        'subscribe', () {
      channel = RealtimeChannel('topic', socket);
      channel.onPresenceSync.listen((_) {});
      channel.subscribe();
      channel.joinPush.trigger(PushStatus.ok, {});
      final joinRef = channel.joinRef;

      expect(() => channel.onPresenceJoin, returnsNormally);
      expect(channel.isJoined, isTrue);
      expect(channel.joinRef, joinRef);
    });

    test('is accepted on a channel that has not subscribed', () {
      channel = RealtimeChannel('topic', socket);

      channel.onPresenceSync.listen((_) {});

      expect(channel.joinedOnce, isFalse);
      channel.subscribe();
      expect(
        channel.joinPush.payload['config']['presence']['enabled'],
        isTrue,
      );
    });

    test('is rejected on an errored channel with presence off', () {
      channel = RealtimeChannel('topic', socket);
      channel.subscribe();
      channel.joinPush.trigger(PushStatus.timeout, {});
      expect(channel.isErrored, isTrue);

      expect(() => channel.onPresenceSync, throwsPresenceOff());
      expect(channel.bindingTypes, isNot(contains('presence')));

      channel.rejoin();
      expect(
        channel.joinPush.payload['config']['presence']['enabled'],
        isFalse,
      );
    });

    test('is accepted on a rejected join and turns presence on for its '
        'retry', () {
      channel = RealtimeChannel('topic', socket);
      channel.subscribe();
      channel.joinPush.trigger(PushStatus.error, {
        'reason': 'Unauthorized: You do not have permissions',
        'retryable': false,
      });
      expect(channel.isJoinRejected, isTrue);

      channel.onPresenceSync.listen((_) {});
      channel.subscribe();

      expect(
        channel.joinPush.payload['config']['presence']['enabled'],
        isTrue,
      );
    });

    test('is accepted on an errored channel with presence on', () {
      channel = RealtimeChannel(
        'topic',
        socket,
        config: const RealtimeChannelConfig(presenceEnabled: true),
      );
      channel.subscribe();
      channel.joinPush.trigger(PushStatus.timeout, {});
      expect(channel.isErrored, isTrue);

      expect(() => channel.onPresenceSync, returnsNormally);
    });
  });

  group('httpSend', () {
    late HttpServer mockServer;

    setUp(() async {
      mockServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    });

    tearDown(() async {
      await mockServer.close();
    });

    test(
      'sends message via http endpoint with correct headers and payload',
      () async {
        socket = RealtimeClient(
          'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
          headers: {'apikey': 'supabaseKey'},
          parameters: {'apikey': 'supabaseKey'},
        );
        channel = socket.channel(
          'myTopic',
          const RealtimeChannelConfig(private: true),
        );

        final requestFuture = mockServer.first;
        final sendFuture = channel.httpSend(
          event: 'test',
          payload: {'myKey': 'myValue'},
        );

        final request = await requestFuture;
        expect(
          request.uri.path,
          '/realtime/v1/api/broadcast/myTopic/events/test',
        );
        expect(request.uri.queryParameters['private'], 'true');
        expect(request.headers.value('apikey'), 'supabaseKey');
        expect(request.headers.contentType?.mimeType, 'application/json');

        final body = json.decode(await utf8.decodeStream(request));
        expect(body, {'myKey': 'myValue'});

        request.response.statusCode = 202;
        await request.response.close();

        await sendFuture;
      },
    );

    test('sends to the broadcast endpoint when a log level is set', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        headers: {'apikey': 'supabaseKey'},
        parameters: {'apikey': 'supabaseKey'},
        logLevel: RealtimeLogLevel.info,
      );
      channel = socket.channel(
        'myTopic',
        const RealtimeChannelConfig(private: true),
      );

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSend(
        event: 'test',
        payload: {'myKey': 'myValue'},
      );

      final request = await requestFuture;
      expect(
        request.uri.path,
        '/realtime/v1/api/broadcast/myTopic/events/test',
      );
      expect(request.uri.queryParameters, {'private': 'true'});

      request.response.statusCode = 202;
      await request.response.close();

      await sendFuture;
    });

    test('omits private query parameter for public channels', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        headers: {'apikey': 'supabaseKey'},
        parameters: {'apikey': 'supabaseKey'},
      );
      channel = socket.channel('myTopic');

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSend(
        event: 'test',
        payload: {'myKey': 'myValue'},
      );

      final request = await requestFuture;
      expect(
        request.uri.path,
        '/realtime/v1/api/broadcast/myTopic/events/test',
      );
      expect(request.uri.queryParameters.containsKey('private'), isFalse);

      request.response.statusCode = 202;
      await request.response.close();

      await sendFuture;
    });

    test('URL-encodes topic and event names with special characters', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        headers: {'apikey': 'supabaseKey'},
        parameters: {'apikey': 'supabaseKey'},
      );
      channel = socket.channel('room:42');

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSend(
        event: 'user/joined',
        payload: {'id': 1},
      );

      final request = await requestFuture;
      expect(
        request.uri.toString(),
        contains('/api/broadcast/room%3A42/events/user%2Fjoined'),
      );

      request.response.statusCode = 202;
      await request.response.close();

      await sendFuture;
    });

    test('sends Uint8List payload as application/octet-stream', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        headers: {'apikey': 'supabaseKey'},
        parameters: {'apikey': 'supabaseKey'},
      );
      channel = socket.channel('myTopic');

      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSendBinary(event: 'bin', bytes: bytes);

      final request = await requestFuture;
      expect(request.uri.path, '/realtime/v1/api/broadcast/myTopic/events/bin');
      expect(request.headers.contentType?.mimeType, 'application/octet-stream');

      final received = await request.fold<List<int>>(
        <int>[],
        (accumulated, chunk) => accumulated..addAll(chunk),
      );
      expect(received, equals(bytes));

      request.response.statusCode = 202;
      await request.response.close();

      await sendFuture;
    });

    test('replaces a configured content type in any letter case', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        headers: {'apikey': 'supabaseKey', 'content-type': 'application/json'},
        parameters: {'apikey': 'supabaseKey'},
      );
      channel = socket.channel('myTopic');

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSendBinary(
        event: 'bin',
        bytes: Uint8List.fromList([1, 2, 3]),
      );

      final request = await requestFuture;
      expect(request.headers['content-type'], ['application/octet-stream']);

      await request.drain<void>();
      request.response.statusCode = 202;
      await request.response.close();

      await sendFuture;
    });

    test('sends with Authorization header when access token is set', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'abc123'},
        customAccessToken: () async => 'token123',
      );
      await socket.setAccessToken('token123');
      channel = socket.channel('topic');

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSend(
        event: 'test',
        payload: {'data': 'test'},
      );

      final request = await requestFuture;
      expect(request.headers.value('Authorization'), 'Bearer token123');
      expect(request.headers.value('apikey'), 'abc123');

      request.response.statusCode = 202;
      await request.response.close();

      await sendFuture;
    });

    test('throws error on non-202 status', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'abc123'},
      );
      channel = socket.channel('topic');

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSend(
        event: 'test',
        payload: {'data': 'test'},
      );

      final request = await requestFuture;
      request.response.statusCode = 500;
      request.response.write(json.encode({'error': 'Server error'}));
      await request.response.close();

      await expectLater(
        sendFuture,
        throwsA(
          isA<RealtimeApiException>()
              .having((error) => error.message, 'message', 'Server error')
              .having((error) => error.statusCode, 'statusCode', 500)
              .having(
                (error) => error.body,
                'body',
                json.encode({'error': 'Server error'}),
              )
              .having(
                (error) => error.headers['content-type'],
                'content-type header',
                contains('text/plain'),
              ),
        ),
      );
    });

    test('reads the request id and reason phrase on a non-JSON body', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'abc123'},
      );
      channel = socket.channel('topic');

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSend(
        event: 'test',
        payload: {'data': 'test'},
      );

      final request = await requestFuture;
      request.response.statusCode = 503;
      request.response.headers.set('sb-request-id', 'request-1');
      request.response.write('<html>maintenance</html>');
      await request.response.close();

      await expectLater(
        sendFuture,
        throwsA(
          isA<RealtimeApiException>()
              .having((error) => error.statusCode, 'statusCode', 503)
              .having((error) => error.requestId, 'requestId', 'request-1')
              .having((error) => error.message, 'message', isNotEmpty),
        ),
      );
    });

    test('omits Authorization when there is no access token', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'supabaseKey'},
      );
      channel = socket.channel('myTopic');

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSend(event: 'test', payload: {'a': 1});
      final request = await requestFuture;
      expect(request.headers.value('authorization'), isNull);
      expect(request.headers.value('apikey'), 'supabaseKey');
      request.response.statusCode = 202;
      await request.response.close();
      await sendFuture;
    });

    test('reports the message of a 404 body', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'abc123'},
      );
      channel = socket.channel('topic');

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSend(
        event: 'test',
        payload: {'data': 'test'},
      );

      final request = await requestFuture;
      request.response.statusCode = 404;
      request.response.write(json.encode({'message': 'not found'}));
      await request.response.close();

      await expectLater(
        sendFuture,
        throwsA(
          isA<RealtimeApiException>()
              .having((error) => error.statusCode, 'statusCode', 404)
              .having((error) => error.message, 'message', 'not found'),
        ),
      );
    });

    test('points at the server version on a 404', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'abc123'},
      );
      channel = socket.channel('topic');

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSend(
        event: 'test',
        payload: {'data': 'test'},
      );

      final request = await requestFuture;
      request.response.statusCode = 404;
      await request.response.close();

      await expectLater(
        sendFuture,
        throwsA(
          isA<RealtimeApiException>()
              .having((error) => error.statusCode, 'statusCode', 404)
              .having((error) => error.message, 'message', contains('v2.97.0')),
        ),
      );
    });

    test(
      'wraps a connection failure in a RealtimeTransportException',
      () async {
        socket = RealtimeClient(
          'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
          parameters: {'apikey': 'abc123'},
          httpClient: MockClient((request) {
            throw ClientException('Connection refused', request.url);
          }),
        );
        channel = socket.channel('topic');

        await expectLater(
          channel.httpSend(event: 'test', payload: {'data': 'test'}),
          throwsA(
            isA<RealtimeTransportException>().having(
              (error) => error.cause,
              'cause',
              isA<ClientException>(),
            ),
          ),
        );
      },
    );

    group('trace id', () {
      const traceId = '4bf92f3577b34da6a3ce929d0e0e4736';
      const tracedHeaders = {
        'traceparent': '00-$traceId-00f067aa0ba902b7-00',
      };

      test('is carried on a RealtimeApiException', () async {
        socket = RealtimeClient(
          'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
          headers: tracedHeaders,
          parameters: {'apikey': 'abc123'},
          httpClient: MockSupabaseHttpClient()
            ..stub({'error': 'Server error'}, statusCode: 500),
        );
        channel = socket.channel('topic');

        await expectLater(
          channel.httpSend(event: 'test', payload: {'data': 'test'}),
          throwsA(
            isA<RealtimeApiException>().having(
              (error) => error.traceId,
              'traceId',
              traceId,
            ),
          ),
        );
      });

      test('is carried on a RealtimeTransportException', () async {
        socket = RealtimeClient(
          'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
          headers: tracedHeaders,
          parameters: {'apikey': 'abc123'},
          httpClient: MockSupabaseHttpClient()
            ..stubError(ClientException('Connection refused')),
        );
        channel = socket.channel('topic');

        await expectLater(
          channel.httpSend(event: 'test', payload: {'data': 'test'}),
          throwsA(
            isA<RealtimeTransportException>().having(
              (error) => error.traceId,
              'traceId',
              traceId,
            ),
          ),
        );
      });
    });

    test('passes an exception the HTTP client classified through', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'abc123'},
        httpClient: MockClient((request) {
          throw const RealtimeException('session expired');
        }),
      );
      channel = socket.channel('topic');

      await expectLater(
        channel.httpSend(event: 'test', payload: {'data': 'test'}),
        throwsA(
          allOf(
            isA<RealtimeException>().having(
              (error) => error.message,
              'message',
              'session expired',
            ),
            isNot(isA<RealtimeTransportException>()),
          ),
        ),
      );
    });

    test(
      'resolves the access token through the callback on every send',
      () async {
        var calls = 0;
        socket = RealtimeClient(
          'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
          headers: {'apikey': 'supabaseKey'},
          parameters: {'apikey': 'supabaseKey'},
          customAccessToken: () async => 'token-${++calls}',
        );
        channel = socket.channel('myTopic');

        final requests = StreamIterator(mockServer);
        addTearDown(requests.cancel);
        for (final expected in ['token-1', 'token-2']) {
          final requestFuture = requests.moveNext().then(
            (_) => requests.current,
          );
          final sendFuture = channel.httpSend(event: 'test', payload: {'a': 1});
          final request = await requestFuture;
          expect(request.headers.value('authorization'), 'Bearer $expected');
          request.response.statusCode = 202;
          await request.response.close();
          await sendFuture;
        }
        expect(socket.accessToken, 'supabaseKey');
      },
    );

    test('omits Authorization when the callback returns null', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'supabaseKey'},
        customAccessToken: () async => null,
      );
      channel = socket.channel('myTopic');

      final requestFuture = mockServer.first;
      final sendFuture = channel.httpSend(event: 'test', payload: {'a': 1});
      final request = await requestFuture;
      expect(request.headers.value('authorization'), isNull);
      expect(request.headers.value('apikey'), 'supabaseKey');
      request.response.statusCode = 202;
      await request.response.close();
      await sendFuture;
    });

    test('wraps a failing access token callback', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'supabaseKey'},
        customAccessToken: () async => throw StateError('no session'),
      );
      channel = socket.channel('myTopic');

      await expectLater(
        channel.httpSend(event: 'test', payload: {'a': 1}),
        throwsA(
          isA<AccessTokenException>().having(
            (error) => error.cause,
            'cause',
            isA<StateError>(),
          ),
        ),
      );
    });

    test('handles timeout', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'abc123'},
      );
      channel = socket.channel('topic');

      // Don't await the server - let it hang to trigger timeout
      unawaited(
        mockServer.first.then((request) async {
          await Future.delayed(const Duration(seconds: 1));
          request.response.statusCode = 202;
          await request.response.close();
        }),
      );

      await expectLater(
        channel.httpSend(
          event: 'test',
          payload: {'data': 'test'},
          timeout: const Duration(milliseconds: 100),
        ),
        throwsA(
          isA<RealtimeTransportException>().having(
            (error) => error.cause,
            'cause',
            isA<TimeoutException>(),
          ),
        ),
      );
    });

    test('times out while resolving the access token', () async {
      final tokenCompleter = Completer<String?>();
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'abc123'},
        customAccessToken: () => tokenCompleter.future,
      );
      channel = socket.channel('topic');
      var requestCount = 0;
      final subscription = mockServer.listen((request) {
        requestCount++;
        request.response.statusCode = 202;
        unawaited(request.response.close());
      });
      addTearDown(subscription.cancel);

      await expectLater(
        channel.httpSend(
          event: 'test',
          payload: {'data': 'test'},
          timeout: const Duration(milliseconds: 100),
        ),
        throwsA(
          isA<RealtimeTransportException>().having(
            (error) => error.cause,
            'cause',
            isA<TimeoutException>(),
          ),
        ),
      );

      tokenCompleter.complete('late-token');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(requestCount, 0);
    });

    test('counts resolving the access token against the timeout', () async {
      socket = RealtimeClient(
        'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
        parameters: {'apikey': 'abc123'},
        customAccessToken: () async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          return 'token';
        },
      );
      channel = socket.channel('topic');
      unawaited(
        mockServer.first.then((request) async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          request.response.statusCode = 202;
          await request.response.close();
        }),
      );

      await expectLater(
        channel.httpSend(
          event: 'test',
          payload: {'data': 'test'},
          timeout: const Duration(milliseconds: 450),
        ),
        throwsA(
          isA<RealtimeTransportException>().having(
            (error) => error.cause,
            'cause',
            isA<TimeoutException>().having(
              (error) => error.duration,
              'duration',
              const Duration(milliseconds: 450),
            ),
          ),
        ),
      );
    });

    test(
      'throws an AccessTokenException for a hung callback by default',
      () async {
        socket = RealtimeClient(
          'ws://${mockServer.address.host}:${mockServer.port}/realtime/v1',
          parameters: {'apikey': 'abc123'},
          timeout: const Duration(milliseconds: 100),
          customAccessToken: () => Completer<String?>().future,
        );
        channel = socket.channel('topic');

        await expectLater(
          channel.httpSend(event: 'test', payload: {'data': 'test'}),
          throwsA(
            isA<AccessTokenException>().having(
              (error) => error.cause,
              'cause',
              isA<TimeoutException>(),
            ),
          ),
        );
      },
    );
  });
}

class _OptionsCapturingChannel extends RealtimeChannel {
  _OptionsCapturingChannel(super.topic, super.socket);

  Duration? capturedTimeout;

  @override
  Future<ChannelResponse> send({
    required RealtimeListenType type,
    String? event,
    required Map<String, dynamic> payload,
    Duration? timeout,
    BroadcastPersistence? persist,
  }) async {
    capturedTimeout = timeout;
    return ChannelResponse.ok;
  }
}
