import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';

/// Whether a bucket keeps previous versions of its objects.
///
/// A bucket starts out [disabled]. Once it has been [enabled], it can only be
/// [suspended]; there is no way back to [disabled].
enum VersioningStatus {
  /// Versioning has never been enabled. Writes replace the object in place.
  disabled,

  /// Every write to a path creates a new version, and the previous versions
  /// stay addressable until they are deleted.
  enabled,

  /// Versioning was enabled and then paused. Existing versions are kept, but
  /// new writes replace the current version instead of adding one.
  suspended;

  static VersioningStatus? _fromJson(Object? value) {
    for (final status in values) {
      if (status.snakeCase.toUpperCase() == value) {
        return status;
      }
    }
    return null;
  }
}

/// A storage bucket.
class Bucket {
  const Bucket({
    required this.id,
    required this.name,
    required this.owner,
    required this.createdAt,
    required this.updatedAt,
    required this.public,
    this.fileSizeLimit,
    this.allowedMimeTypes,
    this.versioningStatus,
  });

  factory Bucket.fromJson(Map<String, dynamic> json) {
    return Bucket(
      id: json.field<String>('id'),
      name: json.field<String>('name'),
      owner: json.field<String?>('owner') ?? '',
      createdAt: parseIso8601(json, 'created_at'),
      updatedAt: parseIso8601(json, 'updated_at'),
      public: json.field<bool>('public'),
      fileSizeLimit: json.field<int?>('file_size_limit'),
      allowedMimeTypes: json['allowed_mime_types'] is List
          ? json.listOf<String>('allowed_mime_types')
          : null,
      versioningStatus: VersioningStatus._fromJson(json['versioning_status']),
    );
  }

  /// The unique identifier of the bucket.
  final String id;

  /// The name of the bucket.
  final String name;

  /// The ID of the user who created the bucket.
  final String owner;

  /// The creation timestamp.
  final DateTime createdAt;

  /// The last update timestamp.
  final DateTime updatedAt;

  /// Whether objects can be downloaded without a valid token.
  final bool public;

  /// The maximum size, in bytes, an uploaded object may be.
  final int? fileSizeLimit;

  /// The MIME types accepted for uploads, or `null` when any type is
  /// accepted.
  final List<String>? allowedMimeTypes;

  /// Whether the bucket keeps previous versions of its objects, or `null`
  /// when the server does not report it or reports a status this version of
  /// the client does not know.
  final VersioningStatus? versioningStatus;
}

/// Whether a [LifecycleRule] runs.
enum LifecycleRuleStatus {
  /// The rule is applied.
  enabled,

  /// The rule is stored but not applied.
  disabled,

  /// Returned when the server sends a value this version of the client does
  /// not recognize.
  unknown;

  String get _json => '${name[0].toUpperCase()}${name.substring(1)}';

  static LifecycleRuleStatus _fromJson(String value) {
    return values.firstWhere(
      (status) => status._json == value,
      orElse: () => LifecycleRuleStatus.unknown,
    );
  }
}

/// When the previous versions of an object expire.
class NoncurrentVersionExpiration {
  const NoncurrentVersionExpiration({
    required this.noncurrentDays,
    this.newerNoncurrentVersions,
  });

  factory NoncurrentVersionExpiration.fromJson(Map<String, dynamic> json) {
    return NoncurrentVersionExpiration(
      noncurrentDays: json.field<int>('noncurrentDays'),
      newerNoncurrentVersions: json.field<int?>('newerNoncurrentVersions'),
    );
  }

  /// How many days a version has to have been noncurrent before it expires.
  /// At least `1`.
  final int noncurrentDays;

  /// How many of the newest noncurrent versions are kept regardless of their
  /// age, between `1` and `100`. When `null` every noncurrent version older
  /// than [noncurrentDays] expires.
  final int? newerNoncurrentVersions;

  @internal
  Map<String, dynamic> toJson() {
    return {
      'noncurrentDays': noncurrentDays,
      'newerNoncurrentVersions': ?newerNoncurrentVersions,
    };
  }
}

/// When an incomplete multipart upload is aborted.
class AbortIncompleteMultipartUpload {
  const AbortIncompleteMultipartUpload({required this.daysAfterInitiation});

  factory AbortIncompleteMultipartUpload.fromJson(Map<String, dynamic> json) {
    return AbortIncompleteMultipartUpload(
      daysAfterInitiation: json.field<int>('daysAfterInitiation'),
    );
  }

