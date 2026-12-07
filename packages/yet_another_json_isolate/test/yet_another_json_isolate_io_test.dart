@TestOn('vm')
library;

import 'dart:developer';
import 'dart:isolate';

import 'package:test/test.dart';
import 'package:vm_service/vm_service_io.dart';
import 'package:yet_another_json_isolate/yet_another_json_isolate.dart';

void main() {
  group('io implementation', () {
    test('throws when initialize is called twice', () async {
      final isolate = YAJsonIsolate();
      await isolate.initialize();
      addTearDown(isolate.dispose);
      expect(isolate.initialize(), throwsA(isA<AssertionError>()));
    });

    test('exposes the provided debug name', () {
      final isolate = YAJsonIsolate(debugName: 'my-isolate');
      expect(isolate.debugName, 'my-isolate');
    });

    test('exits when the isolate that created it exits', () async {
      const debugName = 'yajson-parent-exit-test';
      final wasServing = (await Service.getInfo()).serverUri != null;
      final info = await Service.controlWebServer(
        enable: true,
        silenceOutput: true,
      );
      if (!wasServing) {
        addTearDown(() => Service.controlWebServer(silenceOutput: true));
      }
      final serverUri = info.serverWebSocketUri;
      if (serverUri == null) fail('The VM service is not available.');
      final service = await vmServiceConnectUri(serverUri.toString());
      addTearDown(service.dispose);

      Future<bool> isRunning() async {
        final vm = await service.getVM();
        return vm.isolates!.any((isolate) => isolate.name == debugName);
      }

      await Isolate.run(() async {
        await YAJsonIsolate(debugName: debugName).initialize();
      });

      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (await isRunning() && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(await isRunning(), isFalse);
    });
  });
}
