import 'package:http/http.dart';
import 'package:meta/meta.dart';

const _isWeb = bool.fromEnvironment('dart.library.js_interop');

/// Follows the redirects of [_inner] one hop at a time, so the Supabase key
/// and other credentials never reach another origin.
@internal
class CrossOriginRedirectClient extends BaseClient {
  CrossOriginRedirectClient(this._inner);

  final Client _inner;

  @override
  Future<StreamedResponse> send(BaseRequest request) =>
      sendFollowingRedirects(_inner, request);

  @override
  void close() => _inner.close();
}

/// The headers dropped when a redirect leaves the origin of the request.
const _credentialHeaders = {
  'authorization',
  'www-authenticate',
  'proxy-authorization',
  'proxy-authenticate',
  'cookie',
  'cookie2',
  'apikey',
};

/// The headers describing a body, dropped when a redirect drops the body.
const _bodyHeaders = {'content-type', 'content-encoding'};

/// Sends [request] through [inner] and follows its redirects itself.
///
/// The credential headers and the `apikey` are removed once a redirect
/// leaves the origin of the request, and every header [dropOnRedirectTo]
/// returns `true` for, given its lowercased name and the next URL, is removed
/// on that hop.
///
/// A 303 is followed with a GET without a body, a 307 or 308 with the same
/// method and body, and a 301 or 302 only for a GET or HEAD. A body is only
/// sent again when [request] is a [Request]; a streamed one is returned
/// unfollowed.
///
/// The browser follows redirects on its own and cannot hand them over, so on
/// the web, or when [BaseRequest.followRedirects] is off, [request] is sent
/// to [inner] as it is.
@internal
Future<StreamedResponse> sendFollowingRedirects(
  Client inner,
  BaseRequest request, {
  bool Function(String name, Uri next)? dropOnRedirectTo,
}) async {
  if (_isWeb || !request.followRedirects) {
    return inner.send(request);
  }
  request.followRedirects = false;
  final headers = Map.of(request.headers);
  final locations = <Uri>[];
  var method = request.method.toUpperCase();
  var body = request is Request ? request.bodyBytes : null;
  var url = request.url;
  var response = await inner.send(request);
  while (true) {
    final location = response.headers['location'];
    final nextMethod = _redirectMethod(
      method,
      response.statusCode,
      canResendBody: body != null,
    );
    if (location == null || nextMethod == null) {
      return locations.isEmpty
          ? response
          : _RedirectedResponse(response, request: request, url: url);
    }
    await response.stream.drain<void>();
    final next = url.resolve(location);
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
    final isSameOrigin =
        url.scheme == next.scheme &&
        url.host == next.host &&
        url.port == next.port;
    headers.removeWhere((name, _) {
      final lowercased = name.toLowerCase();
      return lowercased == 'content-length' ||
          lowercased == 'transfer-encoding' ||
          (dropsBody && _bodyHeaders.contains(lowercased)) ||
          (!isSameOrigin && _credentialHeaders.contains(lowercased)) ||
          (dropOnRedirectTo?.call(lowercased, next) ?? false);
    });
    url = next;
    final redirected = Request(method, url)
      ..followRedirects = false
      ..persistentConnection = request.persistentConnection
      ..headers.addAll(headers);
    if (body != null && body.isNotEmpty) {
      redirected.bodyBytes = body;
    }
    response = await inner.send(redirected);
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