  /// How many days after it started an incomplete multipart upload is
  /// aborted. At least `1`.
  final int daysAfterInitiation;

  @internal
  Map<String, dynamic> toJson() {
    return {'daysAfterInitiation': daysAfterInitiation};
  }
}

/// A rule of a bucket's lifecycle policy.
///
/// Rules apply to every object in the bucket. A rule has at least one action:
/// [noncurrentVersionExpiration], which has nothing to act on until the
/// bucket's [VersioningStatus] has been [VersioningStatus.enabled],
/// [abortIncompleteMultipartUpload], or both.
class LifecycleRule {
  const LifecycleRule({
    this.noncurrentVersionExpiration,
    this.abortIncompleteMultipartUpload,
    this.id,
    this.status = LifecycleRuleStatus.enabled,
  });

  factory LifecycleRule.fromJson(Map<String, dynamic> json) {
    final noncurrentVersionExpiration = json.field<Map<String, dynamic>?>(
      'noncurrentVersionExpiration',
    );
    final abortIncompleteMultipartUpload = json.field<Map<String, dynamic>?>(
      'abortIncompleteMultipartUpload',
    );
    return LifecycleRule(
      id: json.field<String?>('id'),
      status: LifecycleRuleStatus._fromJson(json.field<String>('status')),
      noncurrentVersionExpiration: noncurrentVersionExpiration == null
          ? null
          : NoncurrentVersionExpiration.fromJson(noncurrentVersionExpiration),
      abortIncompleteMultipartUpload: abortIncompleteMultipartUpload == null
          ? null
          : AbortIncompleteMultipartUpload.fromJson(
              abortIncompleteMultipartUpload,
            ),
    );
  }

  /// The identifier of the rule, unique within the policy and at most 255
  /// characters. The server generates one when it is omitted.
  final String? id;

  /// Whether the rule is applied.
  final LifecycleRuleStatus status;

  /// When the previous versions of an object expire.
  final NoncurrentVersionExpiration? noncurrentVersionExpiration;

  /// When an incomplete multipart upload is aborted.
  final AbortIncompleteMultipartUpload? abortIncompleteMultipartUpload;

  @internal
  Map<String, dynamic> toJson() {
    if (status == LifecycleRuleStatus.unknown) {
      throw ArgumentError.value(
        status,
        'status',
        'Cannot send a rule with an unknown status',
      );
    }
    return {
      'id': ?id,
      'status': status._json,
      'filter': const <String, dynamic>{},
      'noncurrentVersionExpiration': ?noncurrentVersionExpiration?.toJson(),
      'abortIncompleteMultipartUpload': ?abortIncompleteMultipartUpload
          ?.toJson(),
    };
  }
}

/// A bucket backed by the Apache Iceberg table format, used for structured
/// analytical data storage.
class AnalyticsBucket {
  const AnalyticsBucket({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AnalyticsBucket.fromJson(Map<String, dynamic> json) {
    return AnalyticsBucket(
      id: json.field<String>('id'),
      name: json.field<String>('name'),
      createdAt: parseIso8601(json, 'created_at'),
      updatedAt: parseIso8601(json, 'updated_at'),
    );
  }

  /// The unique identifier of the bucket.
  final String id;

  /// The name of the bucket.
  final String name;

  /// The creation timestamp.
  final DateTime createdAt;

  /// The last update timestamp.
  final DateTime updatedAt;
}

/// An object returned by `StorageFileApi.remove` and
/// `StorageFileApi.removeVersions`.
class FileObject {
  const FileObject({
    required this.name,
    required this.bucketId,
    required this.owner,
    required this.id,
    required this.updatedAt,
    required this.createdAt,
    required this.metadata,
    required this.buckets,
    this.version,
    this.archivedAt,
    this.isDeleteMarker,
    this.isVersioned,
  });

  factory FileObject.fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) {
      throw FormatException(
        'Expected JSON object for FileObject, got ${json.runtimeType}',
      );
    }
    final bucketsJson = json['buckets'];
    return FileObject(
      id: json.field<String?>('id'),
      name: json.field<String>('name'),
      bucketId: json.field<String?>('bucket_id'),
      owner: json.field<String?>('owner'),
      updatedAt: tryParseIso8601(json, 'updated_at'),
      createdAt: tryParseIso8601(json, 'created_at'),
      metadata: json.field<Map<String, dynamic>?>('metadata'),
      buckets: bucketsJson is Map<String, dynamic>
          ? Bucket.fromJson(bucketsJson)
          : null,
      version: json.field<String?>('version'),
      archivedAt: tryParseIso8601(json, 'archived_at'),
      isDeleteMarker: json.field<bool?>('is_delete_marker'),
      isVersioned: json.field<bool?>('is_versioned'),
    );
  }

