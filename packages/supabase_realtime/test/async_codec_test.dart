import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:test/test.dart';

import 'socket_test_stubs.dart';

void main() {
  const socketEndpoint = 'wss://localhost:0/';

  late MockIOWebSocketChannel mockedChannel;
  late MockWebSocketSink mockedSink;
  late List<Object?> written;

  setUp(() {
    mockedChannel = MockIOWebSocketChannel();
    mockedSink = MockWebSocketSink();
    written = [];

    when(() => mockedChannel.sink).thenReturn(mockedSink);
    when(() => mockedChannel.ready).thenAnswer((_) => Future.value());
    when(
      () => mockedChannel.stream,
    ).thenAnswer((_) => StreamController<dynamic>.broadcast().stream);
    when(() => mockedSink.close()).thenAnswer((_) => Future.value());
    when(() => mockedSink.add(any())).thenAnswer((invocation) {
      written.add(invocation.positionalArguments.first);
    });
  });

  Future<RealtimeClient> createClient({
    RealtimeEncode? encode,
    RealtimeDecode? decode,
    Duration? timeout,
    TimerCalculation? reconnectAfter,
  }) async {
    final client = RealtimeClient(
      socketEndpoint,
      transport: (url, headers) => mockedChannel,
      encode: encode,
      decode: decode,
      timeout: timeout ?? RealtimeConstants.defaultTimeout,
      reconnectAfter: reconnectAfter,
    );
    await client.connect();
    return client;
  }

  RealtimeMessage messageWithRef(String ref) => RealtimeMessage(
    topic: 'realtime:room',
    event: 'broadcast',
    payload: const {'type': 'broadcast', 'event': 'cursor'},
    ref: ref,
  );

  group('asynchronous encode', () {
    test('writes the frame once the encode completes', () async {
      final completer = Completer<Object>();
      final client = await createClient(encode: (_) => completer.future);

      client.push(messageWithRef('1'));
      await pumpEventQueue();

      expect(written, isEmpty);

      completer.complete('frame-1');
      await pumpEventQueue();

      expect(written, ['frame-1']);
    });

    test('writes in push order when a later encode completes first', () async {
      final completers = {
        '1': Completer<Object>(),
        '2': Completer<Object>(),
        '3': Completer<Object>(),
      };
      final client = await createClient(
        encode: (message) => completers[message.ref]!.future,
      );

      for (final ref in completers.keys) {
        client.push(messageWithRef(ref));
      }

      completers['3']!.complete('frame-3');
      completers['2']!.complete('frame-2');
      await pumpEventQueue();

      expect(written, isEmpty);

      completers['1']!.complete('frame-1');
      await pumpEventQueue();

      expect(written, ['frame-1', 'frame-2', 'frame-3']);
    });

    test('an immediate encode waits for the messages before it', () async {
      final completer = Completer<Object>();
      final client = await createClient(
        encode: (message) => message.ref == '1'
            ? completer.future
            : Future.value('frame-${message.ref}'),
      );

      client.push(messageWithRef('1'));
      client.push(messageWithRef('2'));
      await pumpEventQueue();

      expect(written, isEmpty);

      completer.complete('frame-1');
      await pumpEventQueue();

      expect(written, ['frame-1', 'frame-2']);
    });

    test('a failed encode drops only its own message', () async {
      final client = await createClient(
        encode: (message) => message.ref == '1'
            ? Future<Object>.error(StateError('encode failed'))
            : Future<Object>.value('frame-${message.ref}'),
      );

      client.push(messageWithRef('1'));
      client.push(messageWithRef('2'));
      await pumpEventQueue();

      expect(written, ['frame-2']);
    });

    test(
      'a synchronously throwing encode drops only its own message',
      () async {
        final client = await createClient(
          encode: (message) => message.ref == '1'
              ? throw StateError('encode failed')
              : Future<Object>.value('frame-${message.ref}'),
        );

        client.push(messageWithRef('1'));
        client.push(messageWithRef('2'));
        await pumpEventQueue();

        expect(written, ['frame-2']);
      },
    );

    test('buffered messages are written in order once connected', () async {
      final completer = Completer<Object>();
      final client = RealtimeClient(
        socketEndpoint,
        transport: (url, headers) => mockedChannel,
        encode: (message) => message.ref == '1'
            ? completer.future
            : Future.value('frame-${message.ref}'),
      );

      client.push(messageWithRef('1'));
      client.push(messageWithRef('2'));

      expect(client.sendBuffer, hasLength(2));

      await client.connect();
      await pumpEventQueue();

      expect(written, isEmpty);

      completer.complete('frame-1');
      await pumpEventQueue();

      expect(written, ['frame-1', 'frame-2']);
    });

    test(
      'a custom encode that never completes fails after timeout, without '
      'stalling later writes',
      () async {
        final neverCompletes = Completer<Object>();
        final client = await createClient(
          encode: (message) => message.ref == '1'
              ? neverCompletes.future
              : Future.value('frame-${message.ref}'),
          timeout: const Duration(milliseconds: 20),
        );

        client.push(messageWithRef('1'));
        await pumpEventQueue();

        client.push(messageWithRef('2'));
        await Future<void>.delayed(const Duration(milliseconds: 100));

        expect(written, ['frame-2']);
      },
    );

    test('the built-in codec writes without a microtask hop', () async {
      final client = await createClient();

      client.push(messageWithRef('1'));

      expect(written, hasLength(1));
    });

    test('the built-in codec logs and swallows an encode failure', () async {
      final client = await createClient();

      expect(
        () => client.push(
          RealtimeMessage(
            topic: 'realtime:room',
            event: 'broadcast',
            payload: {'bad': Object()},
          ),
        ),
        returnsNormally,
      );
      expect(written, isEmpty);
    });

    test('the built-in codec logs and swallows a write failure', () async {
      final client = await createClient();
      when(() => mockedSink.add(any())).thenThrow(StateError('boom'));

      expect(() => client.push(messageWithRef('1')), returnsNormally);
    });

    test(
      'drops a pending write if the connection changes before it completes',
      () async {
        final completer = Completer<Object>();
        final writtenPerConnection = <List<Object?>>[];

        final client = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) {
            final channel = MockIOWebSocketChannel();
            final sink = MockWebSocketSink();
            final writtenHere = <Object?>[];
            when(() => channel.sink).thenReturn(sink);
            when(() => channel.ready).thenAnswer((_) => Future.value());
            when(
              () => channel.stream,
            ).thenAnswer((_) => StreamController<dynamic>.broadcast().stream);
            when(() => sink.close()).thenAnswer((_) => Future.value());
            when(() => sink.add(any())).thenAnswer((invocation) {
              writtenHere.add(invocation.positionalArguments.first);
            });
            writtenPerConnection.add(writtenHere);
            return channel;
          },
          encode: (message) => message.ref == '1'
              ? completer.future
              : Future.value('frame-${message.ref}'),
        );
        await client.connect();

        client.push(messageWithRef('1'));
        await pumpEventQueue();

        await client.disconnect();
        await client.connect();

        client.push(messageWithRef('2'));
        await pumpEventQueue();

        completer.complete('frame-1');
        await pumpEventQueue();

        expect(writtenPerConnection, hasLength(2));
        expect(writtenPerConnection[0], isEmpty);
        expect(writtenPerConnection[1], ['frame-2']);
      },
    );
  });

  group('asynchronous decode', () {
    RealtimeMessage frameWithRef(String ref) => RealtimeMessage(
      topic: 'realtime:room',
      event: 'broadcast',
      payload: const {'type': 'broadcast', 'event': 'cursor'},
      ref: ref,
    );

    test('dispatches the message once the decode completes', () async {
      final completer = Completer<RealtimeMessage>();
      final client = await createClient(decode: (_) => completer.future);

      final received = <String?>[];
      client.onMessage.listen((message) => received.add(message.ref));

      client.onConnectionMessage('raw-1');
      await pumpEventQueue();

      expect(received, isEmpty);

      completer.complete(frameWithRef('1'));
      await pumpEventQueue();

      expect(received, ['1']);
    });

    test(
      'dispatches in receive order when a later decode completes first',
      () async {
        final completers = {
          '1': Completer<RealtimeMessage>(),
          '2': Completer<RealtimeMessage>(),
          '3': Completer<RealtimeMessage>(),
        };
        final client = await createClient(
          decode: (rawMessage) => completers[rawMessage]!.future,
        );

        final received = <String?>[];
        client.onMessage.listen((message) => received.add(message.ref));

        for (final ref in completers.keys) {
          client.onConnectionMessage(ref);
        }

        completers['3']!.complete(frameWithRef('3'));
        completers['2']!.complete(frameWithRef('2'));
        await pumpEventQueue();

        expect(received, isEmpty);

        completers['1']!.complete(frameWithRef('1'));
        await pumpEventQueue();

        expect(received, ['1', '2', '3']);
      },
    );

    test('an immediate decode waits for the frames before it', () async {
      final completer = Completer<RealtimeMessage>();
      final client = await createClient(
        decode: (rawMessage) => rawMessage == '1'
            ? completer.future
            : Future.value(frameWithRef(rawMessage as String)),
      );

      final received = <String?>[];
      client.onMessage.listen((message) => received.add(message.ref));

      client.onConnectionMessage('1');
      client.onConnectionMessage('2');
      await pumpEventQueue();

      expect(received, isEmpty);

      completer.complete(frameWithRef('1'));
      await pumpEventQueue();

      expect(received, ['1', '2']);
    });

    test('a failed decode drops only its own frame', () async {
      final client = await createClient(
        decode: (rawMessage) => rawMessage == '1'
            ? Future<RealtimeMessage>.error(FormatException('decode failed'))
            : Future.value(frameWithRef(rawMessage as String)),
      );

      final received = <String?>[];
      client.onMessage.listen((message) => received.add(message.ref));

      client.onConnectionMessage('1');
      client.onConnectionMessage('2');
      await pumpEventQueue();

      expect(received, ['2']);
    });

    test('a synchronously throwing decode drops only its own frame', () async {
      final client = await createClient(
        decode: (rawMessage) => rawMessage == '1'
            ? throw FormatException('decode failed')
            : Future.value(frameWithRef(rawMessage as String)),
      );

      final received = <String?>[];
      client.onMessage.listen((message) => received.add(message.ref));

      client.onConnectionMessage('1');
      client.onConnectionMessage('2');
      await pumpEventQueue();

      expect(received, ['2']);
    });

    test(
      'a custom decode that never completes fails after timeout, without '
      'stalling later dispatches',
      () async {
        final neverCompletes = Completer<RealtimeMessage>();
        final client = await createClient(
          decode: (rawMessage) => rawMessage == '1'
              ? neverCompletes.future
              : Future.value(frameWithRef(rawMessage as String)),
          timeout: const Duration(milliseconds: 20),
        );

        final received = <String?>[];
        client.onMessage.listen((message) => received.add(message.ref));

        client.onConnectionMessage('1');
        await pumpEventQueue();

        client.onConnectionMessage('2');
        await Future<void>.delayed(const Duration(milliseconds: 100));

        expect(received, ['2']);
      },
    );

    test('the built-in codec dispatches without a microtask hop', () async {
      final client = await createClient();

      final channel = MockChannel();
      when(() => channel.isMember('realtime:room')).thenReturn(true);
      client.addChannelForTesting(channel);

      client.onConnectionMessage('[null,"1","realtime:room","broadcast",{}]');

      verify(() => channel.trigger('broadcast', any(), '1')).called(1);
    });

    test('forwards the join ref of a message to its channel', () async {
      final client = await createClient();

      final channel = MockChannel();
      when(() => channel.isMember('realtime:room')).thenReturn(true);
      client.addChannelForTesting(channel);

      client.onConnectionMessage('["5",null,"realtime:room","system",{}]');

      verify(() => channel.trigger('system', any(), null, '5')).called(1);
    });

    test('the built-in codec logs and swallows a dispatch failure', () async {
      final client = await createClient();

      final channel = MockChannel();
      when(() => channel.isMember('realtime:room')).thenReturn(true);
      when(
        () => channel.trigger(any(), any(), any()),
      ).thenThrow(StateError('boom'));
      client.addChannelForTesting(channel);

      expect(
        () => client.onConnectionMessage(
          '[null,"1","realtime:room","broadcast",{}]',
        ),
        returnsNormally,
      );
    });

    test(
      'drops a pending dispatch if the connection changes before it '
      'completes',
      () async {
        final completer = Completer<RealtimeMessage>();

        final client = RealtimeClient(
          socketEndpoint,
          transport: (url, headers) {
            final channel = MockIOWebSocketChannel();
            final sink = MockWebSocketSink();
            when(() => channel.sink).thenReturn(sink);
            when(() => channel.ready).thenAnswer((_) => Future.value());
            when(
              () => channel.stream,
            ).thenAnswer((_) => StreamController<dynamic>.broadcast().stream);
            when(() => sink.close()).thenAnswer((_) => Future.value());
            when(() => sink.add(any())).thenAnswer((_) {});
            return channel;
          },
          decode: (rawMessage) => rawMessage == 'raw-1'
              ? completer.future
              : Future.value(frameWithRef(rawMessage as String)),
        );
        await client.connect();

        final received = <String?>[];
        client.onMessage.listen((message) => received.add(message.ref));

        client.onConnectionMessage('raw-1');
        await pumpEventQueue();

        await client.disconnect();
        await client.connect();

        client.onConnectionMessage('2');
        await pumpEventQueue();

        completer.complete(frameWithRef('1'));
        await pumpEventQueue();

        expect(received, ['2']);
      },
    );

    test(
      'drops a pending dispatch if its connection closes before a reconnect '
      'replaces it',
      () async {
        final completer = Completer<RealtimeMessage>();
        final serverFrames = StreamController<dynamic>();
        when(
          () => mockedChannel.stream,
        ).thenAnswer((_) => serverFrames.stream);
        final client = await createClient(
          decode: (_) => completer.future,
          reconnectAfter: (_) => const Duration(hours: 1),
        );

        final received = <String?>[];
        client.onMessage.listen((message) => received.add(message.ref));

        serverFrames.add('raw-1');
        await pumpEventQueue();
        await serverFrames.close();
        await pumpEventQueue();

        expect(client.connectionState, SocketState.closed);

        completer.complete(messageWithRef('1'));
        await pumpEventQueue();

        expect(received, isEmpty);
        await client.disconnect();
      },
    );
  });
}
