import 'dart:typed_data';

import 'package:http/http.dart' show RequestAbortedException;
import 'package:meta/meta.dart';
import 'package:supabase_storage/src/fetch.dart';
import 'package:supabase_storage/src/resumable_upload.dart';
import 'package:supabase_storage/src/storage_download.dart';
import 'package:supabase_storage/src/types.dart';
import 'package:supabase_common/supabase_common.dart';

import 'file_stub.dart' if (dart.library.io) './file_io.dart';

/// API namespace for managing the objects within a bucket, obtained with
/// `SupabaseStorageClient.from`.
///
/// A method that puts an object path in the request URL throws an
/// [ArgumentError] for a path with a `.` or `..` segment, since the URL would
/// resolve it to a route outside the bucket.
class StorageFileApi {
  @internal
  StorageFileApi(
    this.url,
    Map<String, String> headers,
    this.bucketId,
    this._retryOptions,
    this._storageFetch,
    this._resumableUploadRegistry,
  ) : _headers = {...headers};

  /// The storage endpoint requests are sent to.
  final String url;
  Map<String, String> _headers;

  /// The ID of the bucket this namespace operates on.
  final String? bucketId;
  final SupabaseRetryOptions _retryOptions;
  final Fetch _storageFetch;
  final ResumableUploadRegistry _resumableUploadRegistry;

  /// The headers used for requests, as an unmodifiable view.
  ///
  /// Use [setHeader] to add one instead of mutating them here.
  Map<String, String> get headers => Map.unmodifiable(_headers);

  /// Sets an HTTP header for subsequent requests.
  ///
  /// Creates a shallow copy of headers to avoid mutating shared state.
  /// Returns this for method chaining.
  ///
  /// ```dart
  /// storage.from('bucket').setHeader('x-custom-header', 'value').upload(...);
  /// ```
  StorageFileApi setHeader(String key, String value) {
    _headers = {..._headers, key: value};
    return this;
  }

  String _getFinalPath(String path) {
    // Percent-encode each segment (RFC 3986) so object keys containing
    // characters like `?`, `#`, `%` or spaces don't corrupt the request URL
    // (for example a `?` being parsed as the start of the query string). `/`
    // separators and characters that are already valid in a path segment
    // (such as `:` in ISO-8601 timestamps) are preserved, so URLs for existing
    // valid keys are unchanged. A `.` or `..` segment is rejected, since URL
    // parsing would resolve it to a route outside the bucket.
    final segments = _removeEmptyFolders(path).split('/');
    if (segments.any((segment) => segment == '.' || segment == '..')) {
      throw ArgumentError.value(
        path,
        'path',
        'Must not contain a "." or ".." segment',
      );
    }
    final encodedPath = Uri(pathSegments: segments).path;
    return '$_encodedBucketId/$encodedPath';
  }

  /// The server puts the object key into the signed URLs it returns without
  /// encoding it, so a `#` or `?` in the key would end the path and cut off
  /// the `token` query parameter.
  String _encodeSignedUrlPath(String signedUrl) {
    final queryStart = signedUrl.lastIndexOf('?token=');
    if (queryStart == -1) return signedUrl;
    final path = signedUrl
        .substring(0, queryStart)
        .replaceAll('#', '%23')
        .replaceAll('?', '%3F');
    return '$path${signedUrl.substring(queryStart)}';
  }

  late final String _encodedBucketId = encodePathSegment(
    '$bucketId',
    name: 'bucketId',
  );

  String _removeEmptyFolders(String path) {
    return _normalizePrefix(path).replaceAll(RegExp(r'/$'), '');
  }

  /// Normalizes [prefix] like an object path but keeps a trailing `/`.
  String _normalizePrefix(String prefix) {
    return prefix.replaceAll(RegExp(r'/+'), '/').replaceAll(RegExp(r'^/'), '');
  }

  FetchOptions get _fetchOptions => FetchOptions(_headers);

  UploadResponse _uploadResponse(String cleanPath, Map<String, dynamic> data) {
    return UploadResponse(
      id: data.field<String?>('Id'),
      path: cleanPath,
      fullPath: data.field<String>('Key'),
    );
  }