  /// The file name.
  final String name;

  /// The ID of the bucket the object belongs to.
  final String? bucketId;

  /// The ID of the user who created the object.
  final String? owner;

  /// The unique identifier of the object.
  final String? id;

  /// The last update timestamp.
  final DateTime? updatedAt;

  /// The creation timestamp.
  final DateTime? createdAt;

  /// The file metadata, including size and mimetype.
  final Map<String, dynamic>? metadata;

  /// The bucket the object belongs to, when requested.
  final Bucket? buckets;

  /// The version identifier of the object. `null` on servers without object
  /// versioning.
  final String? version;

  /// When this version stopped being the current one, or `null` while it is.
  final DateTime? archivedAt;

  /// Whether this entry marks a deletion rather than an object version. `null`
  /// on servers without object versioning.
  final bool? isDeleteMarker;

  /// Whether this object was written while the bucket had versioning enabled.
  /// `null` on servers without object versioning.
  final bool? isVersioned;
}

/// A file entry returned by the storage `v2` object listing API.
class FileObjectV2 {
  const FileObjectV2({
    required this.id,
    required this.version,
    required this.name,
    required this.bucketId,
    required this.updatedAt,
    required this.createdAt,
    required this.size,
    required this.cacheControl,
    required this.contentType,
    required this.etag,
    required this.lastModified,
    required this.metadata,
    this.archivedAt,
    this.isDeleteMarker,
    this.isVersioned,
  });

  factory FileObjectV2.fromJson(Map<String, dynamic> json) {
    return FileObjectV2(
      id: json.field<String>('id'),
      version: json.field<String>('version'),
      name: json.field<String>('name'),
      bucketId: json.field<String>('bucket_id'),
      updatedAt: tryParseIso8601(json, 'updated_at'),
      createdAt: parseIso8601(json, 'created_at'),
      size: json.field<int?>('size'),
      cacheControl: json.field<String?>('cache_control'),
      contentType: json.field<String?>('content_type'),
      etag: json.field<String?>('etag'),
      lastModified: tryParseIso8601(json, 'last_modified'),
      metadata: json.field<Map<String, dynamic>?>('metadata'),
      archivedAt: tryParseIso8601(json, 'archived_at'),
      isDeleteMarker: json.field<bool?>('is_delete_marker'),
      isVersioned: json.field<bool?>('is_versioned'),
    );
  }

  /// The unique identifier of the object.
  final String id;

  /// The version identifier of the current object contents.
  final String version;

  /// The file name.
  final String name;

  /// The ID of the bucket the object belongs to.
  final String bucketId;

  /// The last update timestamp.
  final DateTime? updatedAt;

  /// The creation timestamp.
  final DateTime createdAt;

  /// The size of the object, in bytes.
  final int? size;

  /// The `Cache-Control` header served with the object.
  final String? cacheControl;

  /// The MIME type of the object.
  final String? contentType;

  /// The object's ETag.
  final String? etag;

  /// The last-modified timestamp reported by the underlying storage backend.
  final DateTime? lastModified;

  /// The file metadata.
  final Map<String, dynamic>? metadata;

  /// When this version stopped being the current one, or `null` while it is.
  final DateTime? archivedAt;

  /// Whether this entry marks a deletion rather than an object version. `null`
  /// on servers without object versioning.
  final bool? isDeleteMarker;

  /// Whether this object was written while the bucket had versioning enabled.
  /// `null` on servers without object versioning.
  final bool? isVersioned;
}

/// Options for [StorageBucketApi.createBucket] and
/// [StorageBucketApi.updateBucket].
///
/// An option left as `null` is not sent, so [StorageBucketApi.updateBucket]
/// leaves that setting of the bucket as it is.
class BucketOptions {
  const BucketOptions({
    this.public,
    this.fileSizeLimit,
    this.allowedMimeTypes,
    this.versioningStatus,
  });

  /// The visibility of the bucket. Public buckets don't require an
  /// authorization token to download objects, but still require a valid token
  /// for all other operations. A bucket created without it is private.
  final bool? public;

  /// The maximum size, in bytes, an uploaded object may be.
  final int? fileSizeLimit;

  /// The allowed mime types that this bucket can accept during upload.
  final List<String>? allowedMimeTypes;

