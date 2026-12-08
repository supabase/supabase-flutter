import 'dart:io';

import 'package:stream_channel/stream_channel.dart';

Future<void> hybridMain(StreamChannel<Object?> channel) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  channel.sink.add(server.port);
  await for (final request in server) {
    request.response
      ..statusCode = HttpStatus.found
      ..headers.set('access-control-allow-origin', '*')
      ..headers.set('access-control-allow-headers', '*')
      ..headers.set('location', 'http://example.com/landing');
    await request.response.close();
  }
}
