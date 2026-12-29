import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import 'package:supabase_storage/src/logger.dart';
import 'package:supabase_storage/src/storage_download.dart';
import 'package:meta/meta.dart';
import 'package:mime/mime.dart';
import 'package:supabase_storage/src/types.dart';
import 'package:supabase_common/supabase_common.dart';

import 'file_stub.dart' if (dart.library.io) './file_io.dart';

@internal
class Fetch {
  const Fetch(this.httpClient, this.requestTimeout, {this.autoRetry = true});
  final Client? httpClient;

  /// How long a request may go without progress, `null` for no limit.
  final Duration? requestTimeout;

  /// Whether a request that only reads is retried after a transient failure,
  /// see [_retryRead].
  final bool autoRetry;

  static const _retryPolicy = FullJitterRetryPolicy(
    count: 2,
    initialDelay: Duration(milliseconds: 500),
    maxDelay: Duration(seconds: 20),
  );

  static const _retryableStatusCodes = {
    408,
    429,
    500,
    502,
    503,
    504,
    520,
    521,
    522,
    523,
    524,
    530,
  };

  /// Calls [attempt] once, or, when [readOnly] and [autoRetry] are set,
  /// retries it up to twice while it fails with a network error or an error
  /// status in [_retryableStatusCodes].
  ///
  /// [attempt] receives a [_ReadAttempt] carrying the headers that mark a
  /// retry, `X-Retry-Count: n` on the n-th one, and records the head of its
  /// response there, so that a body that fails to arrive on an error status
  /// is judged by that status. A `429` is only retried when a `Retry-After`
  /// header says when, and a `Retry-After` of more than 20 seconds ends the
  /// retries. Otherwise the n-th retry waits a random delay of up to
  /// `min(20 s, 500 ms * 2^(n - 1))`.
  ///
  /// A failure is not retried once [canRetry] returns `false`.
  Future<R> _retryRead<R extends Object>(
    Future<R> Function(_ReadAttempt attempt) attempt, {
    required bool readOnly,
    bool Function()? canRetry,
    Future<void>? abortSignal,
  }) {
    if (!readOnly || !autoRetry) return attempt(_ReadAttempt(const {}));
    var retries = 0;
    var current = _ReadAttempt(const {});
    return retry(
      () => attempt(
        current = _ReadAttempt({
          if (retries > 0) HttpHeader.retryCount: '$retries',
        }),
      ),
      options: _retryPolicy,
      retryIf: (error) => switch (error) {
        _ when canRetry?.call() == false => false,
        StorageTransportException() => switch (current.head) {
          null => true,
          final head =>
            isSuccessStatusCode(head.statusCode) ||
                _isRetryableStatus(head.statusCode, head.headers),
        },
        StorageApiException(:final statusCode, :final headers) =>
          _isRetryableStatus(statusCode, headers),
        _ => false,
      },
      onRetry: (_) => retries++,
      retryAfter: (outcome) => switch (outcome) {
        StorageApiException(:final headers) => parseRetryAfter(headers),
        StorageTransportException() => switch (current.head) {
          final head? when !isSuccessStatusCode(head.statusCode) =>
            parseRetryAfter(head.headers),
          _ => null,
        },
        _ => null,
      },
      abortSignal: abortSignal,
    );
  }

  /// Whether an error [statusCode] is transient: a `429` only when its
  /// [headers] carry a usable `Retry-After`.
  static bool _isRetryableStatus(
    int statusCode,
    Map<String, String> headers,
  ) => statusCode == 429
      ? parseRetryAfter(headers) != null
      : _retryableStatusCodes.contains(statusCode);

  MediaType _parseMediaType(String path, [String? fallbackPath]) {
    final mime =
        lookupMimeType(path) ??
        (fallbackPath == null ? null : lookupMimeType(fallbackPath));
    return MediaType.parse(mime ?? HttpMediaType.octetStream.value);
  }

