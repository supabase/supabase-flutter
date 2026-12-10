import 'package:http/http.dart';
import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';

const _isWeb = bool.fromEnvironment('dart.library.js_interop');

/// Follows the redirects of [_inner] within the origin of the request, one hop
/// at a time, and returns a redirect to another origin unfollowed. On the web
/// it follows no redirect.
@internal
class SameOriginRedirectClient extends BaseClient {
  SameOriginRedirectClient(this._inner);

  final Client _inner;

  @override
  Future<StreamedResponse> send(BaseRequest request) =>
      sendFollowingRedirects(_inner, request);

  @override
  void close() => _inner.close();
}

/// The headers describing a body, dropped when a redirect drops the body.
const _bodyHeaders = {'content-type', 'content-encoding'};

/// Sends [request] through [inner] and follows its redirects itself.
///
/// A redirect to another origin, one with another scheme, host or port, is
/// returned unfollowed, so the `apikey`, the global headers and the body of a
/// 307 or 308 never reach that origin. So is a redirect whose `Location` is
/// not a URI.
///
/// A 303 is followed with a GET without a body, a 307 or 308 with the same
/// method and body, and a 301 or 302 only for a GET or HEAD. A body is only
/// sent again when [request] is a [Request]; a streamed one is returned
/// unfollowed. Every hop is aborted by the abort trigger of [request], and
/// restarts the [IdleTimeout] of an [IdleTimeoutRequest] as it is sent.
///
/// The browser does not hand over where a redirect goes, so on the web
/// [request] is sent with [BaseRequest.followRedirects] off, which makes the
/// browser fail the request on a redirect. When [BaseRequest.followRedirects]
/// is already off, [request] is sent to [inner] as it is.
@internal
Future<StreamedResponse> sendFollowingRedirects(
  Client inner,
  BaseRequest request,
) async {
  if (_isWeb) {
    request.followRedirects = false;
  }
  if (!request.followRedirects) {
    return inner.send(request);
  }
  request.followRedirects = false;
  final headers = Map.of(request.headers);
  final locations = <Uri>[];
  var method = request.method.toUpperCase();
  var body = request is Request ? request.bodyBytes : null;
  var url = request.url;
  final abortTrigger = request is Abortable ? request.abortTrigger : null;
  final idleTimeout = request is IdleTimeoutRequest
      ? request.idleTimeout
      : null;
  var response = await inner.send(request);
  while (true) {
    final location = response.headers['location'];
    final nextMethod = _redirectMethod(
      method,
      response.statusCode,
      canResendBody: body != null,
    );
    final next = location == null || nextMethod == null
        ? null
        : _sameOriginTarget(url, location);
    if (nextMethod == null || next == null) {
      return locations.isEmpty
          ? response
          : _RedirectedResponse(response, request: request, url: url);
    }
    await response.stream.drain<void>();
    if (locations.length >= request.maxRedirects) {
      throw ClientException('Redirect limit exceeded', next);
    }
    if (next == request.url || locations.contains(next)) {
      throw ClientException('Redirect loop detected', next);
    }
    locations.add(next);
    final dropsBody = nextMethod != method;
    if (dropsBody) {
      method = nextMethod;
      body = null;
    }
    headers.removeWhere((name, _) {
      final lowercased = name.toLowerCase();
      return lowercased == 'content-length' ||
          lowercased == 'transfer-encoding' ||
          (dropsBody && _bodyHeaders.contains(lowercased));
    });
    url = next;
    final redirected =
        _RedirectRequest(
            method,
            url,
            abortTrigger: abortTrigger,
            idleTimeout: idleTimeout,
          )
          ..followRedirects = false
          ..persistentConnection = request.persistentConnection
          ..headers.addAll(headers);
    if (body != null && body.isNotEmpty) {
      redirected.bodyBytes = body;
    }
    response = await inner.send(redirected);
  }
}

/// A hop of a followed redirect, aborted by [abortTrigger] and restarting
/// [idleTimeout] as the HTTP client reads its body.
final class _RedirectRequest extends Request with Abortable {
  _RedirectRequest(
    super.method,
    super.url, {
    required this.abortTrigger,
    required this.idleTimeout,
  });

  @override
  final Future<void>? abortTrigger;

  final IdleTimeout? idleTimeout;

  @override
  ByteStream finalize() {
    final body = super.finalize();
    return ByteStream(idleTimeout?.watchRequestBody(body) ?? body);
  }
}

/// [location] resolved against [url] when it stays on the origin of [url],
/// or `null` when it leaves it or is not a URI, such as one whose port is too
/// large for an integer.
Uri? _sameOriginTarget(Uri url, String location) {
  try {
    final next = url.resolve(location);
    return next.scheme == url.scheme &&
            next.host == url.host &&
            next.port == url.port
        ? next
        : null;
  } on FormatException {
    return null;
  }
}

/// The method a [method] request answered with [statusCode] is redirected
/// with, or `null` when the response is not a redirect to follow.
String? _redirectMethod(
  String method,
  int statusCode, {
  required bool canResendBody,
}) {
  final hasNoBody = method == 'GET' || method == 'HEAD';
  return switch (statusCode) {
    303 => method == 'HEAD' ? 'HEAD' : 'GET',
    301 || 302 when hasNoBody => method,
    307 || 308 when hasNoBody || canResendBody => method,
    _ => null,
  };
}

/// The response a followed redirect ended in, reporting the request the
/// caller sent and the URL it was redirected to, as `IOClient` does.
class _RedirectedResponse extends StreamedResponse
    implements BaseResponseWithUrl {
  _RedirectedResponse(
    StreamedResponse response, {
    required BaseRequest request,
    required this.url,
  }) : super(
         response.stream,
         response.statusCode,
         contentLength: response.contentLength,
         request: request,
         headers: response.headers,
         isRedirect: response.isRedirect,
         persistentConnection: response.persistentConnection,
         reasonPhrase: response.reasonPhrase,
       );

  @override
  final Uri url;
}
