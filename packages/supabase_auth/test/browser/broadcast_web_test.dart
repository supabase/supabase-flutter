@TestOn('browser')
/// Tests for the web BroadcastChannel implementation.
library;

import 'dart:async';

import 'package:supabase_auth/src/broadcast_web.dart';
import 'package:supabase_auth/src/broadcast_channel.dart';
import 'package:test/test.dart';

void main() {
  group('getBroadcastChannel', () {
    late BroadcastChannel channel1;
    late BroadcastChannel channel2;

    setUp(() {
      channel1 = getBroadcastChannel('test-channel');
      channel2 = getBroadcastChannel('test-channel');
    });

    tearDown(() {
      channel1.close();
      channel2.close();
    });

    test('can send and receive messages between channels', () async {
      final completer = Completer<Map<String, dynamic>>();

      final subscription = channel2.onMessage.listen((message) {
        completer.complete(message);
      });

      final testMessage = {
        'event': 'test-event',
        'data': {'foo': 'bar'},
      };
      channel1.postMessage(testMessage);

      final receivedMessage = await completer.future;

      expect(receivedMessage['event'], equals('test-event'));
      expect(receivedMessage['data']['foo'], equals('bar'));

      await subscription.cancel();
    });

    test('can close channels', () async {
      channel1.close();

      expect(
        () => channel1.postMessage({'event': 'test'}),
        throwsA(anything),
      );
    });
  });
}