  /// Whether the bucket keeps previous versions of its objects.
  ///
  /// A bucket is created [VersioningStatus.disabled] or
  /// [VersioningStatus.enabled], and once created can only move to
  /// [VersioningStatus.enabled] or [VersioningStatus.suspended].
  final VersioningStatus? versioningStatus;
}

/// The column that [StorageBucketApi.listBuckets] can sort its results by.
enum BucketSortColumn {
  /// Sorts by [Bucket.id].
  id,

  /// Sorts by [Bucket.name].
  name,

  /// Sorts by [Bucket.createdAt].
  createdAt,

  /// Sorts by [Bucket.updatedAt].
  updatedAt,
}

/// Filter, sort and pagination options for [StorageBucketApi.listBuckets].
class ListBucketsOptions {
  const ListBucketsOptions({
    this.limit,
    this.offset,
    this.sortColumn,
    this.sortOrder,
    this.search,
  });

  /// The maximum number of buckets to return.
  final int? limit;

  /// The number of buckets to skip.
  final int? offset;

  /// The column to sort the buckets by.
  final BucketSortColumn? sortColumn;

  /// The direction to sort the buckets in.
  final SortDirection? sortOrder;

  /// A search term used to filter buckets by name.
  final String? search;

  @internal
  Map<String, String> toQueryParameters() {
    return {
      'limit': ?limit?.toString(),
      'offset': ?offset?.toString(),
      if (search != null && search!.isNotEmpty) 'search': search!,
      'sortColumn': ?sortColumn?.snakeCase,
      'sortOrder': ?sortOrder?.value,
    };
  }
}

/// Options for an upload to storage.
class FileOptions {
  const FileOptions({
    this.cacheControl = '3600',
    this.upsert = false,
    this.contentType,
    this.metadata,
    this.headers,
  });

  /// The `Cache-Control` the file is served with: a number of seconds, sent
  /// as `max-age=<seconds>`, or any other `Cache-Control` value, such as
  /// `no-store`, sent as given.
  ///
  /// A resumable upload currently stores any value other than a number of
  /// seconds or `max-age=<seconds>` as `no-cache`.
  ///
  /// Defaults to `3600`.
  final String cacheControl;

  /// When upsert is set to true, the file is overwritten if it exists.
  /// When set to false, an error is thrown if the object already exists.
  ///
  /// Defaults to `false`.
  final bool upsert;

  /// Used as Content-Type
  /// Gets parsed with [MediaType.parse(mime)]
  ///
  /// Throws a FormatException if the media type is invalid.
  final String? contentType;

  /// The metadata option is an object that allows you to store additional
  /// information about the file. This information can be used to filter and
  /// search for files.
  final Map<String, dynamic>? metadata;

  /// Optionally add extra headers.
  final Map<String, String>? headers;
}

/// Whether a listing includes entries that are not current objects, such as
/// noncurrent versions or delete markers.
enum ListInclusion {
  /// Leaves the entries out. This is what the server does when nothing is
  /// specified.
  exclude,

  /// Lists the entries alongside the current objects.
  include,

  /// Lists nothing but the entries.
  only,
}

/// The column that [StorageFileApi.list] can sort its results by.
enum FileSortColumn {
  /// Sorts by [ListedFile.name].
  name,

  /// Sorts by [ListedFile.updatedAt].
  updatedAt,

  /// Sorts by [ListedFile.createdAt].
  createdAt,
}

/// The column and direction that [StorageFileApi.list] sorts its
/// results by.
class FileSort {
  const FileSort({
    this.column = FileSortColumn.name,
    this.order = SortDirection.ascending,
  });

  /// The column to sort by.
  final FileSortColumn column;

  /// The sort direction.
  final SortDirection order;

  @internal
  Map<String, dynamic> toJson() {
    return {
      'column': column.snakeCase,
      'order': order.value,
    };
  }
}

/// Options for [StorageFileApi.list].
class ListFilesOptions {
  const ListFilesOptions({
    this.limit,
    this.prefix,
    this.cursor,
    this.withDelimiter,
    this.sortBy,
    this.noncurrentVersions,
    this.deleteMarkers,
    this.exactMatch,
  });

  /// The number of files to return.
  ///
  /// Defaults to `1000` on the server when omitted.
  final int? limit;

  /// The prefix to filter files by.
  final String? prefix;

  /// The cursor used for pagination. Pass the [ListFilesResult.nextCursor]
  /// value from the previous request to fetch the next page.
  final String? cursor;