  StorageApiException _handleError(
    http.Response response,
    Uri? url,
    FetchOptions? options,
  ) {
    final data = tryDecodeJsonObject(response.body);
    final requestId = response.headers.requestId;
    final traceId = response.request?.headers.traceId;

    if (data == null) {
      storageLogger.fine(
        () => 'StorageException (${response.statusCode}) for ${url?.loggable}',
      );
      return StorageApiException(
        response.body.isEmpty ? (response.reasonPhrase ?? '') : response.body,
        statusCode: response.statusCode,
        requestId: requestId,
        traceId: traceId,
        headers: response.headers,
        body: response.body,
      );
    }

    final exception = StorageApiException.fromJson(
      data,
      response.statusCode,
      requestId: requestId,
      traceId: traceId,
      headers: response.headers,
      body: response.body,
    );
    storageLogger.fine(
      () => 'StorageException (${response.statusCode}) for ${url?.loggable}',
    );
    return exception;
  }

  StorageTransportException _transportException(
    http.BaseRequest? request,
    Exception error,
  ) {
    storageLogger.fine(
      () =>
          'StorageTransportException (${error.runtimeType}) for '
          '${request?.url.loggable}',
    );
    return StorageTransportException(
      'Request failed: ${loggableErrorText(error)}',
      traceId: request?.headers.traceId,
      cause: error,
    );
  }

  /// Sends [request] under [idleTimeout], wrapping a failure to get a
  /// response in a [StorageTransportException]. An abort and an exception the
  /// HTTP client already classified keep their own type.
  Future<http.StreamedResponse> _send(
    http.BaseRequest request,
    IdleTimeout idleTimeout,
  ) async {
    try {
      return await idleTimeout.send(request, httpClient);
    } on http.RequestAbortedException {
      rethrow;
    } on SupabaseException {
      rethrow;
    } on Exception catch (error) {
      throw _transportException(request, error);
    }
  }

  /// Reads the body of [streamedResponse].
  ///
  /// A body that stops arriving on a success status leaves the caller with
  /// nothing usable, so it is a [StorageTransportException], and so is a
  /// timeout on any status. Otherwise, on an error status the status itself is
  /// the answer, so it is kept as a [StorageApiException] naming the read
  /// error.
  Future<http.Response> _read(http.StreamedResponse streamedResponse) async {
    try {
      return await http.Response.fromStream(streamedResponse);
    } on http.RequestAbortedException {
      rethrow;
    } on Exception catch (error) {
      final request = streamedResponse.request;
      final url = request?.url;
      if (isSuccessStatusCode(streamedResponse.statusCode) ||
          error is TimeoutException) {
        throw _transportException(request, error);
      }
      final exception = StorageApiException(
        'Failed to read the response: ${loggableErrorText(error)}',
        statusCode: streamedResponse.statusCode,
        requestId: streamedResponse.headers.requestId,
        traceId: request?.headers.traceId,
        headers: streamedResponse.headers,
      );
      storageLogger.fine(
        () =>
            'StorageException (${streamedResponse.statusCode}) for '
            '${url?.loggable}',
      );
      throw exception;
    }
  }

  http.Request _createRequest(
    HttpMethod method,
    String url,
    FetchOptions? options,
    IdleTimeout idleTimeout,
    Future<void>? abortSignal,
  ) {
    return idleTimeout.request(
      method.value,
      Uri.parse(url),
      abortSignal: abortSignal,
    )..headers.addAll({...?options?.headers});
  }

  Future<T> _handleRequest<T>(
    HttpMethod method,
    String url,
    Map<String, dynamic>? body,
    FetchOptions? options, {
    bool readOnly = false,
    Future<void>? abortSignal,
    ByteRange? range,
    DownloadProgressCallback? onProgress,
  }) async {
    final encodedBody = body == null ? null : json.encode(body);
    var reported = false;
    void reportProgress(int receivedBytes, int? totalBytes) {
      reported = true;
      onProgress?.call(receivedBytes, totalBytes);
    }

    final (result,) = await _retryRead(
      readOnly: readOnly,
      canRetry: () => !reported,
      abortSignal: abortSignal,
      (attempt) async {
        final idleTimeout = IdleTimeout(requestTimeout);
        final request = _createRequest(
          method,
          url,
          options,
          idleTimeout,
          abortSignal,
        )..headers.addAll(attempt.retryHeaders);
        if (method != HttpMethod.get) {
          request.headers.putIfAbsent(
            HttpHeader.contentType,
            () => HttpMediaType.json.value,
          );
        }
        if (encodedBody != null) {
          request.body = encodedBody;
        }

        storageLogger.finest(
          () => 'Request: ${method.value} ${Uri.parse(url).loggable}',
        );
        final streamedResponse = attempt.head = await _send(
          request,
          idleTimeout,
        );
        if (range != null) {
          await _requirePartialContent(streamedResponse, range);
        }
        if (onProgress == null ||
            !isSuccessStatusCode(streamedResponse.statusCode)) {
          return (await _handleResponse<T>(streamedResponse, options),);
        }
        final progress = _DownloadProgress(reportProgress, streamedResponse);
        try {
          return (await _handleResponse<T>(progress.response, options),);
        } on Object {
          progress.rethrowCallbackError();
          rethrow;
        }
      },
    );
    return result;
  }