  /// Uploads a file to an existing bucket.
  ///
  /// [path] is the relative file path without the bucket ID. Should be of the
  /// format `folder/subfolder/filename.png`. The bucket must already
  /// exist before attempting to upload.
  ///
  /// [file] is the File object to be stored in the bucket. It is streamed
  /// from disk, so it never has to be in memory as a whole.
  ///
  /// [fileOptions] HTTP headers. For example `cacheControl`
  ///
  /// [retryOptions] overrides the retry configuration of the storage client
  /// for this upload.
  ///
  /// {@template storage_upload_progress}
  /// [onProgress] is called as the file is sent with the bytes sent so far and
  /// the total. See [UploadProgressCallback].
  /// {@endtemplate}
  ///
  /// {@template storage_abort_signal}
  /// [abortSignal] aborts the in-flight request when the provided [Future]
  /// completes, and stops any remaining retries. It must not complete with an
  /// error. On abort, a [RequestAbortedException] is thrown. This is useful
  /// for cancelling a transfer in response to an event or for setting a
  /// timeout:
  ///
  /// ```dart
  /// // Event based
  /// final abortSignal = Completer<void>();
  /// abortSignal.complete(); // Call in some event handler to abort
  ///
  /// try {
  ///   await supabase.storage
  ///       .from('avatars')
  ///       .upload('avatar.png', file, abortSignal: abortSignal.future);
  /// } on RequestAbortedException catch (error) {
  ///   print('Upload was aborted: $error');
  /// }
  ///
  /// // Timer based
  /// await supabase.storage.from('avatars').download(
  ///   'avatar.png',
  ///   abortSignal: Future.delayed(Duration(seconds: 30)),
  /// );
  /// ```
  /// {@endtemplate}
  ///
  /// Returns an [UploadResponse] with the id, path and full path of the
  /// stored object.
  Future<UploadResponse> upload(
    String path,
    File file, {
    FileOptions fileOptions = const FileOptions(),
    SupabaseRetryOptions? retryOptions,
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) async {
    final cleanPath = _removeEmptyFolders(path);
    final finalPath = _getFinalPath(cleanPath);
    final response = await _storageFetch.uploadFile(
      HttpMethod.post,
      '$url/object/$finalPath',
      file,
      fileOptions,
      options: _fetchOptions,
      retryOptions: retryOptions ?? _retryOptions,
      idempotent: fileOptions.upsert,
      abortSignal: abortSignal,
      onProgress: onProgress,
    );

    return _uploadResponse(cleanPath, response);
  }

  /// Uploads a binary file to an existing bucket. Can be used on the web.
  ///
  /// [path] is the relative file path without the bucket ID. Should be of the
  /// format `folder/subfolder/filename.png`. The bucket must already
  /// exist before attempting to upload.
  ///
  /// [data] is the binary file data to be stored in the bucket.
  ///
  /// [fileOptions] HTTP headers. For example `cacheControl`
  ///
  /// [retryOptions] overrides the retry configuration of the storage client
  /// for this upload.
  ///
  /// {@macro storage_upload_progress}
  ///
  /// {@macro storage_abort_signal}
  ///
  /// Returns an [UploadResponse] with the id, path and full path of the
  /// stored object.
  Future<UploadResponse> uploadBinary(
    String path,
    Uint8List data, {
    FileOptions fileOptions = const FileOptions(),
    SupabaseRetryOptions? retryOptions,
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) async {
    final cleanPath = _removeEmptyFolders(path);
    final finalPath = _getFinalPath(cleanPath);
    final response = await _storageFetch.uploadBytes(
      HttpMethod.post,
      '$url/object/$finalPath',
      data,
      fileOptions,
      options: _fetchOptions,
      retryOptions: retryOptions ?? _retryOptions,
      idempotent: fileOptions.upsert,
      abortSignal: abortSignal,
      onProgress: onProgress,
    );

    return _uploadResponse(cleanPath, response);
  }

  /// Uploads a byte stream to an existing bucket.
  ///
  /// [path] is the relative file path without the bucket ID. Should be of the
  /// format `folder/subfolder/filename.png`. The bucket must already
  /// exist before attempting to upload.
  ///
  /// [data] yields the bytes to be stored in the bucket. They are sent as they
  /// arrive, so the file never has to be in memory as a whole.
  ///
  /// {@template storage_upload_stream}
  /// [contentLength] is the total number of bytes [data] yields. When it is
  /// given, the server rejects a file over the bucket's size limit before any
  /// bytes are transferred. When it is `null`, the body is sent with chunked
  /// transfer encoding.
  ///
  /// A stream can only be listened to once, so the upload is never retried.
  /// Open a new stream and call again to retry.
  /// {@endtemplate}
  ///
  /// [fileOptions] HTTP headers. For example `cacheControl`
  ///
  /// {@macro storage_upload_progress}
  ///
  /// {@macro storage_abort_signal}
  ///
  /// Returns an [UploadResponse] with the id, path and full path of the
  /// stored object.
  Future<UploadResponse> uploadStream(
    String path,
    Stream<List<int>> data, {
    int? contentLength,
    FileOptions fileOptions = const FileOptions(),
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) async {
    final cleanPath = _removeEmptyFolders(path);
    final finalPath = _getFinalPath(cleanPath);
    final response = await _storageFetch.uploadStream(
      HttpMethod.post,
      '$url/object/$finalPath',
      data,
      contentLength,
      fileOptions,
      options: _fetchOptions,
      abortSignal: abortSignal,
      onProgress: onProgress,
    );

    return _uploadResponse(cleanPath, response);
  }

  /// Uploads a file in chunks with the tus protocol, so a large upload can
  /// be paused, resumed, cancelled, and continued after the app restarts.
  ///
  /// [path] is the relative file path without the bucket ID. Should be of the
  /// format `folder/subfolder/filename.png`. The bucket must already
  /// exist before attempting to upload.
  ///
  /// [file] is read from disk one chunk at a time.
  ///
  /// {@template storage_resumable_upload}
  /// [fileOptions] sets the content type, cache control, upsert and metadata
  /// of the object as it does for [upload]. Its headers are sent with every
  /// request of the returned [ResumableUpload], but are not recorded, so an
  /// upload continued after a restart goes without them.
  ///
  /// [token] is a token generated by [createSignedUploadUrl], to upload
  /// without authentication. The upsert flag is then the one the token was
  /// created with. The token is recorded with the upload, so that it can
  /// continue after a restart.
  ///
  /// The upload starts right away. The returned [ResumableUpload] reports its
  /// progress, controls it, and completes with the stored object:
  ///
  /// ```dart
  /// final upload = supabase.storage
  ///     .from('videos')
  ///     .resumableUpload('holiday.mp4', file);
  /// upload.progress.listen((progress) {
  ///   print('${progress.bytesUploaded} of ${progress.totalBytes}');
  /// });
  /// final response = await upload.done;
  /// ```
  ///
  /// The first chunk is sent after the upload is created and recorded, so an
  /// interruption never loses more than the request creating it.
  /// {@endtemplate}
  ResumableUpload resumableUpload(
    String path,
    File file, {
    FileOptions fileOptions = const FileOptions(),
    String? token,
  }) {
    return _startResumableUpload(
      path,
      ResumableUploadSource.file(file),
      fileOptions,
      token,
      contentTypePath: file.path,
    );
  }

  /// Uploads binary data in chunks with the tus protocol, so a large upload
  /// can be paused, resumed, cancelled, and continued after the app restarts.
  /// Can be used on the web.
  ///
  /// [path] is the relative file path without the bucket ID. Should be of the
  /// format `folder/subfolder/filename.png`. The bucket must already
  /// exist before attempting to upload.
  ///
  /// [data] is the binary file data to be stored in the bucket.
  ///
  /// {@macro storage_resumable_upload}
  ResumableUpload resumableUploadBinary(
    String path,
    Uint8List data, {
    FileOptions fileOptions = const FileOptions(),
    String? token,
  }) {
    return _startResumableUpload(
      path,
      ResumableUploadSource.bytes(data),
      fileOptions,
      token,
    );
  }

  ResumableUpload _startResumableUpload(
    String path,
    ResumableUploadSource source,
    FileOptions fileOptions,
    String? token, {
    String? contentTypePath,
  }) {
    final cleanPath = _removeEmptyFolders(path);
    return _resumableUploadRegistry.start(
      bucketId: bucketId!,
      path: cleanPath,
      source: source,
      contentType:
          fileOptions.contentType ??
          _storageFetch.contentTypeFor(
            contentTypePath ?? cleanPath,
            fallbackPath: cleanPath,
          ),
      fileOptions: fileOptions,
      headers: _headers,
      token: token,
    );
  }

  /// Upload a file with a token generated from `createUploadSignedUrl`.
  ///
  /// [path] The file path, including the file name. Should be of the format
  /// `folder/subfolder/filename.png`. The bucket must already exist before
  /// attempting to upload.
  ///
  /// [token] The token generated from `createUploadSignedUrl`
  ///
  /// [file] The body of the file to be stored in the bucket.
  ///
  /// Returns an [UploadResponse] with the path and full path of the stored
  /// object. [UploadResponse.id] is `null`, because the server does not
  /// report it for uploads through a signed URL.
  ///
  /// [retryOptions] overrides the retry configuration of the storage client
  /// for this upload.
  ///
  /// {@macro storage_upload_progress}
  ///
  /// {@macro storage_abort_signal}
  Future<UploadResponse> uploadToSignedUrl(
    String path,
    String token,
    File file, {
    FileOptions fileOptions = const FileOptions(),
    SupabaseRetryOptions? retryOptions,
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) async {
    final cleanPath = _removeEmptyFolders(path);
    final finalPath = _getFinalPath(cleanPath);
    var requestUrl = Uri.parse('$url/object/upload/sign/$finalPath');
    requestUrl = requestUrl.replace(queryParameters: {'token': token});

    final response = await _storageFetch.uploadFile(
      HttpMethod.put,
      requestUrl.toString(),
      file,
      fileOptions,
      options: _fetchOptions,
      retryOptions: retryOptions ?? _retryOptions,
      idempotent: false,
      abortSignal: abortSignal,
      onProgress: onProgress,
    );

    return _uploadResponse(cleanPath, response);
  }

  /// Upload a binary file with a token generated from `createUploadSignedUrl`.
  ///
  /// [path] The file path, including the file name. Should be of the format
  /// `folder/subfolder/filename.png`. The bucket must already exist before
  /// attempting to upload.
  ///
  /// [token] The token generated from `createUploadSignedUrl`
  ///
  /// [data] The body of the binary file to be stored in the bucket.
  ///
  /// Returns an [UploadResponse] with the path and full path of the stored
  /// object. [UploadResponse.id] is `null`, because the server does not
  /// report it for uploads through a signed URL.
  ///
  /// [retryOptions] overrides the retry configuration of the storage client
  /// for this upload.
  ///
  /// {@macro storage_upload_progress}
  ///
  /// {@macro storage_abort_signal}
  Future<UploadResponse> uploadBinaryToSignedUrl(
    String path,
    String token,
    Uint8List data, {
    FileOptions fileOptions = const FileOptions(),
    SupabaseRetryOptions? retryOptions,
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) async {
    final cleanPath = _removeEmptyFolders(path);
    final finalPath = _getFinalPath(cleanPath);
    var requestUrl = Uri.parse('$url/object/upload/sign/$finalPath');
    requestUrl = requestUrl.replace(queryParameters: {'token': token});

    final response = await _storageFetch.uploadBytes(
      HttpMethod.put,
      requestUrl.toString(),
      data,
      fileOptions,
      options: _fetchOptions,
      retryOptions: retryOptions ?? _retryOptions,
      idempotent: false,
      abortSignal: abortSignal,
      onProgress: onProgress,
    );

    return _uploadResponse(cleanPath, response);
  }

  /// Upload a byte stream with a token generated from `createUploadSignedUrl`.
  ///
  /// [path] The file path, including the file name. Should be of the format
  /// `folder/subfolder/filename.png`. The bucket must already exist before
  /// attempting to upload.
  ///
  /// [token] The token generated from `createUploadSignedUrl`
  ///
  /// [data] yields the bytes to be stored in the bucket. They are sent as they
  /// arrive, so the file never has to be in memory as a whole.
  ///
  /// {@macro storage_upload_stream}
  ///
  /// Returns an [UploadResponse] with the path and full path of the stored
  /// object. [UploadResponse.id] is `null`, because the server does not
  /// report it for uploads through a signed URL.
  ///
  /// {@macro storage_upload_progress}
  ///
  /// {@macro storage_abort_signal}
  Future<UploadResponse> uploadStreamToSignedUrl(
    String path,
    String token,
    Stream<List<int>> data, {
    int? contentLength,
    FileOptions fileOptions = const FileOptions(),
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) async {
    final cleanPath = _removeEmptyFolders(path);
    final finalPath = _getFinalPath(cleanPath);
    var requestUrl = Uri.parse('$url/object/upload/sign/$finalPath');
    requestUrl = requestUrl.replace(queryParameters: {'token': token});

    final response = await _storageFetch.uploadStream(
      HttpMethod.put,
      requestUrl.toString(),
      data,
      contentLength,
      fileOptions,
      options: _fetchOptions,
      abortSignal: abortSignal,
      onProgress: onProgress,
    );

    return _uploadResponse(cleanPath, response);
  }

  /// Creates a signed upload URL.
  ///
  /// Signed upload URLs can be used to upload files to the bucket without
  /// further authentication. The storage server decides how long they stay
  /// valid, so the expiry cannot be chosen per request.
  ///
  /// [path] The file path, including the current file name. For example
  /// `folder/image.png`.
  ///
  /// When [upsert] is `true` the signed URL allows overwriting an existing
  /// file at [path]. It defaults to `false`.
  Future<SignedUploadUrlResponse> createSignedUploadUrl(
    String path, {
    bool upsert = false,
  }) async {
    final cleanPath = _removeEmptyFolders(path);
    final finalPath = _getFinalPath(cleanPath);

    final data = await _storageFetch.post<Map<String, dynamic>>(
      '$url/object/upload/sign/$finalPath',
      {},
      options: FetchOptions({
        ..._headers,
        if (upsert) 'x-upsert': 'true',
      }),
    );

    final signedUrl = Uri.parse(
      '$url${_encodeSignedUrlPath('${data['url']}')}',
    );

    final token = signedUrl.queryParameters['token'];

    if (token == null || token.isEmpty) {
      throw StorageException('No token returned by API');
    }

    return SignedUploadUrlResponse(
      signedUrl: signedUrl.toString(),
      path: cleanPath,
      token: token,
    );
  }

  /// Replaces an existing file at the specified path with a new one.
  ///
  /// [path] is the relative file path without the bucket ID. Should be of the
  /// format `folder/subfolder/filename.png`. The bucket must already
  /// exist before attempting to upload.
  /// [file] is the file object to be stored in the bucket.
  ///
  /// [fileOptions] HTTP headers. For example `cacheControl`
  ///
  /// [retryOptions] overrides the retry configuration of the storage client
  /// for this upload.
  ///
  /// {@macro storage_upload_progress}
  ///
  /// {@macro storage_abort_signal}
  ///
  /// Returns an [UploadResponse] with the id, path and full path of the
  /// stored object.
  Future<UploadResponse> update(
    String path,
    File file, {
    FileOptions fileOptions = const FileOptions(),
    SupabaseRetryOptions? retryOptions,
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) async {
    final cleanPath = _removeEmptyFolders(path);
    final finalPath = _getFinalPath(cleanPath);
    final response = await _storageFetch.uploadFile(
      HttpMethod.put,
      '$url/object/$finalPath',
      file,
      fileOptions,
      options: _fetchOptions,
      retryOptions: retryOptions ?? _retryOptions,
      idempotent: true,
      abortSignal: abortSignal,
      onProgress: onProgress,
    );

    return _uploadResponse(cleanPath, response);
  }

  /// Replaces an existing file at the specified path with a new one. Can be
  /// used on the web.
  ///
  /// [path] is the relative file path without the bucket ID. Should be of the
  /// format `folder/subfolder/filename.png`. The bucket must already
  /// exist before attempting to upload.
  ///
  /// [data] is the binary file data to be stored in the bucket.
  ///
  /// [fileOptions] HTTP headers. For example `cacheControl`
  ///
  /// [retryOptions] overrides the retry configuration of the storage client
  /// for this upload.
  ///
  /// {@macro storage_upload_progress}
  ///
  /// {@macro storage_abort_signal}
  ///
  /// Returns an [UploadResponse] with the id, path and full path of the
  /// stored object.
  Future<UploadResponse> updateBinary(
    String path,
    Uint8List data, {
    FileOptions fileOptions = const FileOptions(),
    SupabaseRetryOptions? retryOptions,
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) async {
    final cleanPath = _removeEmptyFolders(path);
    final finalPath = _getFinalPath(cleanPath);
    final response = await _storageFetch.uploadBytes(
      HttpMethod.put,
      '$url/object/$finalPath',
      data,
      fileOptions,
      options: _fetchOptions,
      retryOptions: retryOptions ?? _retryOptions,
      idempotent: true,
      abortSignal: abortSignal,
      onProgress: onProgress,
    );

    return _uploadResponse(cleanPath, response);
  }

  /// Replaces an existing file at the specified path with a byte stream.
  ///
  /// [path] is the relative file path without the bucket ID. Should be of the
  /// format `folder/subfolder/filename.png`. The bucket must already
  /// exist before attempting to upload.
  ///
  /// [data] yields the bytes to be stored in the bucket. They are sent as they
  /// arrive, so the file never has to be in memory as a whole.
  ///
  /// {@macro storage_upload_stream}
  ///
  /// [fileOptions] HTTP headers. For example `cacheControl`
  ///
  /// {@macro storage_upload_progress}
  ///
  /// {@macro storage_abort_signal}
  ///
  /// Returns an [UploadResponse] with the id, path and full path of the
  /// stored object.
  Future<UploadResponse> updateStream(
    String path,
    Stream<List<int>> data, {
    int? contentLength,
    FileOptions fileOptions = const FileOptions(),
    Future<void>? abortSignal,
    UploadProgressCallback? onProgress,
  }) async {
    final cleanPath = _removeEmptyFolders(path);
    final finalPath = _getFinalPath(cleanPath);
    final response = await _storageFetch.uploadStream(
      HttpMethod.put,
      '$url/object/$finalPath',
      data,
      contentLength,
      fileOptions,
      options: _fetchOptions,
      abortSignal: abortSignal,
      onProgress: onProgress,
    );

    return _uploadResponse(cleanPath, response);
  }

  /// Moves an existing file.
  ///
  /// [fromPath] is the original file path, including the current file name. For
  /// example `folder/image.png`.
  /// [toPath] is the new file path, including the new file name. For example
  /// `folder/image-new.png`.
  ///
  /// When moving to a different bucket, you have to specify the
  /// [destinationBucket].
  ///
  /// [sourceVersionId] moves that version of the file instead of the current
  /// one. Moving a version onto its own path makes it the current version
  /// again.
  Future<void> move(
    String fromPath,
    String toPath, {
    String? destinationBucket,
    String? sourceVersionId,
  }) async {
    await _storageFetch.post(
      '$url/object/move',
      {
        'bucketId': bucketId,
        'sourceKey': _removeEmptyFolders(fromPath),
        'destinationKey': _removeEmptyFolders(toPath),
        'destinationBucket': ?destinationBucket,
        'sourceVersionId': ?sourceVersionId,
      },
      options: _fetchOptions,
    );
  }

  /// Copies an existing file.
  ///
  /// [fromPath] is the original file path, including the current file name. For
  /// example `folder/image.png`.
  ///
  /// [toPath] is the new file path, including the new file name. For example
  /// `folder/image-copy.png`.
  ///
  /// When copying to a different bucket, you have to specify the
  /// [destinationBucket].
  ///
  /// [sourceVersionId] copies that version of the file instead of the current
  /// one.
  ///
  /// Returns where the copy was stored.
  Future<UploadResponse> copy(
    String fromPath,
    String toPath, {
    String? destinationBucket,
    String? sourceVersionId,
  }) async {
    final destinationKey = _removeEmptyFolders(toPath);
    final response = await _storageFetch.post<Map<String, dynamic>>(
      '$url/object/copy',
      {
        'bucketId': bucketId,
        'sourceKey': _removeEmptyFolders(fromPath),
        'destinationKey': destinationKey,
        'destinationBucket': ?destinationBucket,
        'sourceVersionId': ?sourceVersionId,
      },
      options: _fetchOptions,
    );
    return _uploadResponse(destinationKey, response);
  }

  /// Create signed URL to download file without requiring permissions. This URL
  /// can be valid for a set number of seconds.
  ///
  /// [path] is the file path to be downloaded, including the current file
  /// names. For example: `createdSignedUrl('folder/image.png')`.
  ///
  /// [expiresIn] is the number of seconds until the signed URL expire. For
  /// example, `60` for a URL which are valid for one minute.
  ///
  /// [transform] adds image transformations parameters to the generated url.
  ///
  /// [download] triggers the file to be downloaded rather than opened in the
  /// browser by setting the response's `Content-Disposition` header. Use
  /// [DownloadBehavior.withOriginalName] to keep the original file name or
  /// [DownloadBehavior.named] to override it.
  ///
  /// [cacheNonce] appends a `cacheNonce` query parameter to the URL to bypass
  /// CDN caching for a specific file version.
  ///
  /// [versionId] signs that version of the file instead of the current one.
  Future<String> createSignedUrl(
    String path,
    int expiresIn, {
    TransformOptions? transform,
    DownloadBehavior? download,
    String? cacheNonce,
    String? versionId,
  }) async {
    final finalPath = _getFinalPath(path);
    final options = _fetchOptions;
    final transformParameters = transform?.toQueryParameters;
    final response = await _storageFetch.post<Map<String, dynamic>>(
      '$url/object/sign/$finalPath',
      {
        'expiresIn': expiresIn,
        if (transformParameters != null && transformParameters.isNotEmpty)
          'transform': transformParameters,
        'versionId': ?versionId,
      },
      options: options,
    );
    final signedUrlPath = response.field<String?>('signedURL');
    if (signedUrlPath == null) {
      throw StorageException('No signed URL returned by API');
    }
    return _withUrlOptions(
      '$url$signedUrlPath',
      download: download,
      cacheNonce: cacheNonce,
    );
  }

  /// Create signed URLs to download files without requiring permissions. These
  /// URLs can be valid for a set number of seconds.
  ///
  /// Returns one [SignedUrlResult] per requested path. Each result is either a
  /// [SignedUrlSuccess] (with a ready-to-use signed URL) or a
  /// [SignedUrlFailure] (when the server could not sign that path, e.g. the
  /// file does not exist).
  ///
  /// [paths] is the file paths to be downloaded, including the current file
  /// names. For example: `createSignedUrls(['folder/image.png',
  /// 'folder2/image2.png'])`.
  ///
  /// [expiresIn] is the number of seconds until the signed URLs expire. For
  /// example, `60` for URLs which are valid for one minute.
  ///
  /// [download] triggers the files to be downloaded rather than opened in the
  /// browser by setting the response's `Content-Disposition` header. Use
  /// [DownloadBehavior.withOriginalName] to keep the original file name or
  /// [DownloadBehavior.named] to override it.
  ///
  /// [cacheNonce] appends a `cacheNonce` query parameter to each URL to bypass
  /// CDN caching for a specific file version.
  Future<List<SignedUrlResult>> createSignedUrls(
    List<String> paths,
    int expiresIn, {
    DownloadBehavior? download,
    String? cacheNonce,
  }) async {
    final options = _fetchOptions;
    final response = await _storageFetch.post<List<dynamic>>(
      '$url/object/sign/$_encodedBucketId',
      {
        'expiresIn': expiresIn,
        'paths': paths.map(_removeEmptyFolders).toList(),
      },
      options: options,
    );
    return jsonObjectList(
      response,
      description: 'the signed URLs',
    ).map<SignedUrlResult>((
      entry,
    ) {
      final signedUrlPath = entry.field<String?>('signedURL');
      final path = entry.field<String?>('path') ?? '';
      if (signedUrlPath != null) {
        return SignedUrlSuccess(
          path: path,
          signedUrl: _withUrlOptions(
            '$url${_encodeSignedUrlPath(signedUrlPath)}',
            download: download,
            cacheNonce: cacheNonce,
          ),
        );
      }
      return SignedUrlFailure(
        path: path,
        error: entry.field<String?>('error') ?? 'Unknown error',
      );
    }).toList();
  }

  /// Downloads a file.
  ///
  /// [path] is the file path to be downloaded, including the path and file
  /// name. For example `download('folder/image.png')`.
  ///
  /// [transform] downloads a transformed variant of the image with the provided
  /// options
  ///
  /// [queryParameters] additional query parameters to be added to the URL
  ///
  /// [cacheNonce] adds a `cacheNonce` query parameter to bypass CDN caching for
  /// a specific file version.
  ///
  /// {@macro storage_abort_signal}
  ///
  /// [versionId] downloads that version of the file instead of the current
  /// one.
  ///
  /// {@template storage_download_range}
  /// [range] downloads only those bytes of the file. See [ByteRange]. A
  /// range of a transformed image fails the download with an
  /// [ArgumentError].
  /// {@endtemplate}
  /// The bytes come without a status, so a server or cache that ignores the
  /// range and answers with the whole file and status 200 fails the download
  /// with a [StorageException] naming the range and the status. To handle
  /// that answer yourself, for example when resuming a download, use
  /// [downloadStream], which returns it with its status.
  ///
  /// [onProgress] is called as the body arrives with the bytes received so far
  /// and the total. See [DownloadProgressCallback].
  Future<Uint8List> download(
    String path, {
    TransformOptions? transform,
    Map<String, String>? queryParameters,
    String? cacheNonce,
    Future<void>? abortSignal,
    String? versionId,
    ByteRange? range,
    DownloadProgressCallback? onProgress,
  }) {
    return Future.sync(
      () => _storageFetch.get(
        _downloadUri(
          path,
          transform: transform,
          queryParameters: queryParameters,
          cacheNonce: cacheNonce,
          versionId: versionId,
          range: range,
        ).toString(),
        options: _downloadOptions(range),
        abortSignal: abortSignal,
        range: range,
        onProgress: onProgress,
      ),
    );
  }

  FetchOptions _downloadOptions(ByteRange? range) {
    return FetchOptions({
      ..._headers,
      'Range': ?range?.headerValue,
    }, noResolveJson: true);
  }

  /// Builds the download URL shared by [download] and [downloadStream],
  /// selecting the render endpoint when an image transformation is requested
  /// and appending transform, [queryParameters], [cacheNonce] and [versionId]
  /// query parameters. Throws an [ArgumentError] for a [range] of a
  /// transformed image.
  Uri _downloadUri(
    String path, {
    TransformOptions? transform,
    Map<String, String>? queryParameters,
    String? cacheNonce,
    String? versionId,
    ByteRange? range,
  }) {
    final transformationQuery = transform?.toQueryParameters ?? {};
    if (range != null && transformationQuery.isNotEmpty) {
      throw ArgumentError.value(
        range,
        'range',
        'cannot be combined with an image transformation',
      );
    }
    final renderPath = transformationQuery.isNotEmpty
        ? 'render/image/authenticated'
        : 'object';

    final query = {
      ...transformationQuery,
      ...?queryParameters,
      'cacheNonce': ?cacheNonce,
      'versionId': ?versionId,
    };

    return Uri.parse(
      '$url/$renderPath/${_getFinalPath(path)}',
    ).replace(queryParameters: query);
  }

  /// Downloads a file as a stream of bytes, without holding the whole file in
  /// memory.
  ///
  /// The future completes once the response head arrives, before any byte of
  /// the body is read, with a [StorageDownload] that carries the status and
  /// the headers and is itself the stream of the body:
  ///
  /// ```dart
  /// final download = await supabase.storage
  ///     .from('videos')
  ///     .downloadStream('intro.mp4');
  /// print('${download.contentLength} bytes of ${download.contentType}');
  /// await for (final chunk in download) {
  ///   print('received ${chunk.length} bytes');
  /// }
  /// ```
  ///
  /// A non-success status throws a [StorageApiException] from the future. A
  /// failure while the body streams, such as a dropped connection or a
  /// timeout, surfaces on the stream as a [StorageTransportException]. The
  /// connection stays open until the body is read to the end or its
  /// subscription is cancelled, which closes it.
  ///
  /// [path] is the file path to be downloaded, including the path and file
  /// name. For example `downloadStream('folder/image.png')`.
  ///
  /// [transform] downloads a transformed variant of the image with the provided
  /// options.
  ///
  /// [queryParameters] additional query parameters to be added to the URL.
  ///
  /// [cacheNonce] adds a `cacheNonce` query parameter to bypass CDN caching for
  /// a specific file version.
  ///
  /// {@macro storage_abort_signal}
  ///
  /// Once the future has completed, the abort surfaces as a
  /// [RequestAbortedException] on the stream, and the stream closes.
  ///
  /// [versionId] downloads that version of the file instead of the current
  /// one.
  ///
  /// {@macro storage_download_range}
  /// A satisfied range is answered with status 206 and a `Content-Range`. A
  /// server or cache that ignores the range answers with the whole file and
  /// status 200, which is returned as it is, so check
  /// [StorageDownload.statusCode] before appending the bytes to a partial
  /// file.
  ///
  /// [onProgress] is called as the body arrives with the bytes received so far
  /// and the total. See [DownloadProgressCallback].
  Future<StorageDownload> downloadStream(
    String path, {
    TransformOptions? transform,
    Map<String, String>? queryParameters,
    String? cacheNonce,
    Future<void>? abortSignal,
    String? versionId,
    ByteRange? range,
    DownloadProgressCallback? onProgress,
  }) {
    return Future.sync(
      () => _storageFetch.getStream(
        _downloadUri(
          path,
          transform: transform,
          queryParameters: queryParameters,
          cacheNonce: cacheNonce,
          versionId: versionId,
          range: range,
        ).toString(),
        options: _downloadOptions(range),
        abortSignal: abortSignal,
        onProgress: onProgress,
      ),
    );
  }

  /// Retrieves the details of an existing file
  ///
  /// [versionId] describes that version of the file instead of the current
  /// one.
  Future<FileObjectV2> getMetadata(String path, {String? versionId}) async {
    final finalPath = _getFinalPath(path);
    final options = _fetchOptions;
    var requestUrl = Uri.parse('$url/object/info/$finalPath');
    if (versionId != null) {
      requestUrl = requestUrl.replace(
        queryParameters: {'versionId': versionId},
      );
    }
    final response = await _storageFetch.get<Map<String, dynamic>>(
      requestUrl.toString(),
      options: options,
    );
    final fileObjects = FileObjectV2.fromJson(response);
    return fileObjects;
  }

  /// Checks the existence of a file
  ///
  /// Returns `false` only when the object is missing. Any other error, such as
  /// a missing bucket or an invalid JWT, is thrown as a [StorageApiException].
  Future<bool> exists(String path) async {
    try {
      await getMetadata(path);
      return true;
    } on StorageApiException catch (error) {
      if (error.errorCode == 'NoSuchKey' ||
          (error.errorCode == null && error.statusCode == 404)) {
        return false;
      }
      rethrow;
    }
  }

  /// Retrieve URLs for assets in public buckets
  ///
  /// [path] is the file path to be downloaded, including the current file name.
  /// For example `getPublicUrl('folder/image.png')`.
  ///
  /// [transform] adds image transformations parameters to the generated url.
  ///
  /// [download] triggers the file to be downloaded rather than opened in the
  /// browser by setting the response's `Content-Disposition` header. Use
  /// [DownloadBehavior.withOriginalName] to keep the original file name or
  /// [DownloadBehavior.named] to override it.
  ///
  /// [cacheNonce] appends a `cacheNonce` query parameter to the URL to bypass
  /// CDN caching for a specific file version.
  ///
  /// [versionId] points the URL at that version of the file instead of the
  /// current one.
  String getPublicUrl(
    String path, {
    TransformOptions? transform,
    DownloadBehavior? download,
    String? cacheNonce,
    String? versionId,
  }) {
    final finalPath = _getFinalPath(path);

    final transformationQuery = transform?.toQueryParameters;
    final wantsTransformation =
        transformationQuery != null && transformationQuery.isNotEmpty;
    final renderPath = wantsTransformation ? 'render/image' : 'object';

    var publicUrl = Uri.parse('$url/$renderPath/public/$finalPath');

    if (wantsTransformation) {
      publicUrl = publicUrl.replace(queryParameters: transformationQuery);
    }

    return _withUrlOptions(
      publicUrl.toString(),
      download: download,
      cacheNonce: cacheNonce,
      versionId: versionId,
    );
  }

  /// Appends the optional `download`, `cacheNonce` and `versionId` query
  /// parameters to [urlString], in that order, when they are set.
  String _withUrlOptions(
    String urlString, {
    DownloadBehavior? download,
    String? cacheNonce,
    String? versionId,
  }) {
    var result = urlString;
    if (download != null) {
      result = _appendQueryParameter(result, 'download', download.queryValue);
    }
    if (cacheNonce != null) {
      result = _appendQueryParameter(result, 'cacheNonce', cacheNonce);
    }
    if (versionId != null) {
      result = _appendQueryParameter(result, 'versionId', versionId);
    }
    return result;
  }

  String _appendQueryParameter(String urlString, String key, String value) {
    final separator = urlString.contains('?') ? '&' : '?';
    return '$urlString$separator$key=${Uri.encodeQueryComponent(value)}';
  }

  /// Deletes files within the same bucket
  ///
  /// [paths] is an array of files to be deleted, including the path and file
  /// name. For example: `remove(['folder/image.png'])`.
  Future<List<FileObject>> remove(List<String> paths) {
    return _remove(paths.map(_removeEmptyFolders).toList());
  }

  /// Deletes specific versions of files within the same bucket.
  ///
  /// Unlike [remove], which deletes whatever is currently at a path, this
  /// deletes exactly the given [versions], whether they are current or
  /// noncurrent. For example:
  /// `removeVersions([FileVersion(path: 'folder/image.png', versionId: id)])`.
  Future<List<FileObject>> removeVersions(List<FileVersion> versions) {
    return _remove([
      for (final version in versions)
        {
          'path': _removeEmptyFolders(version.path),
          'versionId': version.versionId,
        },
    ]);
  }

  Future<List<FileObject>> _remove(List<Object> prefixes) async {
    final response = await _storageFetch.delete<List<dynamic>>(
      '$url/object/$_encodedBucketId',
      {'prefixes': prefixes},
      options: _fetchOptions,
    );
    return response.map(FileObject.fromJson).toList();
  }

  /// Purges the CDN cache for a single object.
  ///
  /// Invalidates the CDN cache for the object at [path] (relative to the
  /// bucket). There is no wildcard or recursion; pass the exact path of the
  /// object to invalidate. For example: `purgeCache('folder/avatar.png')`.
  ///
  /// When [transformations] is `true`, only the resized/formatted variants are
  /// purged, leaving the original cached file intact. Otherwise both the
  /// original and its resized/formatted variants are purged.
  ///
  /// Requires the service-role key and the tenant `purgeCache` feature to be
  /// enabled on the storage server.
  Future<void> purgeCache(
    String path, {
    bool transformations = false,
  }) async {
    final finalPath = _getFinalPath(path);
    var requestUrl = Uri.parse('$url/cdn/$finalPath');
    if (transformations) {
      requestUrl = requestUrl.replace(
        queryParameters: {'transformations': 'true'},
      );
    }
    await _storageFetch.delete(
      requestUrl.toString(),
      {},
      options: _fetchOptions,
    );
  }

  /// Lists one page of the files, and optionally the folders, within a bucket.
  ///
  /// [options] includes `prefix`, `cursor`, `limit`, `withDelimiter` and
  /// `sortBy`. Pass [ListFilesResult.nextCursor] as [ListFilesOptions.cursor]
  /// to fetch the next page.
  ///
  /// The prefix is matched case-sensitively against the full object key, so
  /// end it with a `/` to list the contents of a folder. Folder entries in
  /// [ListFilesResult.folders] only contain a name (and optionally a key);
  /// full metadata is only available on the file entries in
  /// [ListFilesResult.objects].
  Future<ListFilesResult> list({
    ListFilesOptions options = const ListFilesOptions(),
  }) async {
    final body = options.toJson();
    if (options.prefix case final prefix?) {
      body['prefix'] = _normalizePrefix(prefix);
    }
    final response = await _storageFetch.post<Map<String, dynamic>>(
      '$url/object/list-v2/$_encodedBucketId',
      body,
      options: _fetchOptions,
    );
    return ListFilesResult.fromJson(response);
  }
}