  /// Whether to emulate a hierarchical listing of objects using delimiters.
  ///
  /// When `false` (default) all objects are listed as a flat list. When `true`
  /// the response groups objects by delimiter, separating them into
  /// [ListFilesResult.folders] and [ListFilesResult.objects].
  final bool? withDelimiter;

  /// The column and direction to sort by.
  final FileSort? sortBy;

  /// Whether previous versions of the objects are listed. Requires a bucket
  /// that has had versioning enabled.
  final ListInclusion? noncurrentVersions;

  /// Whether the entries marking deleted objects are listed. Requires a
  /// bucket that has had versioning enabled.
  final ListInclusion? deleteMarkers;

  /// When `true`, only lists objects whose key is exactly [prefix].
  final bool? exactMatch;

  @internal
  Map<String, dynamic> toJson() {
    return {
      'limit': ?limit,
      'prefix': ?prefix,
      'cursor': ?cursor,
      'with_delimiter': ?withDelimiter,
      'sortBy': ?sortBy?.toJson(),
      'noncurrentVersions': ?noncurrentVersions?.snakeCase,
      'deleteMarkers': ?deleteMarkers?.snakeCase,
      'exactMatch': ?exactMatch,
    };
  }
}

/// A file entry returned by [StorageFileApi.list].
class ListedFile {
  const ListedFile({
    required this.name,
    required this.key,
    required this.id,
    required this.updatedAt,
    required this.createdAt,
    required this.metadata,
    this.version,
    this.archivedAt,
    this.isDeleteMarker,
    this.isVersioned,
  });

  factory ListedFile.fromJson(Map<String, dynamic> json) {
    return ListedFile(
      name: json.field<String>('name'),
      key: json.field<String?>('key'),
      id: json.field<String?>('id'),
      updatedAt: tryParseIso8601(json, 'updated_at'),
      createdAt: tryParseIso8601(json, 'created_at'),
      metadata: json.field<Map<String, dynamic>?>('metadata'),
      version: json.field<String?>('version'),
      archivedAt: tryParseIso8601(json, 'archived_at'),
      isDeleteMarker: json.field<bool?>('is_delete_marker'),
      isVersioned: json.field<bool?>('is_versioned'),
    );
  }

  /// The path of the file within the bucket, including the
  /// [ListFilesOptions.prefix].
  final String name;

  /// The last path segment of [name], for example `image.png` for
  /// `folder/image.png`. Only set on some listings with
  /// [ListFilesOptions.withDelimiter], and never with
  /// [ListFilesOptions.exactMatch].
  final String? key;

  /// The unique identifier of the file.
  final String? id;

  /// The last update timestamp.
  final DateTime? updatedAt;

  /// The creation timestamp.
  final DateTime? createdAt;

  /// The file metadata, including size and mimetype. `null` when not yet set.
  final Map<String, dynamic>? metadata;

  /// The version identifier of the object. `null` on servers without object
  /// versioning.
  final String? version;

  /// When this version stopped being the current one, or `null` while it is.
  final DateTime? archivedAt;

  /// Whether this entry marks a deletion rather than an object version. `null`
  /// on servers without object versioning.
  final bool? isDeleteMarker;

  /// Whether this object was written while the bucket had versioning enabled.
  /// `null` on servers without object versioning.
  final bool? isVersioned;
}

/// A specific version of a file, for `StorageFileApi.removeVersions`.
class FileVersion {
  const FileVersion({required this.path, required this.versionId});

  /// The file path, including the file name. For example `folder/image.png`.
  final String path;

  /// The version identifier, as [ListedFile.version] reports it.
  final String versionId;
}

/// A folder entry returned by [StorageFileApi.list] when using a
/// delimiter.
class ListedFolder {
  const ListedFolder({
    required this.name,
    required this.key,
  });

  factory ListedFolder.fromJson(Map<String, dynamic> json) {
    return ListedFolder(
      name: json.field<String>('name'),
      key: json.field<String?>('key'),
    );
  }

  /// The path of the folder within the bucket, ending in `/`.
  final String name;

  /// The last path segment of [name], for example `sub` for `folder/sub/`,
  /// when the server reports it.
  final String? key;
}

/// The result of [StorageFileApi.list].
class ListFilesResult {
  const ListFilesResult({
    required this.hasNext,
    required this.folders,
    required this.objects,
    required this.nextCursor,
  });