  /// Sends an upload whose body is produced by [createBody].
  ///
  /// The file is the raw request body. `Content-Type`, `Cache-Control`,
  /// `x-upsert` and `x-metadata` carry what the multipart form fields used to.
  /// [contentLength] is sent as `Content-Length` when known; otherwise the
  /// body goes out with chunked transfer encoding.
  ///
  /// [onProgress] is called as the body is handed to the HTTP client. An
  /// exception it throws fails the upload.
  ///
  /// An upload is never retried, since storage may already have stored the
  /// file when the attempt failed.
  Future<Map<String, dynamic>> _handleUploadRequest(
    HttpMethod method,
    String url,
    Stream<List<int>> Function() createBody,
    int? contentLength,
    String contentType,
    FileOptions fileOptions,
    FetchOptions? options,
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  ) async {
    final headers = {
      ...?options?.headers,
      HttpHeader.contentType: contentType,
      'Cache-Control': _cacheControlHeader(fileOptions.cacheControl),
      'x-upsert': fileOptions.upsert.toString(),
      if (fileOptions.metadata != null)
        'x-metadata': base64.encode(
          utf8.encode(json.encode(fileOptions.metadata)),
        ),
      ...?fileOptions.headers,
    };

    final progress = onProgress == null
        ? null
        : _UploadProgress(onProgress, contentLength);
    Stream<List<int>> createWatchedBody() {
      final body = createBody();
      return progress?.watch(body) ?? body;
    }

    final http.StreamedResponse streamedResponse;
    try {
      storageLogger.finest(
        () => 'Request: ${method.value} ${Uri.parse(url).loggable}',
      );
      final idleTimeout = IdleTimeout(requestTimeout);
      final request = _UploadRequest(
        method.value,
        Uri.parse(url),
        () => idleTimeout.watchRequestBody(createWatchedBody()),
        abortTrigger: idleTimeout.abortTrigger(abortSignal),
      );
      request
        ..headers.addAll(headers)
        ..contentLength = contentLength;
      streamedResponse = await _send(request, idleTimeout);
    } on Object {
      progress?.rethrowCallbackError();
      rethrow;
    } finally {
      progress?.finish();
    }

    return _handleResponse(streamedResponse, options);
  }

  /// Reads the response body and returns it as a [T]: [Uint8List] when
  /// `noResolveJson` is set, `null` for an empty body, and decoded JSON
  /// otherwise. Throws a [StorageException] when the body is not a [T].
  Future<T> _handleResponse<T>(
    http.StreamedResponse streamedResponse,
    FetchOptions? options,
  ) async {
    final response = await _read(streamedResponse);
    if (isSuccessStatusCode(response.statusCode)) {
      final dynamic body;
      if (options?.noResolveJson == true) {
        body = response.bodyBytes;
      } else if (response.body.isEmpty) {
        body = null;
      } else {
        try {
          body = json.decode(response.body);
        } on FormatException catch (error) {
          throw StorageException(
            'Expected a JSON response, but got: ${error.message}',
            requestId: response.headers.requestId,
            traceId: response.request?.headers.traceId,
          );
        }
      }
      if (body is! T) {
        throw StorageException(
          'Expected a $T response, but got a ${body.runtimeType}',
          requestId: response.headers.requestId,
          traceId: response.request?.headers.traceId,
        );
      }
      return body;
    }
    throw _handleError(response, response.request?.url, options);
  }

