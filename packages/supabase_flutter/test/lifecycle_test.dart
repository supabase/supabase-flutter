import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'widget_test_stubs.dart';

/// A minimal fake [WebSocketChannel] using [Fake] to avoid
/// implementing all [StreamChannelMixin] methods.
class FakeWebSocketChannel extends Fake implements WebSocketChannel {
  FakeWebSocketChannel({Completer<void>? readyCompleter})
    : readyCompleter = readyCompleter ?? Completer<void>();
  final Completer<void> readyCompleter;
  late final FakeWebSocketSink fakeSink = FakeWebSocketSink(_streamController);
  final StreamController<dynamic> _streamController =
      StreamController<dynamic>.broadcast();

  @override
  Future<void> get ready => readyCompleter.future;

  @override
  WebSocketSink get sink => fakeSink;

  @override
  Stream<dynamic> get stream => _streamController.stream;

  @override
  int? get closeCode => fakeSink.closeCode;

  @override
  String? get closeReason => fakeSink.closeReason;

  Future<void> closeFromServer() => _streamController.close();
}

class FakeWebSocketSink extends Fake implements WebSocketSink {
  FakeWebSocketSink(this._streamController);
  final StreamController<dynamic> _streamController;
  final Completer<void> _doneCompleter = Completer<void>();
  int? closeCode;
  String? closeReason;
  Completer<void>? pendingClose;

  @override
  Future<void> close([int? code, String? reason]) async {
    await pendingClose?.future;
    closeCode = code;
    closeReason = reason;
    if (!_doneCompleter.isCompleted) {
      _doneCompleter.complete();
    }
    if (!_streamController.isClosed) {
      await _streamController.close();
    }
  }

  @override
  Future<dynamic> get done => _doneCompleter.future;

  @override
  void add(dynamic data) {}

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<dynamic> addStream(Stream<dynamic> stream) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = 'http://localhost:54321';
  const supabaseKey = '';
  const reconnectDelay = Duration(minutes: 1);

  late List<Completer<void>> readyCompleters;
  late List<FakeWebSocketChannel> sockets;