  factory ListFilesResult.fromJson(Map<String, dynamic> json) {
    final folders = json.listOf<Map<String, dynamic>>('folders') ?? const [];
    final objects = json.listOf<Map<String, dynamic>>('objects') ?? const [];
    return ListFilesResult(
      hasNext: json.field<bool?>('hasNext') ?? false,
      folders: folders.map(ListedFolder.fromJson).toList(),
      objects: objects.map(ListedFile.fromJson).toList(),
      nextCursor: json.field<String?>('nextCursor'),
    );
  }

  /// Whether there are more results available on a subsequent page.
  final bool hasNext;

  /// The folders in this page. Only populated when a delimiter is used.
  final List<ListedFolder> folders;

  /// The files in this page.
  final List<ListedFile> objects;

  /// The cursor to pass as [ListFilesOptions.cursor] to fetch the next
  /// page.
  final String? nextCursor;
}

/// Represents a per-item result from [StorageFileApi.createSignedUrls].
///
/// Use exhaustive pattern matching to handle both outcomes:
/// ```dart
/// for (final result in results) {
///   switch (result) {
///     case SignedUrlSuccess(:final signedUrl):
///       print('URL: $signedUrl');
///     case SignedUrlFailure(:final error):
///       print('Missing: $error');
///   }
/// }
/// ```
sealed class SignedUrlResult {
  const SignedUrlResult({required this.path});

  /// The requested file path.
  final String path;
}

/// A successful [SignedUrlResult]: the file was found and a signed URL was
/// generated.
final class SignedUrlSuccess extends SignedUrlResult {
  const SignedUrlSuccess({required super.path, required this.signedUrl});

  /// The signed URL ready for use.
  final String signedUrl;

  @override
  String toString() => 'SignedUrlSuccess(path: $path, signedUrl: $signedUrl)';
}

/// A failed [SignedUrlResult]: the path could not be signed (e.g. the file does
/// not exist).
final class SignedUrlFailure extends SignedUrlResult {
  const SignedUrlFailure({required super.path, required this.error});

  /// The reason the URL could not be created.
  final String error;

  @override
  String toString() => 'SignedUrlFailure(path: $path, error: $error)';
}

/// Response of an upload, update or copy operation, describing where the
/// object was stored.
class UploadResponse {
  const UploadResponse({
    this.id,
    required this.path,
    required this.fullPath,
    this.versionId,
  });

  /// The identifier of the stored object.
  ///
  /// `null` when the server does not report one, which is the case for uploads
  /// through a signed URL.
  final String? id;

  /// The path of the object within the bucket, without the bucket id.
  final String path;

  /// The path of the object prefixed with the bucket id.
  final String fullPath;

  /// The identifier of the version the upload stored, as
  /// [ListedFile.version] reports it. `null` on servers without object
  /// versioning.
  final String? versionId;

  @override
  String toString() =>
      'UploadResponse(id: $id, path: $path, fullPath: $fullPath, '
      'versionId: $versionId)';
}

/// The response of `StorageFileApi.createSignedUploadUrl`.
class SignedUploadUrlResponse {
  const SignedUploadUrlResponse({
    required this.path,
    required this.signedUrl,
    required this.token,
  });

  /// The file path the URL uploads to, including the file name. For example
  /// `folder/image.png`.
  final String path;

  /// The full signed upload URL, including [token].
  final String signedUrl;

  /// Token to be used when uploading files with the `uploadToSignedUrl` method.
  final String token;

  @override
  String toString() =>
      'SignedUploadUrlResponse(path: $path, signedUrl: $signedUrl)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SignedUploadUrlResponse &&
        other.path == path &&
        other.signedUrl == signedUrl &&
        other.token == token;
  }

  @override
  int get hashCode => Object.hash(path, signedUrl, token);
}

/// Thrown when a storage operation fails.
///
/// A plain [StorageException] is a failure the client raised on its own, such
/// as a response whose body has an unexpected shape. A failure storage
/// reported is a [StorageApiException], and a request that never received a
/// response is a [StorageTransportException].
class StorageException extends SupabaseException {
  const StorageException(
    super.message, {
    super.errorCode,
    super.requestId,
    super.traceId,
  });

  @override
  String get exceptionName => 'StorageException';
}

/// Thrown when a request never received a response from storage, because the
/// connection failed or the request timed out.
///
/// A read that is retried throws this only once every attempt has failed. A
/// request aborted through its abort signal is not wrapped and
/// surfaces as a `RequestAbortedException`.
class StorageTransportException extends StorageException
    with SupabaseTransportException {
  const StorageTransportException(super.message, {super.traceId, this.cause});

  @override
  final Object? cause;

  @override
  String get exceptionName => 'StorageTransportException';
}

