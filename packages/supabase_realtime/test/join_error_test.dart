import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:logging/logging.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_realtime/src/join_error.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'socket_test_stubs.dart';

const _unauthorized =
    'Unauthorized: You do not have permissions to read from this Channel '
    'topic: room';
const _expiredToken = 'InvalidJWTToken: Token has expired 30 seconds ago';

void main() {
  group('JoinRecovery.classify', () {
    final cases = {
      _unauthorized: JoinRecovery.fail,
      'PrivateOnly: This project only allows private channels':
          JoinRecovery.fail,
      'TenantNotFound: Tenant not found': JoinRecovery.fail,
      'InvalidJWTToken: Fields `role` and `exp` are required in JWT':
          JoinRecovery.fail,
      'You no longer have permission to access this channel': JoinRecovery.fail,
      _expiredToken: JoinRecovery.refreshToken,
      'Token has expired 5 seconds ago': JoinRecovery.refreshToken,
      'ClientJoinRateLimitReached: Too many joins per second':
          JoinRecovery.backOff,
      'ClientJoinRateLimitReached:Too many joins': JoinRecovery.backOff,
      'PostgresChangesSubscribeTimeout: Timed out': JoinRecovery.retry,
      'Too many joins per second': JoinRecovery.backOff,
      'UnableToConnectToProject: Realtime was unable to connect':
          JoinRecovery.retry,
      'Unauthorized': JoinRecovery.retry,
      'Something went wrong: try again': JoinRecovery.retry,
      '': JoinRecovery.retry,
    };
    for (final MapEntry(key: reason, value: recovery) in cases.entries) {
      test('"$reason" is ${recovery.name}', () {
        expect(JoinRecovery.classify(reason), recovery);
      });
    }
  });

  group('a rejected join', () {
    late MockRealtimeTransport transport;

    setUp(() => transport = MockRealtimeTransport());

    Iterable<RealtimeMessage> joins() =>
        transport.sent.where((message) => message.event == 'phx_join');

    test('ends in channelError without rejoining', () {
      fakeAsync((async) {
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: transport.call,
        );
        transport.rejectNextJoin('room', reason: _unauthorized);
        final channel = client.channel('room');
        final changes = <RealtimeSubscribeStatusChange>[];
        channel.onStatusChange.listen(changes.add);

        channel.subscribe();
        async.elapse(const Duration(minutes: 5));

        expect(joins(), hasLength(1));
        expect(changes.map((change) => change.status), [
          RealtimeSubscribeStatus.channelError,
        ]);
        expect(
          changes.single.error,
          isA<RealtimeException>()
              .having((error) => error.message, 'message', _unauthorized)
              .having((error) => error.errorCode, 'errorCode', 'Unauthorized'),
        );
        expect(channel.isErrored, isTrue);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('drops the broadcasts that timed out while it waited', () {
      fakeAsync((async) {
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: transport.call,
        );
        transport.rejectNextJoin('room', reason: _unauthorized);
        final channel = client.channel('room')..subscribe();
        async.flushMicrotasks();

        final responses = <ChannelResponse>[];
        for (var i = 0; i < 3; i++) {
          unawaited(
            channel
                .sendBroadcastMessage(event: 'move', payload: {'i': i})
                .then(responses.add),
          );
        }
        expect(channel.pushBufferLength, 3);
        async.elapse(client.timeout + const Duration(seconds: 1));

        expect(responses, List.filled(3, ChannelResponse.timedOut));
        expect(channel.pushBufferLength, 0);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test(
      'reports an unconfirmed postgres changes subscription and rejoins',
      () {
        fakeAsync((async) {
          const reason =
              'PostgresChangesSubscribeTimeout: Timed out after 5000ms waiting '
              'for the postgres_changes subscription';
          final client = RealtimeClient(
            'ws://localhost:0',
            transport: transport.call,
          );
          transport.rejectNextJoin('room', reason: reason);
          final channel = client.channel(
            'room',
            const RealtimeChannelConfig(waitForPostgresChanges: true),
          );
          channel.onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'todos',
          );
          final changes = <RealtimeSubscribeStatusChange>[];
          channel.onStatusChange.listen(changes.add);

          channel.subscribe();
          async.elapse(const Duration(minutes: 1));

          expect(changes.map((change) => change.status), [
            RealtimeSubscribeStatus.channelError,
            RealtimeSubscribeStatus.subscribed,
          ]);
          expect(
            changes.first.error,
            isA<RealtimeException>()
                .having((error) => error.message, 'message', reason)
                .having(
                  (error) => error.errorCode,
                  'errorCode',
                  'PostgresChangesSubscribeTimeout',
                ),
          );
          expect(joins(), hasLength(2));
          expect(channel.isJoined, isTrue);

          unawaited(client.disconnect());
          async.flushMicrotasks();
        });
      },
    );

    test('is not rejoined when the socket reconnects', () async {
      final client = RealtimeClient(
        'ws://localhost:0',
        transport: transport.call,
        reconnectAfter: (_) => Duration.zero,
      );
      addTearDown(client.disconnect);
      transport.rejectNextJoin('room', reason: _unauthorized);
      client.channel('room').subscribe();
      await pumpEventQueue();

      await transport.closeConnection(code: 1006);
      await pumpEventQueue();

      expect(transport.connectionCount, 2);
      expect(client.isConnected, isTrue);
      expect(joins(), hasLength(1));
    });

    test('is joined again by another subscribe', () {
      fakeAsync((async) {
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: transport.call,
        );
        transport.rejectNextJoin('room', reason: _unauthorized);
        final channel = client.channel('room').subscribe();
        async.flushMicrotasks();
        final statuses = <RealtimeSubscribeStatus>[];
        channel.onStatusChange.listen((change) => statuses.add(change.status));

        expect(identical(channel.subscribe(), channel), isTrue);
        async.flushMicrotasks();

        expect(joins(), hasLength(2));
        expect(statuses, [RealtimeSubscribeStatus.subscribed]);
        expect(channel.isJoined, isTrue);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('is joined again with a new access token', () {
      fakeAsync((async) {
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: transport.call,
        );
        transport.rejectNextJoin('room', reason: _unauthorized);
        final channel = client.channel('room').subscribe();
        async.flushMicrotasks();

        unawaited(client.setAccessToken(unsignedTestJwt({'sub': 'user'})));
        async.flushMicrotasks();

        expect(joins(), hasLength(2));
        expect(
          (joins().last.payload as Map)['access_token'],
          unsignedTestJwt({'sub': 'user'}),
        );
        expect(channel.isJoined, isTrue);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('with an expired token refreshes the token and rejoins once', () {
      fakeAsync((async) {
        var refreshes = 0;
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: transport.call,
          heartbeatInterval: const Duration(hours: 1),
          customAccessToken: () async =>
              unsignedTestJwt({'sub': 'user', 'refresh': ++refreshes}),
        );
        transport.rejectNextJoin('room', reason: _expiredToken);
        final channel = client.channel('room').subscribe();
        async.flushMicrotasks();

        expect(channel.isJoined, isTrue);
        expect(joins(), hasLength(2));
        expect(refreshes, 2);
        expect(
          (joins().last.payload as Map)['access_token'],
          unsignedTestJwt({'sub': 'user', 'refresh': 2}),
        );

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('with a token that is still expired after the refresh stops', () {
      fakeAsync((async) {
        var refreshes = 0;
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: transport.call,
          heartbeatInterval: const Duration(hours: 1),
          customAccessToken: () async =>
              unsignedTestJwt({'sub': 'user', 'refresh': ++refreshes}),
        );
        for (var rejection = 0; rejection < 2; rejection++) {
          transport.rejectNextJoin('room', reason: _expiredToken);
        }
        final channel = client.channel('room');
        final statuses = <RealtimeSubscribeStatus>[];
        channel.onStatusChange.listen((change) => statuses.add(change.status));

        channel.subscribe();
        async.elapse(const Duration(minutes: 5));

        expect(joins(), hasLength(2));
        expect(refreshes, 2);
        expect(statuses, [
          RealtimeSubscribeStatus.channelError,
          RealtimeSubscribeStatus.channelError,
        ]);
        expect(channel.isErrored, isTrue);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('with an expired token stops when the refresh keeps the token', () {
      fakeAsync((async) {
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: transport.call,
          parameters: {
            'apikey': unsignedTestJwt({'sub': 'user'}),
          },
        );
        transport.rejectNextJoin('room', reason: _expiredToken);
        final channel = client.channel('room');
        final statuses = <RealtimeSubscribeStatus>[];
        channel.onStatusChange.listen((change) => statuses.add(change.status));

        channel.subscribe();
        async.elapse(const Duration(minutes: 1));

        expect(joins(), hasLength(1));
        expect(statuses, [RealtimeSubscribeStatus.channelError]);
        expect(channel.isJoinRejected, isTrue);

        unawaited(client.setAccessToken(unsignedTestJwt({'sub': 'other'})));
        async.flushMicrotasks();
        expect(joins(), hasLength(2));
        expect(channel.isJoined, isTrue);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('with an expired token on several channels refreshes once', () {
      fakeAsync((async) {
        var refreshes = 0;
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: transport.call,
          heartbeatInterval: const Duration(hours: 1),
          customAccessToken: () async {
            refreshes++;
            await Future<void>.delayed(const Duration(milliseconds: 10));
            return unsignedTestJwt({'sub': 'user', 'refresh': refreshes});
          },
        );
        for (final topic in ['first', 'second']) {
          transport.rejectNextJoin(topic, reason: _expiredToken);
        }
        final first = client.channel('first').subscribe();
        final second = client.channel('second').subscribe();
        async.elapse(const Duration(milliseconds: 100));

        expect(refreshes, 2);
        expect(first.isJoined, isTrue);
        expect(second.isJoined, isTrue);
        expect(joins(), hasLength(4));

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('is joined once when the socket opens with a new token', () async {
      var token = unsignedTestJwt({'sub': 'user'});
      final client = RealtimeClient(
        'ws://localhost:0',
        transport: transport.call,
        reconnectAfter: (_) => Duration.zero,
        customAccessToken: () async => token,
      );
      addTearDown(client.disconnect);
      transport.rejectNextJoin('room', reason: _unauthorized);
      final channel = client.channel('room').subscribe();
      await pumpEventQueue();
      expect(channel.isJoinRejected, isTrue);

      token = unsignedTestJwt({'sub': 'other'});
      await transport.closeConnection(code: 1006);
      await pumpEventQueue();

      expect(joins(), hasLength(2));
      expect((joins().last.payload as Map)['access_token'], token);
      expect(channel.isJoined, isTrue);
    });

    test('with a transient error rejoins after the backoff', () {
      fakeAsync((async) {
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: transport.call,
        );
        transport.rejectNextJoin(
          'room',
          reason: 'UnableToConnectToProject: Realtime was unable to connect',
        );
        final channel = client.channel('room').subscribe();
        async.flushMicrotasks();
        expect(joins(), hasLength(1));

        async.elapse(const Duration(seconds: 1));

        expect(joins(), hasLength(2));
        expect(channel.isJoined, isTrue);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });
  });

  group('a refused upgrade', () {
    late MockRealtimeTransport transport;
    late List<int?> refusals;

    setUp(() {
      transport = MockRealtimeTransport();
      refusals = [];
    });

    WebSocketChannel connect(String url, Map<String, String> headers) {
      if (refusals.isEmpty) {
        return transport(url, headers);
      }
      final statusCode = refusals.removeAt(0);
      final channel = MockIOWebSocketChannel();
      final sink = MockWebSocketSink();
      when(() => channel.ready).thenAnswer(
        (_) => Future.error(
          WebSocketChannelException.from(
            WebSocketException(
              "Connection to '$url' was not upgraded to websocket",
              statusCode,
            ),
          ),
        ),
      );
      when(() => channel.stream).thenAnswer((_) => const Stream.empty());
      when(() => channel.sink).thenReturn(sink);
      when(sink.close).thenAnswer((_) => Future.value());
      when(() => sink.close(any(), any())).thenAnswer((_) => Future.value());
      return channel;
    }

    for (final statusCode in [401, 403, 404]) {
      test('with HTTP status $statusCode is reported and not retried', () {
        fakeAsync((async) {
          var connects = 0;
          refusals.add(statusCode);
          final client = RealtimeClient(
            'ws://localhost:0',
            transport: (url, headers) {
              connects++;
              return connect(url, headers);
            },
            reconnectAfter: (_) => const Duration(seconds: 1),
          );
          final errors = <Object>[];
          client.onStatusChange.listen((_) {}, onError: errors.add);
          final channel = client.channel('room');
          final statuses = <RealtimeSubscribeStatus>[];
          channel.onStatusChange.listen(
            (change) => statuses.add(change.status),
          );

          channel.subscribe();
          async.elapse(const Duration(minutes: 1));

          expect(connects, 1);
          expect(client.connectionState, SocketState.closed);
          expect(errors, [
            isA<RealtimeTransportException>().having(
              (error) => error.cause,
              'cause',
              isA<WebSocketChannelException>(),
            ),
          ]);
          expect(statuses.first, RealtimeSubscribeStatus.channelError);

          final other = client.channel('other').subscribe();
          async.flushMicrotasks();
          expect(connects, 2);
          expect(channel.isJoined, isTrue);
          expect(other.isJoined, isTrue);

          unawaited(client.disconnect());
          async.flushMicrotasks();
        });
      });
    }

    test('is reported without the API key in the endpoint URL', () {
      fakeAsync((async) {
        refusals.add(401);
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: connect,
          parameters: const {'apikey': 'secret-key'},
        );
        final errors = <Object>[];
        client.onStatusChange.listen((_) {}, onError: errors.add);
        final channel = client.channel('room');
        final channelErrors = <Object?>[];
        channel.onStatusChange
            .where(
              (change) => change.status == RealtimeSubscribeStatus.channelError,
            )
            .listen((change) => channelErrors.add(change.error));
        final loggedErrors = <String>[];
        final logSubscription = Logger('supabase.realtime').onRecord.listen((
          record,
        ) {
          if (record.error case final error?) {
            loggedErrors.add('$error');
          }
        });
        addTearDown(logSubscription.cancel);

        channel.subscribe();
        async.flushMicrotasks();

        final withoutApiKey = allOf(
          contains('/websocket'),
          isNot(contains('secret-key')),
        );
        final exception = isA<RealtimeTransportException>()
            .having((error) => error.message, 'message', withoutApiKey)
            .having((error) => '$error', 'toString', withoutApiKey);
        expect(errors, [exception]);
        expect(channelErrors, [exception]);
        expect(loggedErrors, isNotEmpty);
        expect(loggedErrors, everyElement(isNot(contains('secret-key'))));

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('with another HTTP status is retried', () {
      fakeAsync((async) {
        var connects = 0;
        refusals.add(503);
        final client = RealtimeClient(
          'ws://localhost:0',
          transport: (url, headers) {
            connects++;
            return connect(url, headers);
          },
          reconnectAfter: (_) => const Duration(seconds: 1),
        );
        final channel = client.channel('room').subscribe();
        async.flushMicrotasks();
        expect(connects, 1);

        async.elapse(const Duration(seconds: 1));

        expect(connects, 2);
        expect(channel.isJoined, isTrue);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });
  });

  group('a channel error on a join in flight', () {
    late StreamController<dynamic> incoming;
    late List<List<dynamic>> joins;
    late RealtimeClient client;
    late RealtimeChannel channel;
    late List<RealtimeSubscribeStatus> statuses;

    void receive(String ref, String event, Map<String, dynamic> payload) =>
        incoming.add(jsonEncode([ref, ref, 'realtime:room', event, payload]));

    /// Subscribes over a connection whose server never answers a join, so the
    /// join stays in flight, with a join timeout shorter than the first
    /// rejoin delay of 1 second.
    void subscribe(FakeAsync async) {
      incoming = StreamController<dynamic>();
      joins = [];
      final connection = MockIOWebSocketChannel();
      final sink = MockWebSocketSink();
      when(() => connection.ready).thenAnswer((_) => Future.value());
      when(() => connection.stream).thenAnswer((_) => incoming.stream);
      when(() => connection.sink).thenReturn(sink);
      when(() => sink.add(any())).thenAnswer((invocation) {
        final frame = jsonDecode(invocation.positionalArguments.first);
        if (frame is List && frame[3] == 'phx_join') joins.add(frame);
      });
      when(sink.close).thenAnswer((_) => Future.value());
      when(() => sink.close(any(), any())).thenAnswer((_) => Future.value());

      client = RealtimeClient(
        'ws://localhost:0',
        timeout: const Duration(milliseconds: 500),
        transport: (_, _) => connection,
      );
      channel = client.channel('room');
      statuses = [];
      channel.onStatusChange.listen((change) => statuses.add(change.status));
      channel.subscribe();
      async.flushMicrotasks();
      expect(joins, hasLength(1));
    }

    test('from the server stops waiting for the reply of that join', () {
      fakeAsync((async) {
        subscribe(async);

        receive(channel.joinRef, 'phx_error', {});
        async.elapse(const Duration(milliseconds: 900));

        expect(statuses, [RealtimeSubscribeStatus.channelError]);

        async.elapse(const Duration(milliseconds: 200));
        expect(joins, hasLength(2));
        receive(joins.last[1] as String, 'phx_reply', {
          'status': 'ok',
          'response': <String, dynamic>{},
        });
        async.flushMicrotasks();

        expect(statuses, [
          RealtimeSubscribeStatus.channelError,
          RealtimeSubscribeStatus.subscribed,
        ]);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });

    test('raised by the client keeps the join timeout', () {
      fakeAsync((async) {
        subscribe(async);

        incoming.addError(const SocketException('Connection reset by peer'));
        async.elapse(const Duration(milliseconds: 900));

        expect(statuses, [
          RealtimeSubscribeStatus.channelError,
          RealtimeSubscribeStatus.timedOut,
        ]);

        unawaited(client.disconnect());
        async.flushMicrotasks();
      });
    });
  });
}
