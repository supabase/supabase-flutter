import 'dart:convert';

import 'package:http/http.dart';
import 'package:supabase_test/internal.dart';

class CustomHttpClient extends BaseClient {
  /// List of received requests by the client.
  ///
  /// Useful for testing purposes, to check the request was constructed
  /// correctly.
  final List<BaseRequest> receivedRequests = <BaseRequest>[];

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    receivedRequests.add(request);
    request.finalize();

    if (request.url.path.endsWith('slow')) {
      final abortTrigger = request is Abortable ? request.abortTrigger : null;
      if (abortTrigger != null) {
        return stallUntilAborted(request);
      }
      return StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({"key": "Hello World"}))),
        200,
        request: request,
        headers: {"Content-Type": "application/json"},
      );
    } else if (request.url.path.endsWith('network-error')) {
      throw ClientException('Connection failed', request.url);
    } else if (request.url.path.endsWith('relay-error')) {
      return StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({"error": "relay down"}))),
        500,
        request: request,
        headers: {
          "Content-Type": "application/json",
          "x-relay-error": "true",
        },
        reasonPhrase: "Internal Server Error",
      );
    } else if (request.url.path.endsWith("error-function")) {
      return StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({"key": "Hello World"}))),
        420,
        request: request,
        headers: {
          "Content-Type": "application/json",
        },
        reasonPhrase: "Enhance Your Calm",
      );
    } else if (request.url.path.endsWith('error-sse')) {
      return StreamedResponse(
        Stream.value(utf8.encode('error: boom')),
        500,
        request: request,
        headers: {
          "Content-Type": "text/event-stream",
        },
        reasonPhrase: "Internal Server Error",
      );
    } else if (request.url.path.endsWith('sse')) {
      return StreamedResponse(
        Stream.fromIterable(['a', 'b', 'c'].map((e) => utf8.encode(e))),
        200,
        request: request,
        headers: {
          "Content-Type": "text/event-stream",
        },
      );
    } else if (request.url.path.endsWith('binary')) {
      return StreamedResponse(
        Stream.value([1, 2, 3, 4, 5]),
        200,
        request: request,
        headers: {
          "Content-Type": "application/octet-stream",
        },
      );
    } else if (request.url.path.endsWith('text')) {
      return StreamedResponse(
        Stream.value(utf8.encode('Hello World')),
        200,
        request: request,
        headers: {
          "Content-Type": "text/plain",
        },
      );
    } else if (request.url.path.endsWith('empty-json')) {
      return StreamedResponse(
        Stream.value([]),
        200,
        request: request,
        headers: {
          "Content-Type": "application/json",
        },
      );
    } else if (request.url.path.endsWith('invalid-json-error')) {
      return StreamedResponse(
        Stream.value(utf8.encode('<html><body>502 Bad Gateway</body></html>')),
        500,
        request: request,
        headers: {
          "Content-Type": "application/json",
        },
        reasonPhrase: "Internal Server Error",
      );
    } else if (request.url.path.endsWith('success-invalid-json')) {
      return StreamedResponse(
        Stream.value(utf8.encode('<html><body>not json</body></html>')),
        200,
        request: request,
        headers: {
          "Content-Type": "application/json",
        },
      );
    } else if (request.url.path.endsWith('latin1-plain')) {
      return StreamedResponse(
        Stream.value(latin1.encode('Café')),
        200,
        request: request,
        headers: {
          "Content-Type": "text/plain",
        },
      );
    } else if (request.url.path.endsWith('latin1-error')) {
      return StreamedResponse(
        Stream.value(latin1.encode('<html><body>Café</body></html>')),
        500,
        request: request,
        headers: {
          "Content-Type": "application/json",
        },
        reasonPhrase: "Internal Server Error",
      );
    } else if (request.url.path.endsWith('uppercase-json')) {
      return StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({"key": "Hello World"}))),
        200,
        request: request,
        headers: {
          "Content-Type": "application/JSON",
        },
      );
    }
    final Stream<List<int>> stream;
    final Map<String, String> headers;

    if (request is MultipartRequest) {
      stream = Stream.value(
        utf8.encode(
          jsonEncode([
            for (final file in request.files)
              {
                "name": file.field,
                "content": await file.finalize().bytesToString(),
              },
          ]),
        ),
      );
      headers = {"Content-Type": "application/json"};
    } else {
      final isOctetStream =
          request.headers['Content-Type'] == 'application/octet-stream';
      if (isOctetStream) {
        final bodyBytes = (request as Request).bodyBytes;
        stream = Stream.value(bodyBytes);
        headers = {"Content-Type": "application/octet-stream"};
      } else {
        stream = Stream.value(utf8.encode(jsonEncode({"key": "Hello World"})));
        headers = {"Content-Type": "application/json"};
      }
    }
    return StreamedResponse(
      stream,
      200,
      request: request,
      headers: headers,
    );
  }
}