/// Thrown by `collectBytes` when the stream carries more than the byte cap the
/// caller allowed.
class StorageDownloadTooLargeException extends StorageException {
  const StorageDownloadTooLargeException(this.maxBytes)
    : super('Download exceeded the limit of $maxBytes bytes');

  /// The byte cap that was exceeded.
  final int maxBytes;

  @override
  String get exceptionName => 'StorageDownloadTooLargeException';
}

/// Thrown by a resumable upload that was cancelled with
/// `ResumableUpload.cancel`, or because the user signed out.
class ResumableUploadCancelledException extends StorageException {
  const ResumableUploadCancelledException(this.uploadId)
    : super('Resumable upload $uploadId was cancelled');

  /// The id of the cancelled upload.
  final String uploadId;

  @override
  String get exceptionName => 'ResumableUploadCancelledException';
}

/// Thrown when storage answered with an error.
class StorageApiException extends StorageException with SupabaseApiException {
  const StorageApiException(
    super.message, {
    required this.statusCode,
    super.errorCode,
    super.requestId,
    super.traceId,
    this.headers = const {},
    this.body,
  });

  /// Builds an exception from an error response body.
  ///
  /// A JSON object is no guarantee that its fields carry the types the storage
  /// API documents, since a proxy or gateway in front of it can answer with a
  /// shape of its own, so every field is read defensively. [statusCode] is used
  /// when the body reports none, [requestId] is the one the response headers
  /// carried, and [traceId] the one the request was sent with.
  ///
  /// [SupabaseException.errorCode] is read from the body's `code`, the
  /// documented storage error code such as `NoSuchKey` or `AccessDenied`. The
  /// body's `error` is the fallback for servers old enough not to send `code`,
  /// and carries a plain sentence as often as an identifier.
  ///
  /// The analytics bucket routes answer with the Iceberg error envelope
  /// `{"error": {"message", "type", "code"}}` instead, whose `message` and
  /// `type` take precedence over the top-level `message` and `code`.
  ///
  /// [headers] and [body] are the response's own, with [body] as the text the
  /// [json] was decoded from.
  ///
  /// See https://supabase.com/docs/guides/storage/debugging/error-codes
  factory StorageApiException.fromJson(
    Map<String, dynamic> json,
    int statusCode, {
    String? requestId,
    String? traceId,
    Map<String, String> headers = const {},
    String? body,
  }) {
    final (message, errorCode) = switch (json) {
      {'error': final Map<String, dynamic> error} => (
        error['message'] ?? json['message'],
        error['type'] ?? json['code'],
      ),
      _ => (json['message'], json['code'] ?? json['error']),
    };
    return StorageApiException(
      message is String ? message : json.toString(),
      errorCode: errorCode?.toString(),
      statusCode: int.tryParse('${json['statusCode']}') ?? statusCode,
      requestId: requestId,
      traceId: traceId,
      headers: headers,
      body: body,
    );
  }
  @override
  final int statusCode;

  @override
  final Map<String, String> headers;

  @override
  final String? body;

  @override
  String get exceptionName => 'StorageApiException';
}

/// {@template resize_mode}
/// Specifies how image cropping should be handled when performing image
/// transformations.
/// {@endtemplate}
enum ResizeMode {
  /// Resizes the image while keeping the aspect ratio to fill a given size and
  /// crops projecting parts.
  cover,

  /// Resizes the image while keeping the aspect ratio to fit a given size.
  contain,

  /// Resizes the image without keeping the aspect ratio to fill a given size.
  fill,
}

/// The image format `StorageFileApi.createSignedUrl` and friends request a
/// transformed image in.
enum RequestImageFormat {
  /// Forces the same format as the original image, bypassing automatic
  /// browser optimization such as webp conversion.
  origin,
}

/// Specifies the dimensions and the resize mode of the requesting image.
class TransformOptions {
  const TransformOptions({
    this.width,
    this.height,
    this.resize,
    this.quality,
    this.format,
  });

  /// The width of the image in pixels.
  final int? width;

  /// The height of the image in pixels.
  final int? height;

  /// {@macro resize_mode}
  ///
  /// [ResizeMode.cover] will be used if no value is specified.
  final ResizeMode? resize;

  /// Set the quality of the returned image, this is percentage based, default
  /// 80
  final int? quality;

  ///  Specify the format of the image requested.
  ///
  /// When using 'origin' we force the format to be the same as the original
  /// image, bypassing automatic browser optimization such as webp conversion
  final RequestImageFormat? format;

