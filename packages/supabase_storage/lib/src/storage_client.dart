import 'dart:typed_data';

import 'package:http/http.dart';
import 'package:iceberg/iceberg.dart';
import 'package:supabase_storage/src/logger.dart';
import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';
import 'package:supabase_storage/src/resumable_upload.dart';
import 'package:supabase_storage/src/storage_constants.dart';
import 'package:supabase_storage/src/storage_bucket_api.dart';
import 'package:supabase_storage/src/storage_file_api.dart';
import 'package:supabase_storage/src/vector_client.dart';
import 'package:supabase_storage/src/version.dart';

import 'file_stub.dart' if (dart.library.io) './file_io.dart';

/// Client for Supabase Storage, exposed on `SupabaseClient.storage`.
class SupabaseStorageClient extends StorageBucketApi {
  /// To create a [SupabaseStorageClient], you need to provide an [url] and
  /// [headers].
  ///
  /// ```dart
  /// SupabaseStorageClient(STORAGE_URL, {'apikey': 'foo'});
  /// ```
  ///
  /// [httpClient] is optional and can be used to provide a custom http client
  ///
  /// [autoRetry] turns the automatic retry of requests that only read on or
  /// off, see [SupabaseStorageClient.autoRetry].
  ///
  /// [accessToken] is resolved before every request and sent as
  /// `Authorization: Bearer <token>`. Use it when the token rotates, for
  /// example a session token that is refreshed. Returning `null` sends no
  /// bearer token, and it is resolved again for every retry. A header
  /// set with [setHeader] still wins over it.
  ///
  /// [useNewHostname] controls whether legacy storage URLs are rewritten to use
  /// the dedicated storage host (`<ref>.storage.supabase.co`). Set to `true`
  /// only if your project has the dedicated storage host enabled; otherwise
  /// every storage request will fail with an `Invalid Storage request` error.
  /// Defaults to `false` (opt-in).
  ///
  /// [requestTimeout] bounds how long a request may go without progress. The
  /// timer restarts whenever a chunk of an upload is sent or a chunk of a
  /// download arrives, so a large transfer that keeps moving is not cut short.
  /// A timed-out request is cancelled and throws a [StorageTransportException]
  /// caused by a `TimeoutException`, which [StorageFileApi.downloadStream]
  /// emits on its stream once the body is flowing. A timed-out read is
  /// retried according to [autoRetry].
  ///
  /// [resumableUploadOptions] configures how
  /// [StorageFileApi.resumableUpload] chunks, retries, and where it records
  /// uploads so they can continue after a restart.
  SupabaseStorageClient(
    String url,
    Map<String, String> headers, {
    Client? httpClient,
    this.autoRetry = true,
    bool useNewHostname = false,
    Future<String?> Function()? accessToken,
    super.requestTimeout,
    ResumableUploadOptions resumableUploadOptions =
        const ResumableUploadOptions(),
  }) : assert(
         accessToken == null ||
             headers.header(HttpHeader.authorization) == null,
         'Pass either an Authorization header or accessToken, not both: the '
         'header would win over the resolved token on every request.',
       ),
       super(
         useNewHostname ? _transformStorageUrl(url) : url,
         CaseInsensitiveMap.from(StorageConstants.defaultHeaders)
           ..addAll(headers),
         httpClient: accessToken == null
             ? httpClient
             : AccessTokenClient(accessToken, httpClient),
         autoRetry: autoRetry,
       ) {
    storageLogger.config(
      'Initialize SupabaseStorageClient v$version with url: '
      '${Uri.parse(url).loggable}, '
      'autoRetry: $autoRetry',
    );
    storageLogger.finest('Initialize with headers: ${headers.loggableNames}');
    _resumableUploadRegistry = ResumableUploadRegistry(
      url: this.url,
      options: resumableUploadOptions,
      storageKey: 'sb-${projectRef(this.url)}-resumable-uploads',
      fetch: storageFetch,
    );
  }

  late final ResumableUploadRegistry _resumableUploadRegistry;

  /// Whether a request that only reads is retried after a transient failure.
  ///
  /// {@template storage_auto_retry}
  /// The requests that only read are the downloads, the requests for the
  /// details of a file or a bucket, and the listings of buckets and files.
  /// One that fails with a network error, or answers with `408`, `500`,
  /// `502`, `503`, `504`, `520` to `524` or `530`, is sent up to 2 more
  /// times. A `429` is only retried when its `Retry-After` header says when.
  /// The n-th retry carries an `X-Retry-Count: n` header and waits a random
  /// delay of up to 500 ms and 1 s, or what a `Retry-After` header of up to
  /// 20 seconds asks for. A longer `Retry-After` ends the retries.
  ///
  /// Uploads, moves, copies, removals, signed URL creation and bucket changes
  /// are never retried, since they could take effect twice, and neither are
  /// the requests of [vectors]. A failure while the body of
  /// [StorageFileApi.downloadStream] is read is not retried either, since
  /// part of it may already have been read, and neither is a download that
  /// already reported progress. Resumable uploads retry by their own rules,
  /// see [ResumableUploadOptions].
  /// {@endtemplate}
  final bool autoRetry;

  /// The apex domains the storage hostname rewrite applies to, each carrying
  /// a leading dot so the match has to land on a hostname label boundary.
  ///
  /// Without the dot, any host merely ending in the apex matches: a
  /// caller-owned domain like "mysupabase.co" would be rewritten to
  /// "mystorage.supabase.co", pointing requests at a domain the caller does
  /// not control. The bare apex "supabase.co" is excluded for the same
  /// reason, it is not a project host.
  static const _legacySupabaseHostSuffixes = [
    '.supabase.co',
    '.supabase.in',
    '.supabase.red',
  ];