  /// Walks the binding back to [AppLifecycleState.resumed] through valid
  /// transitions, since [AppLifecycleListener] asserts on them and the state
  /// carries over from the previous test.
  void resetLifecycleToResumed() {
    final binding = TestWidgetsFlutterBinding.instance;
    final steps = switch (binding.lifecycleState) {
      null || AppLifecycleState.resumed => const <AppLifecycleState>[],
      AppLifecycleState.paused => const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ],
      AppLifecycleState.hidden => const [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ],
      AppLifecycleState.inactive ||
      AppLifecycleState.detached => const [AppLifecycleState.resumed],
    };
    for (final state in steps) {
      binding.handleAppLifecycleStateChanged(state);
    }
  }

  Future<void> initializeSupabase({
    RealtimeLifecycleOptions realtimeLifecycleOptions =
        const RealtimeLifecycleOptions(),
  }) async {
    mockAppLink();
    resetLifecycleToResumed();
    readyCompleters = [];
    sockets = [];
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseKey,
      authOptions: FlutterAuthClientOptions(asyncStorage: MockAsyncStorage()),
      realtimeOptions: RealtimeClientOptions(
        reconnectAfter: (_) => reconnectDelay,
        transport: (url, headers) {
          final completer = Completer<void>();
          readyCompleters.add(completer);
          final socket = FakeWebSocketChannel(readyCompleter: completer);
          sockets.add(socket);
          return socket;
        },
      ),
      realtimeLifecycleOptions: realtimeLifecycleOptions,
    );
  }

  tearDown(() async {
    try {
      await Supabase.instance.dispose();
    } catch (_) {}
  });

  /// Helper: call connect() and immediately complete the
  /// ready future created by the transport factory.
  Future<void> connectAndReady(RealtimeClient realtime) async {
    // ignore: invalid_use_of_internal_member
    final future = realtime.connect();
    // The transport factory just added a completer
    readyCompleters.last.complete();
    await future;
  }

  /// Repeatedly complete pending ready futures and pump the event queue
  /// until no new completers appear. This handles the case where lifecycle
  /// processing triggers a connect() that creates a new completer.
  Future<void> settleLifecycle() async {
    var previousCount = -1;
    while (readyCompleters.length != previousCount) {
      previousCount = readyCompleters.length;
      for (final completer in readyCompleters) {
        if (!completer.isCompleted) completer.complete();
      }
      await pumpEventQueue();
    }
  }

  void pause() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  }

  void resume() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  group('RealtimeLifecycleOptions default', () {
    setUp(initializeSupabase);

    test('pausing leaves the socket open', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);

      pause();
      await pumpEventQueue();

      expect(realtime.connectionState, SocketState.open);
    });

    test('resuming probes the socket kept open through the pause', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      final heartbeats = <RealtimeHeartbeatStatus>[];
      final subscription = realtime.onHeartbeat.listen(heartbeats.add);
      addTearDown(subscription.cancel);

      pause();
      resume();
      await settleLifecycle();

      expect(heartbeats, [RealtimeHeartbeatStatus.sent]);
      expect(realtime.connectionState, SocketState.open);
      expect(readyCompleters, hasLength(1), reason: 'no reconnect happened');
    });

    test('detached disconnects the socket', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);

      pause();
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.detached,
      );
      await pumpEventQueue();

      expect(realtime.connectionState, SocketState.disconnected);
    });

    test('resuming does not reconnect a socket the app closed', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      await realtime.disconnect();

      pause();
      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.disconnected);
      expect(readyCompleters, hasLength(1));
    });

    test('resuming while the app is still disconnecting does not '
        'reconnect', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      final pendingClose = Completer<void>();
      sockets.single.fakeSink.pendingClose = pendingClose;
      final disconnecting = realtime.disconnect();
      expect(realtime.connectionState, SocketState.disconnecting);

      pause();
      resume();
      await pumpEventQueue();
      pendingClose.complete();
      await disconnecting;
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.disconnected);
      expect(readyCompleters, hasLength(1));
    });

    test('resuming reconnects a socket the server closed', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      await sockets.single.closeFromServer();
      await pumpEventQueue();

      pause();
      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.open);
      expect(readyCompleters, hasLength(2));
    });
  });

  group('Lifecycle realtime reconnection', () {
    setUp(
      () => initializeSupabase(
        realtimeLifecycleOptions: const RealtimeLifecycleOptions(
          disconnectAfterPause: Duration.zero,
        ),
      ),
    );

    test('paused then resumed waits for disconnect '
        'before reconnecting', () async {
      final realtime = Supabase.instance.client.realtime;
      final binding = TestWidgetsFlutterBinding.instance;

      // Add a channel so onResumed() processes reconnection
      realtime.channel('test');

      // Connect with ready completed immediately
      await connectAndReady(realtime);
      expect(realtime.connectionState, SocketState.open);

      // paused → triggers disconnect
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      // resumed → waits for disconnect, then reconnects
      binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      // Complete any pending ready futures (reconnect)
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.open);
      expect(realtime.connection, isNotNull);
    });

    test('paused → resumed → inactive → resumed '
        'still reconnects', () async {
      final realtime = Supabase.instance.client.realtime;
      final binding = TestWidgetsFlutterBinding.instance;

      realtime.channel('test');

      await connectAndReady(realtime);
      expect(realtime.connectionState, SocketState.open);

      // paused → starts disconnect
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      // first resumed → queues reconnect after disconnect
      binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      // inactive → does nothing (not a tracked lifecycle state)
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);

      // second resumed → queues another reconnect (idempotent)
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      // Complete all pending ready futures
      await settleLifecycle();

      // Should have reconnected, not stuck disconnecting
      expect(realtime.connectionState, SocketState.open);
      expect(realtime.connection, isNotNull);
    });

    test('rapid paused → resumed → paused → resumed '
        'ends up connected', () async {
      final realtime = Supabase.instance.client.realtime;
      final binding = TestWidgetsFlutterBinding.instance;

      realtime.channel('test');

      await connectAndReady(realtime);
      expect(realtime.connectionState, SocketState.open);

      // Rapid lifecycle flapping
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      // Complete all pending ready futures as they appear
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.open);
      expect(realtime.connection, isNotNull);
    });

    test('resumed then paused before connect completes '
        'cancels reconnect', () async {
      final realtime = Supabase.instance.client.realtime;
      final binding = TestWidgetsFlutterBinding.instance;

      realtime.channel('test');

      await connectAndReady(realtime);
      expect(realtime.connectionState, SocketState.open);

      // paused → triggers disconnect
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      // resumed → queues reconnect
      binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      // paused again before connect completes → should cancel the
      // reconnect (target state is now paused)
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      // Complete all pending ready futures
      await settleLifecycle();

      // Should be disconnected since the last event was paused
      expect(realtime.connectionState, SocketState.disconnected);
      expect(realtime.connection, isNull);
    });

    test('resuming does not reconnect a socket the app closed', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      await realtime.disconnect();

      pause();
      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.disconnected);
      expect(readyCompleters, hasLength(1));
    });

    test(
      'resuming does not reconnect a dropped socket the app closed',
      () async {
        final realtime = Supabase.instance.client.realtime;
        realtime.channel('test');
        await connectAndReady(realtime);
        await sockets.single.closeFromServer();
        await pumpEventQueue();
        await realtime.disconnect();

        pause();
        resume();
        await settleLifecycle();

        expect(realtime.connectionState, SocketState.disconnected);
        expect(readyCompleters, hasLength(1));
      },
    );

    test('resuming does not reconnect a socket the app closed after the '
        'pause closed it', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);

      pause();
      await pumpEventQueue();
      expect(realtime.connectionState, SocketState.disconnected);
      await realtime.disconnect();
      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.disconnected);
      expect(readyCompleters, hasLength(1));
    });

    test('resuming reconnects a socket the server closed', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      await sockets.single.closeFromServer();
      await pumpEventQueue();
      expect(realtime.connectionState, SocketState.closed);

      pause();
      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.open);
      expect(readyCompleters, hasLength(2));
    });

    test(
      'pausing cancels the reconnect of a socket the server closed',
      () async {
        final realtime = Supabase.instance.client.realtime;
        realtime.channel('test');
        final reconnectTimers = <Timer>[];
        await runZoned(
          () async {
            await connectAndReady(realtime);
            await sockets.single.closeFromServer();
            await pumpEventQueue();
          },
          zoneSpecification: ZoneSpecification(
            createTimer: (self, parent, zone, duration, callback) {
              final timer = parent.createTimer(zone, duration, callback);
              if (duration == reconnectDelay) reconnectTimers.add(timer);
              return timer;
            },
          ),
        );
        expect(realtime.connectionState, SocketState.closed);
        expect(reconnectTimers.where((timer) => timer.isActive), hasLength(1));

        pause();
        await pumpEventQueue();

        expect(reconnectTimers.where((timer) => timer.isActive), isEmpty);
        expect(realtime.connectionState, SocketState.disconnected);

        resume();
        await settleLifecycle();

        expect(realtime.connectionState, SocketState.open);
        expect(readyCompleters, hasLength(2));
      },
    );
  });

  group('RealtimeLifecycleOptions.disconnectAfterPause', () {
    const delay = Duration(milliseconds: 100);

    setUp(
      () => initializeSupabase(
        realtimeLifecycleOptions: const RealtimeLifecycleOptions(
          disconnectAfterPause: delay,
        ),
      ),
    );

    test('a pause shorter than the delay keeps the socket', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);

      pause();
      await Future<void>.delayed(delay ~/ 2);
      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.open);
      expect(readyCompleters, hasLength(1), reason: 'no reconnect happened');
    });

    test('a pause longer than the delay disconnects, and resume '
        'reconnects', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);

      pause();
      await pumpEventQueue();
      expect(realtime.connectionState, SocketState.open);

      await Future<void>.delayed(delay * 2);
      await pumpEventQueue();
      expect(realtime.connectionState, SocketState.disconnected);

      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.open);
      expect(readyCompleters, hasLength(2));
    });

    test('a pause that outlasted the delay while no timer could fire '
        'reconnects on resume', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);

      pause();
      await pumpEventQueue();

      // The operating system froze the app: wall-clock time moved on, but
      // the pause timer never got to fire before the app was resumed.
      // Blocking the event loop keeps the timer from running until the
      // resume has been handled.
      final stopwatch = Stopwatch()..start();
      while (stopwatch.elapsed < delay * 2) {}
      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.open);
      expect(readyCompleters, hasLength(2), reason: 'the socket was replaced');
    });

    test('a resume inside the delay probes the open socket', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      final heartbeats = <RealtimeHeartbeatStatus>[];
      final subscription = realtime.onHeartbeat.listen(heartbeats.add);
      addTearDown(subscription.cancel);

      pause();
      resume();
      await settleLifecycle();

      expect(heartbeats, [RealtimeHeartbeatStatus.sent]);
      expect(realtime.connectionState, SocketState.open);
    });

    test('a resume after the app was only hidden probes the socket', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      final heartbeats = <RealtimeHeartbeatStatus>[];
      final subscription = realtime.onHeartbeat.listen(heartbeats.add);
      addTearDown(subscription.cancel);

      final binding = TestWidgetsFlutterBinding.instance;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settleLifecycle();

      expect(heartbeats, [RealtimeHeartbeatStatus.sent]);
    });

    test('a resume from inactive does not probe the socket', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      final heartbeats = <RealtimeHeartbeatStatus>[];
      final subscription = realtime.onHeartbeat.listen(heartbeats.add);
      addTearDown(subscription.cancel);

      final binding = TestWidgetsFlutterBinding.instance;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settleLifecycle();

      expect(heartbeats, isEmpty);
    });

    test('detached during the delay disconnects right away', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);

      pause();
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.detached,
      );
      await pumpEventQueue();

      expect(realtime.connectionState, SocketState.disconnected);
    });

    test('dispose during the delay cancels the pending disconnect', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);

      final timers = <Timer>[];
      runZoned(
        pause,
        zoneSpecification: ZoneSpecification(
          createTimer: (self, parent, zone, duration, callback) {
            final timer = parent.createTimer(zone, duration, callback);
            timers.add(timer);
            return timer;
          },
        ),
      );
      expect(timers.where((timer) => timer.isActive), hasLength(1));

      await Supabase.instance.dispose();

      expect(timers.where((timer) => timer.isActive), isEmpty);
    });

    test('a pause longer than the delay does not reconnect a socket the '
        'app closed', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      await realtime.disconnect();

      pause();
      await Future<void>.delayed(delay * 2);
      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.disconnected);
      expect(readyCompleters, hasLength(1));
    });

    test('a pause shorter than the delay does not reconnect a socket the '
        'app closed', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      await realtime.disconnect();

      pause();
      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.disconnected);
      expect(readyCompleters, hasLength(1));
    });
  });

  group('RealtimeLifecycleOptions.manual', () {
    setUp(
      () => initializeSupabase(
        realtimeLifecycleOptions: const RealtimeLifecycleOptions.manual(),
      ),
    );

    test('pausing leaves the socket open', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);

      pause();
      await pumpEventQueue();

      expect(realtime.connectionState, SocketState.open);
    });

    test('resuming does not probe the socket', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      final heartbeats = <RealtimeHeartbeatStatus>[];
      final subscription = realtime.onHeartbeat.listen(heartbeats.add);
      addTearDown(subscription.cancel);

      pause();
      resume();
      await settleLifecycle();

      expect(heartbeats, isEmpty);
    });

    test('resuming does not reconnect a socket the app closed', () async {
      final realtime = Supabase.instance.client.realtime;
      realtime.channel('test');
      await connectAndReady(realtime);
      await realtime.disconnect();

      pause();
      resume();
      await settleLifecycle();

      expect(realtime.connectionState, SocketState.disconnected);
      expect(readyCompleters, hasLength(1));
    });
  });
}