  /// The transformation options as `transform` query parameters.
  @internal
  Map<String, String> get toQueryParameters {
    return {
      if (width != null) 'width': '$width',
      if (height != null) 'height': '$height',
      'resize': ?resize?.snakeCase,
      if (quality != null) 'quality': '$quality',
      'format': ?format?.snakeCase,
    };
  }
}

/// Controls download behavior for signed and public URLs.
///
/// Passing a [DownloadBehavior] triggers the file to be downloaded rather than
/// opened in the browser by setting the response's `Content-Disposition`
/// header.
///
/// ```dart
/// storage.from('docs').getPublicUrl(
///   'report.pdf',
///   download: DownloadBehavior.withOriginalName,
/// );
/// storage.from('docs').getPublicUrl(
///   'report.pdf',
///   download: DownloadBehavior.named('annual-2024.pdf'),
/// );
/// ```
class DownloadBehavior {
  /// Triggers a download with a custom [fileName].
  const DownloadBehavior.named(String fileName) : _queryValue = fileName;
  const DownloadBehavior._(String fileName) : _queryValue = fileName;

  /// Triggers a download using the file's original name.
  static const DownloadBehavior withOriginalName = DownloadBehavior._('');

  final String _queryValue;

  /// The value appended to the `download` query parameter.
  @internal
  String get queryValue => _queryValue;
}

/// A range of bytes to download, sent as a `Range` header.
///
/// Both offsets are zero-based and inclusive, so `ByteRange(0, 99)` asks for
/// the first 100 bytes. Without an [end], the range runs to the end of the
/// file, which resumes a download that stopped after [start] bytes.
///
/// A download with a range only succeeds when the server answers with status
/// 206 and only those bytes. When a cache in front of it ignores the range and
/// sends the whole file, the download throws a [StorageException] instead of
/// returning it. A [start] at or past the end of the file fails with a
/// [StorageApiException] whose code is `InvalidRange`.
///
/// ```dart
/// final firstKilobyte = await storage
///     .from('videos')
///     .download('intro.mp4', range: ByteRange(0, 1023));
/// ```
class ByteRange {
  /// Throws an [ArgumentError] when [start] is negative or [end] is before
  /// [start].
  ByteRange(this.start, [this.end]) {
    RangeError.checkNotNegative(start, 'start');
    final end = this.end;
    if (end != null && end < start) {
      throw RangeError.range(end, start, null, 'end');
    }
  }

  /// The offset of the first byte to download.
  final int start;

  /// The offset of the last byte to download, or `null` for the end of the
  /// file.
  final int? end;

  /// The value of the `Range` header.
  @internal
  String get headerValue => 'bytes=$start-${end ?? ''}';

  @override
  String toString() => 'ByteRange($start, $end)';
}

/// Reports the progress of an upload body.
///
/// [sentBytes] is the number of bytes handed to the HTTP client so far.
/// [totalBytes] is the size of the body, or `null` when an upload from a
/// stream is given no content length.
///
/// Once every byte is sent, the last report has [sentBytes] equal to
/// [totalBytes], and an empty body gets one report of `0` of `0`. An upload
/// that fails, is aborted, or is answered before its whole body is sent stops
/// reporting where it is. Every byte being sent does not mean the upload
/// succeeded; only the result of the upload says that.
///
/// An exception the callback throws fails the upload with that exception.
///
/// On the web the browser takes the whole body before it sends any of it, so
/// the count reaches the total right away.
typedef UploadProgressCallback = void Function(int sentBytes, int? totalBytes);

/// Reports the progress of a download body.
///
/// [receivedBytes] is the number of body bytes delivered to the caller so far:
/// yielded on a stream, or collected into memory. [totalBytes] is the
/// `Content-Length` of the response, the length of the range for a ranged
/// download. It is `null` when the response has no `Content-Length`, such as a
/// transformed image, or has a `Content-Encoding`, since the HTTP stack may
/// decode the body so that its length no longer matches.
///
/// Nothing is reported before the response head arrives, for an error
/// response, or after the body ends or fails. [receivedBytes] never
/// decreases, the last report has the whole body, and an empty body gets one
/// report of `0` of `0`.
///
/// A download is not retried once a report was made, so a failure while the
/// body arrives fails the download.
///
/// An exception the callback throws fails the download with that exception.
typedef DownloadProgressCallback =
    void Function(
      int receivedBytes,
      int? totalBytes,
    );