  /// Performs a GET request.
  ///
  /// With [range], the request asks for a byte range, and a success response
  /// other than 206 Partial Content throws a [StorageException], since its
  /// body is the whole file instead of the range.
  Future<T> get<T>(
    String url, {
    FetchOptions? options,
    Future<void>? abortSignal,
    ByteRange? range,
    DownloadProgressCallback? onProgress,
  }) {
    return _handleRequest(
      HttpMethod.get,
      url,
      null,
      options,
      readOnly: true,
      abortSignal: abortSignal,
      range: range,
      onProgress: onProgress,
    );
  }

  /// Throws when [streamedResponse] to a request for [range] is a success
  /// other than 206 Partial Content, after releasing its body.
  Future<void> _requirePartialContent(
    http.StreamedResponse streamedResponse,
    ByteRange range,
  ) async {
    final statusCode = streamedResponse.statusCode;
    if (!isSuccessStatusCode(statusCode) || statusCode == 206) return;
    await streamedResponse.stream.listen(null).cancel();
    throw StorageException(
      'Expected status 206 for the range ${range.headerValue}, but got the '
      'whole file with status $statusCode',
      requestId: streamedResponse.headers.requestId,
      traceId: streamedResponse.request?.headers.traceId,
    );
  }

  /// Performs a GET request and returns the response once its head arrives,
  /// without reading the body.
  ///
  /// A non-success response throws a [StorageApiException]. Any success,
  /// including a 200 to a ranged request, is returned as it is. A failure
  /// while the body streams surfaces on the stream as a
  /// [StorageTransportException], except an abort and an exception
  /// [onProgress] throws.
  ///
  /// [onProgress] reports the body as it is yielded. See
  /// [DownloadProgressCallback].
  @internal
  Future<StorageDownload> getStream(
    String url, {
    FetchOptions? options,
    Future<void>? abortSignal,
    DownloadProgressCallback? onProgress,
  }) async {
    final streamedResponse = await _retryRead(
      readOnly: true,
      abortSignal: abortSignal,
      (attempt) async {
        final idleTimeout = IdleTimeout(requestTimeout);
        final request = _createRequest(
          HttpMethod.get,
          url,
          options,
          idleTimeout,
          abortSignal,
        )..headers.addAll(attempt.retryHeaders);

        storageLogger.finest(
          () => 'Request: GET (stream) ${Uri.parse(url).loggable}',
        );
        final response = attempt.head = await _send(request, idleTimeout);

        if (!isSuccessStatusCode(response.statusCode)) {
          final errorResponse = await _read(response);
          throw _handleError(
            errorResponse,
            errorResponse.request?.url,
            options,
          );
        }
        return response;
      },
    );
    final request = streamedResponse.request;

    final progress = onProgress == null
        ? null
        : _DownloadProgress(onProgress, streamedResponse);
    final body = (progress?.response ?? streamedResponse).stream.transform(
      StreamTransformer.fromHandlers(
        handleData: (List<int> chunk, EventSink<Uint8List> sink) =>
            sink.add(chunk is Uint8List ? chunk : Uint8List.fromList(chunk)),
        handleError: (error, stackTrace, sink) {
          final isPassedThrough =
              error is! Exception ||
              error is http.RequestAbortedException ||
              error is SupabaseException ||
              identical(error, progress?.callbackError?.$1);
          sink.addError(
            isPassedThrough ? error : _transportException(request, error),
            stackTrace,
          );
        },
      ),
    );
    return StorageDownload(
      _subscribePaused(body),
      statusCode: streamedResponse.statusCode,
      headers: streamedResponse.headers,
      contentLength: _bodyLength(streamedResponse),
    );
  }

  /// Listens to [body] at once and holds it paused until the returned stream
  /// is listened to, so that an abort or a cancellation before then still
  /// reaches the HTTP client and releases the connection.
  Stream<Uint8List> _subscribePaused(Stream<Uint8List> body) {
    final controller = StreamController<Uint8List>(sync: true);
    final subscription = body.listen(
      controller.add,
      onError: controller.addError,
      onDone: () => unawaited(controller.close()),
    )..pause();
    controller
      ..onListen = subscription.resume
      ..onPause = subscription.pause
      ..onResume = subscription.resume
      ..onCancel = subscription.cancel;
    return controller.stream;
  }

  /// Performs a POST request, retried like a GET request when [readOnly]
  /// marks it as one that changes nothing on the server.
  Future<T> post<T>(
    String url,
    Map<String, dynamic>? body, {
    FetchOptions? options,
    bool readOnly = false,
  }) {
    return _handleRequest(
      HttpMethod.post,
      url,
      body,
      options,
      readOnly: readOnly,
    );
  }