  static bool _isLegacySupabaseHost(String hostname) =>
      !hostname.contains('storage.supabase.') &&
      _legacySupabaseHostSuffixes.any(hostname.endsWith);

  /// Transforms legacy storage URLs to use the dedicated storage host.
  ///
  /// If legacy URI is used, replace with new storage host (disables request
  /// buffering to allow > 50GB uploads). "project-ref.supabase.co/storage/v1"
  /// becomes "project-ref.storage.supabase.co/v1"
  static String _transformStorageUrl(String url) {
    final uri = Uri.parse(url);
    final hostname = uri.host;

    const legacyStoragePrefix = '/storage';
    if (_isLegacySupabaseHost(hostname) &&
        uri.path.startsWith(legacyStoragePrefix)) {
      final newPath = uri.path.substring(legacyStoragePrefix.length);
      // Replace .supabase. with .storage.supabase. in hostname, on the same
      // label boundary the check above used.
      final newHostname = hostname.replaceAll(
        '.supabase.',
        '.storage.supabase.',
      );

      return uri
          .replace(
            host: newHostname,
            path: newPath,
          )
          .toString();
    }

    return url;
  }

  /// Perform file operation in a bucket.
  ///
  /// [id] The bucket id to operate on.
  StorageFileApi from(String id) {
    return StorageFileApi(
      url,
      headers,
      id,
      storageFetch,
      _resumableUploadRegistry,
    );
  }

  /// The resumable uploads that are recorded, oldest first: those running or
  /// paused, and those an earlier run of the app left unfinished.
  ///
  /// Pass the id of one to [resumeUpload] to continue it.
  Future<List<ResumableUploadRecord>> resumableUploads() =>
      _resumableUploadRegistry.records();

  /// Continues the resumable upload recorded under [id] with [file], from
  /// the offset the server confirmed.
  ///
  /// {@template storage_resume_upload}
  /// Supply the same file the upload was started with; one of another size
  /// throws an [ArgumentError]. An upload still running in this process is
  /// returned as is, and resumed if it was paused or failed. Throws a
  /// [StorageException] when no upload is recorded under [id].
  /// {@endtemplate}
  Future<ResumableUpload> resumeUpload(String id, File file) =>
      _resumableUploadRegistry.resume(
        id,
        ResumableUploadSource.file(file),
        headers,
      );

  /// Continues the resumable upload recorded under [id] with [data], from
  /// the offset the server confirmed.
  ///
  /// {@macro storage_resume_upload}
  Future<ResumableUpload> resumeUploadBinary(String id, Uint8List data) =>
      _resumableUploadRegistry.resume(
        id,
        ResumableUploadSource.bytes(data),
        headers,
      );

  /// Cancels the resumable upload recorded under [id] without the file it
  /// was started with: what the server holds of it is deleted, and so is its
  /// record. Does nothing when no upload is recorded under [id].
  Future<void> discardResumableUpload(String id) =>
      _resumableUploadRegistry.discard(id, headers);

  /// Cancels every resumable upload of this client and removes every record,
  /// without deleting what the server holds of them, which expires.
  ///
  /// `SupabaseClient` calls this when the user signs out, so the next user of
  /// the device cannot list or continue those uploads.
  @internal
  Future<void> forgetResumableUploads() => _resumableUploadRegistry.forgetAll();

  /// Pauses every resumable upload of this client, keeping their records so
  /// that a later client can continue them with [resumeUpload], and waits for
  /// the records to be written.
  ///
  /// The `done` future of a paused upload completes only once it is resumed,
  /// so stop waiting on it when the client is disposed.
  Future<void> dispose() async {
    storageLogger.fine('Dispose SupabaseStorageClient');
    await _resumableUploadRegistry.dispose();
  }

  /// Returns an Iceberg REST Catalog client for an analytics bucket.
  ///
  /// [bucketId] is the identifier of the analytics bucket (the warehouse) whose
  /// namespaces and tables you want to manage. The catalog shares the HTTP
  /// client, headers and request timeout of this client, and retries only
  /// when [autoRetry] is set.
  ///
  /// ```dart
  /// final catalog = storage.analyticsCatalog('my-analytics-bucket');
  /// await catalog.createNamespace(['analytics']);
  /// ```
  IcebergRestCatalog analyticsCatalog(
    String bucketId, {
    List<AccessDelegation>? accessDelegation,
  }) {
    return IcebergRestCatalog(
      baseUrl: '$url/iceberg',
      headers: headers,
      warehouse: bucketId,
      accessDelegation: accessDelegation,
      httpClient: storageFetch.httpClient,
      requestTimeout: storageFetch.requestTimeout,
      retryOptions: SupabaseRetryOptions(enabled: autoRetry),
    );
  }

  /// Access the Storage Vectors API to manage vector buckets, indexes and the
  /// vectors stored inside them.
  ///
  /// This API is part of a public alpha and may not be available to every
  /// project.
  ///
  /// ```dart
  /// final vectors = storage.vectors;
  /// await vectors.createBucket('embeddings');
  /// ```
  @experimental
  SupabaseVectorsClient get vectors => SupabaseVectorsClient(
    '$url/vector',
    headers,
    storageFetch,
  );

  /// Sets an HTTP header for subsequent requests.
  ///
  /// Instances of [StorageFileApi] already obtained through [from] hold their
  /// own copy of the headers, so only calls to [from] made after this one will
  /// include the new header. Returns this for method chaining.
  ///
  /// ```dart
  /// storage.setHeader('x-custom-header', 'value').from('bucket').upload(...);
  /// ```
  SupabaseStorageClient setHeader(String key, String value) {
    replaceHeaders({...headers, key: value});
    return this;
  }
}
