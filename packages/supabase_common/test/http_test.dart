import 'dart:convert';

import 'package:http/http.dart';
import 'package:supabase_common/supabase_common.dart';
import 'package:test/test.dart';

class _RecordingClient extends BaseClient {
  _RecordingClient({this.returnsRequest = true});

  final bool returnsRequest;
  BaseRequest? sentRequest;

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    sentRequest = request;
    return StreamedResponse(
      Stream.value(utf8.encode('sent by the custom client')),
      200,
      request: returnsRequest ? request : null,
    );
  }
}

void main() {
  group('sendWith', () {
    test('sends over the given client', () async {
      final httpClient = _RecordingClient();
      final request = Request('GET', Uri.parse('http://localhost/things'));

      final response = await request.sendWith(httpClient);

      expect(httpClient.sentRequest, same(request));
      expect(
        await response.stream.bytesToString(),
        'sent by the custom client',
      );
    });

    test('attaches the request to a response that lacks it', () async {
      final request = Request('GET', Uri.parse('http://localhost/things'));

      final response = await request.sendWith(
        _RecordingClient(returnsRequest: false),
      );

      expect(response.request, same(request));
      expect(
        await response.stream.bytesToString(),
        'sent by the custom client',
      );
    });
  });

  group('header', () {
    test('matches the name case insensitively', () {
      const headers = {'Content-Type': 'application/json'};

      expect(headers.header('content-type'), 'application/json');
      expect(headers.header('CONTENT-TYPE'), 'application/json');
    });

    test('returns null when the header is absent', () {
      expect(const <String, String>{}.header('content-type'), isNull);
    });
  });

  group('withDefaults', () {
    test('keeps the defaults these headers do not set', () {
      const headers = {'Authorization': 'Bearer token'};

      expect(headers.withDefaults({'X-Client-Info': 'sdk/1.0'}), {
        'X-Client-Info': 'sdk/1.0',
        'Authorization': 'Bearer token',
      });
    });

    test('replaces a default these headers set in another casing', () {
      const headers = {'x-client-info': 'my-app/1.0'};

      expect(headers.withDefaults({'X-Client-Info': 'sdk/1.0'}), {
        'x-client-info': 'my-app/1.0',
      });
    });
  });

  group('requestId', () {
    test('reads the id the Supabase gateway assigned', () {
      const headers = {'sb-request-id': '01a0d2ea-2094-72da-ae7f-a390251e6909'};

      expect(headers.requestId, '01a0d2ea-2094-72da-ae7f-a390251e6909');
    });

    test('matches the header name case insensitively', () {
      const headers = {'Sb-Request-Id': 'request-1'};

      expect(headers.requestId, 'request-1');
    });

    test('falls back to x-request-id from a reverse proxy', () {
      const headers = {'x-request-id': 'proxy-1'};

      expect(headers.requestId, 'proxy-1');
    });

    test('prefers the gateway id when both are present', () {
      const headers = {'x-request-id': 'proxy-1', 'sb-request-id': 'gateway-1'};

      expect(headers.requestId, 'gateway-1');
    });

    test('returns null when the response carries no request id', () {
      const headers = {'content-type': 'application/json'};

      expect(headers.requestId, isNull);
    });
  });

  group('loggable', () {
    test('keeps the scheme, host, port and path only', () {
      final uri = Uri.parse(
        'https://user:pass@example.com:8443/rest/v1/users?email=eq.x#frag',
      );
      expect(uri.loggable, 'https://example.com:8443/rest/v1/users');
    });

    test('keeps a URI without a host free of an authority', () {
      expect(Uri.parse('/rest/v1/users?email=eq.x').loggable, '/rest/v1/users');
    });

    test('lists header names without values', () {
      expect({'b': 'secret', 'a': 'secret'}.loggableNames, ['a', 'b']);
    });
  });

  group('loggableErrorText', () {
    test('keeps the query of a request URL out of a ClientException', () {
      final error = ClientException(
        'Connection refused',
        Uri.parse('https://example.com/rest/v1/users?email=eq.alice@a.com'),
      );

      expect(
        loggableErrorText(error),
        'ClientException: Connection refused, '
        'uri=https://example.com/rest/v1/users',
      );
    });

    test('keeps the quotes around a quoted URL', () {
      const text =
          "WebSocketException: Connection to 'http://localhost/realtime/v1/"
          "websocket?apikey=the-key&vsn=2.0.0#' was not upgraded to websocket";

      expect(
        loggableErrorText(text),
        "WebSocketException: Connection to 'http://localhost/realtime/v1/"
        "websocket' was not upgraded to websocket",
      );
    });

    test('drops a quote in the query of a quoted URL with the query', () {
      const text = "to 'http://localhost/users?name=O'Brien&apikey=key' failed";

      expect(loggableErrorText(text), "to 'http://localhost/users' failed");
    });

    test('drops a quote and a comma in the query of a quoted URL', () {
      const text =
          "to 'https://example.com/users?name=O',Brien&apikey=secret' failed";

      expect(loggableErrorText(text), "to 'https://example.com/users' failed");
    });

    test('reduces each of two quoted URLs on its own', () {
      const text = "'http://a.com/x?key=1' then 'http://b.com/y?key=2'";

      expect(loggableErrorText(text), "'http://a.com/x' then 'http://b.com/y'");
    });

    test('ends a quoted URL without a query at its closing quote', () {
      const text = '{"url":"https://example.com/a","message":"boom"}';

      expect(loggableErrorText(text), text);
    });

    test('drops the query of a quoted URL in JSON', () {
      const text = '{"url":"https://example.com/a?token=x","message":"boom"}';

      expect(loggableErrorText(text), isNot(contains('token=x')));
    });

    test('drops the user info and fragment of every URL', () {
      const text =
          'first https://user:pass@example.com/a#access_token=x and '
          'then http://example.com/b?token=y';

      expect(
        loggableErrorText(text),
        'first https://example.com/a and then http://example.com/b',
      );
    });

    test('leaves text without a URL as it is', () {
      expect(loggableErrorText('Connection reset'), 'Connection reset');
      expect(loggableErrorText(null), 'null');
    });
  });

  group('traceId', () {
    test('reads the trace id of the traceparent', () {
      const headers = {
        'traceparent':
            '00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-00',
      };

      expect(headers.traceId, '4bf92f3577b34da6a3ce929d0e0e4736');
    });

    test('matches the header name case insensitively', () {
      const headers = {
        'Traceparent':
            '00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01',
      };

      expect(headers.traceId, '4bf92f3577b34da6a3ce929d0e0e4736');
    });

    test('returns null without a traceparent', () {
      expect(const <String, String>{}.traceId, isNull);
    });

    test('returns null when the traceparent is not well-formed', () {
      expect(const {'traceparent': 'garbage'}.traceId, isNull);
      expect(
        const {'traceparent': '00-abc-00f067aa0ba902b7-01'}.traceId,
        isNull,
      );
    });
  });

  group('redacted', () {
    test('replaces credential values but keeps the names', () {
      const headers = {
        'Authorization': 'Bearer the-access-token',
        'apikey': 'the-anon-key',
        'X-Api-Key': 'another-key',
        'Cookie': 'session=abc',
        'Content-Type': 'application/json',
        'x-region': 'eu-west-2',
      };

      expect(headers.redacted, {
        'Authorization': '<redacted>',
        'apikey': '<redacted>',
        'X-Api-Key': '<redacted>',
        'Cookie': '<redacted>',
        'Content-Type': 'application/json',
        'x-region': 'eu-west-2',
      });
    });

    test('leaves the headers themselves untouched', () {
      final headers = {'Authorization': 'Bearer the-access-token'};

      expect(headers.redacted, {'Authorization': '<redacted>'});
      expect(headers, {'Authorization': 'Bearer the-access-token'});
    });
  });

  group('mediaType', () {
    test('drops parameters and lowercases the type', () {
      expect(
        const {'content-type': 'Application/JSON; charset=utf-8'}.mediaType,
        'application/json',
      );
    });

    test('returns null when there is no content type', () {
      expect(const <String, String>{}.mediaType, isNull);
    });
  });

  group('tryDecodeJsonObject', () {
    test('decodes a JSON object', () {
      expect(tryDecodeJsonObject('{"message":"boom"}'), {'message': 'boom'});
    });

    test('returns null for an empty body', () {
      expect(tryDecodeJsonObject(''), isNull);
    });

    test('returns null for a body that is not JSON', () {
      expect(tryDecodeJsonObject('<html>502 Bad Gateway</html>'), isNull);
    });

    test('returns null for JSON that is not an object', () {
      expect(tryDecodeJsonObject('["boom"]'), isNull);
      expect(tryDecodeJsonObject('"boom"'), isNull);
      expect(tryDecodeJsonObject('42'), isNull);
      expect(tryDecodeJsonObject('null'), isNull);
    });
  });
}