  Future<T> put<T>(
    String url,
    Map<String, dynamic>? body, {
    FetchOptions? options,
  }) {
    return _handleRequest(HttpMethod.put, url, body, options);
  }

  Future<T> delete<T>(
    String url,
    Map<String, dynamic>? body, {
    FetchOptions? options,
  }) {
    return _handleRequest(HttpMethod.delete, url, body, options);
  }

  /// Sends one request of the tus protocol and returns the response whatever
  /// its status, so the caller can tell the statuses tus gives a meaning
  /// apart. [createBody] streams the request body, and [abortSignal] aborts
  /// the request.
  ///
  /// A request that never receives a response throws a
  /// [StorageTransportException].
  Future<http.Response> sendTus(
    HttpMethod method,
    Uri url,
    Map<String, String> headers, {
    Stream<List<int>> Function()? createBody,
    int? contentLength,
    Future<void>? abortSignal,
  }) async {
    final idleTimeout = IdleTimeout(requestTimeout);
    final request = _UploadRequest(
      method.value,
      url,
      () => idleTimeout.watchRequestBody(
        createBody?.call() ?? const Stream.empty(),
      ),
      abortTrigger: idleTimeout.abortTrigger(abortSignal),
    );
    request
      ..headers.addAll(headers)
      ..contentLength = contentLength ?? (createBody == null ? 0 : null);
    storageLogger.finest(
      () => 'Request: ${method.value} ${url.loggable}',
    );
    return _read(await _send(request, idleTimeout));
  }

  /// The [StorageApiException] for an error [response], whose body is the
  /// JSON error envelope of storage or, as the tus routes answer, plain text.
  StorageApiException apiException(http.Response response) =>
      _handleError(response, response.request?.url, null);

  /// The media type a file at [path] is stored with unless the upload names
  /// one, guessed from [fallbackPath] when [path] tells nothing.
  String contentTypeFor(String path, {String? fallbackPath}) =>
      _parseMediaType(path, fallbackPath).toString();

  /// The content type of an upload: the one [fileOptions] names, or the one
  /// guessed from [path], then from [fallbackPath].
  String _uploadContentType(
    FileOptions fileOptions,
    String path, [
    String? fallbackPath,
  ]) => MediaType.parse(
    fileOptions.contentType ?? contentTypeFor(path, fallbackPath: fallbackPath),
  ).toString();

