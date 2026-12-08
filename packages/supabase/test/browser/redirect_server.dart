import 'dart:io';

import 'package:stream_channel/stream_channel.dart';

Future<void> hybridMain(StreamChannel<Object?> channel) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  channel.sink.add(server.port);
  await for (final request in server) {
    final response = request.response
      ..headers.set('access-control-allow-origin', '*')
      ..headers.set('access-control-allow-headers', '*');
    if (request.uri.path != '/landing') {
      response
        ..statusCode = HttpStatus.found
        ..headers.set('location', 'http://localhost:${server.port}/landing');
    }
    await response.close();
  }
}