  /// Uploads [file] with [method], streaming it from disk.
  Future<Map<String, dynamic>> uploadFile(
    HttpMethod method,
    String url,
    File file,
    FileOptions fileOptions, {
    FetchOptions? options,
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) async {
    final int contentLength = await file.length();
    return _handleUploadRequest(
      method,
      url,
      () => file.openRead(),
      contentLength,
      _uploadContentType(fileOptions, file.path, Uri.parse(url).path),
      fileOptions,
      options,
      abortSignal,
      onProgress,
    );
  }

  /// Uploads [data] with [method].
  Future<Map<String, dynamic>> uploadBytes(
    HttpMethod method,
    String url,
    Uint8List data,
    FileOptions fileOptions, {
    FetchOptions? options,
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) {
    return _handleUploadRequest(
      method,
      url,
      () => Stream.value(data),
      data.length,
      _uploadContentType(fileOptions, Uri.parse(url).path),
      fileOptions,
      options,
      abortSignal,
      onProgress,
    );
  }

  /// Uploads the bytes of [data] with [method] as they are read.
  Future<Map<String, dynamic>> uploadStream(
    HttpMethod method,
    String url,
    Stream<List<int>> data,
    int? contentLength,
    FileOptions fileOptions, {
    FetchOptions? options,
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) {
    return _handleUploadRequest(
      method,
      url,
      () => data,
      contentLength,
      _uploadContentType(fileOptions, Uri.parse(url).path),
      fileOptions,
      options,
      abortSignal,
      onProgress,
    );
  }
}

/// One attempt of a read: the headers that mark it as a retry, and the head
/// of its response once that arrived.
final class _ReadAttempt {
  _ReadAttempt(this.retryHeaders);

  final Map<String, String> retryHeaders;
  http.BaseResponse? head;
}

/// A request whose body is created when it is finalized, so a file is only
/// opened once the request is sent.
final class _UploadRequest extends http.BaseRequest with http.Abortable {
  _UploadRequest(
    super.method,
    super.url,
    this._createBody, {
    this.abortTrigger,
  });

  final Stream<List<int>> Function() _createBody;

  @override
  final Future<void>? abortTrigger;

  @override
  http.ByteStream finalize() {
    super.finalize();
    return http.ByteStream(_createBody());
  }
}

/// Remembers what a progress callback threw, which fails the transfer instead
/// of an error of the HTTP client.
mixin _CallbackFailure {
  (Object, StackTrace)? callbackError;

  void guardCallback(void Function() callback) {
    try {
      callback();
    } catch (error, stackTrace) {
      callbackError ??= (error, stackTrace);
      rethrow;
    }
  }

  void rethrowCallbackError() {
    final callbackError = this.callbackError;
    if (callbackError == null) return;
    Error.throwWithStackTrace(callbackError.$1, callbackError.$2);
  }
}

/// Reports the progress of the body an upload sends.
///
/// Nothing reports once the upload is [finish]ed, and a body that yields no
/// bytes reports `0` of `0` once.
final class _UploadProgress with _CallbackFailure {
  _UploadProgress(this._onProgress, this._totalBytes);

  final UploadProgressCallback _onProgress;
  final int? _totalBytes;
  var _finished = false;

  Stream<List<int>> watch(Stream<List<int>> body) async* {
    var reported = false;
    var sentBytes = 0;
    await for (final chunk in sliceRequestBody(body)) {
      yield chunk;
      if (chunk.isEmpty) continue;
      sentBytes += chunk.length;
      reported = _report(sentBytes);
    }
    if (!reported) _report(0, totalBytes: _totalBytes ?? 0);
  }

  bool _report(int sentBytes, {int? totalBytes}) {
    if (_finished) return false;
    guardCallback(() => _onProgress(sentBytes, totalBytes ?? _totalBytes));
    return true;
  }

  void finish() => _finished = true;
}

/// The number of bytes the body of [response] yields: its `Content-Length`,
/// unknown when the response has a `Content-Encoding`, since the HTTP stack
/// may decode the body so that its length no longer matches.
int? _bodyLength(http.StreamedResponse response) {
  final contentEncoding = response.headers.header('content-encoding')?.trim();
  final hasEncoding =
      contentEncoding != null &&
      contentEncoding.isNotEmpty &&
      contentEncoding.toLowerCase() != 'identity';
  final contentLength = response.contentLength;
  return hasEncoding || contentLength == null || contentLength < 0
      ? null
      : contentLength;
}

/// Reports the body of a successful download as it reaches the caller.
///
/// The total is the [_bodyLength] of the response. A body that yields no
/// bytes reports `0` of `0` once, and nothing is reported after the body
/// fails.
final class _DownloadProgress with _CallbackFailure {
  _DownloadProgress(this._onProgress, http.StreamedResponse source)
    : _totalBytes = _bodyLength(source) {
    response = http.StreamedResponse(
      _watch(source.stream),
      source.statusCode,
      contentLength: source.contentLength,
      request: source.request,
      headers: source.headers,
      isRedirect: source.isRedirect,
      persistentConnection: source.persistentConnection,
      reasonPhrase: source.reasonPhrase,
    );
  }

  final DownloadProgressCallback _onProgress;
  final int? _totalBytes;
  late final http.StreamedResponse response;

  Stream<List<int>> _watch(Stream<List<int>> body) async* {
    var receivedBytes = 0;
    var reported = false;
    await for (final chunk in body) {
      yield chunk;
      if (chunk.isEmpty) continue;
      receivedBytes += chunk.length;
      _report(receivedBytes);
      reported = true;
    }
    if (!reported) _report(0, totalBytes: _totalBytes ?? 0);
  }

  void _report(int receivedBytes, {int? totalBytes}) => guardCallback(
    () => _onProgress(receivedBytes, totalBytes ?? _totalBytes),
  );
}

final _seconds = RegExp(r'^\d+$');

String _cacheControlHeader(String cacheControl) =>
    _seconds.hasMatch(cacheControl) ? 'max-age=$cacheControl' : cacheControl;
