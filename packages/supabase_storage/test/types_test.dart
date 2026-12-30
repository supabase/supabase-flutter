import 'package:supabase_storage/src/types.dart';
import 'package:supabase_common/supabase_common.dart';
import 'package:test/test.dart';

void main() {
  group('Bucket.fromJson', () {
    test('parses all fields', () {
      final bucket = Bucket.fromJson({
        'id': 'avatars',
        'name': 'avatars',
        'owner': 'owner-id',
        'created_at': '2021-01-01T00:00:00Z',
        'updated_at': '2021-01-02T00:00:00Z',
        'public': true,
        'file_size_limit': 1024,
        'allowed_mime_types': ['image/png', 'image/jpeg'],
      });

      expect(bucket.id, 'avatars');
      expect(bucket.owner, 'owner-id');
      expect(bucket.createdAt, DateTime.utc(2021, 1, 1));
      expect(bucket.updatedAt, DateTime.utc(2021, 1, 2));
      expect(bucket.public, isTrue);
      expect(bucket.fileSizeLimit, 1024);
      expect(bucket.allowedMimeTypes, ['image/png', 'image/jpeg']);
    });

    test('defaults owner to empty string and null-ables when absent', () {
      final bucket = Bucket.fromJson({
        'id': 'avatars',
        'name': 'avatars',
        'created_at': '2021-01-01T00:00:00Z',
        'updated_at': '2021-01-02T00:00:00Z',
        'public': false,
      });

      expect(bucket.owner, '');
      expect(bucket.fileSizeLimit, isNull);
      expect(bucket.allowedMimeTypes, isNull);
    });

    test('throws when created_at is not a valid timestamp', () {
      expect(
        () => Bucket.fromJson({
          'id': 'avatars',
          'name': 'avatars',
          'created_at': '',
          'updated_at': '2021-01-02T00:00:00Z',
          'public': false,
        }),
        throwsFormatException,
      );
    });

    test('treats a non-list allowed_mime_types as null', () {
      final bucket = Bucket.fromJson({
        'id': 'avatars',
        'name': 'avatars',
        'created_at': '2021-01-01T00:00:00Z',
        'updated_at': '2021-01-02T00:00:00Z',
        'public': false,
        'allowed_mime_types': 'image/png',
      });

      expect(bucket.allowedMimeTypes, isNull);
    });
  });

  group('FileObject.fromJson', () {
    test('parses a nested bucket', () {
      final file = FileObject.fromJson({
        'name': 'photo.png',
        'id': 'file-id',
        'bucket_id': 'avatars',
        'owner': 'owner-id',
        'metadata': {'size': 10},
        'buckets': {
          'id': 'avatars',
          'name': 'avatars',
          'created_at': '2021-01-01T00:00:00Z',
          'updated_at': '2021-01-02T00:00:00Z',
          'public': true,
        },
      });

      expect(file.name, 'photo.png');
      expect(file.bucketId, 'avatars');
      expect(file.buckets, isA<Bucket>());
      expect(file.buckets!.id, 'avatars');
    });

    test('leaves buckets null when the field is missing', () {
      final file = FileObject.fromJson({'name': 'photo.png'});
      expect(file.buckets, isNull);
    });

    test('parses the timestamps and leaves absent ones null', () {
      final file = FileObject.fromJson({
        'name': 'photo.png',
        'created_at': '2021-01-01T00:00:00Z',
        'updated_at': '2021-01-02T00:00:00+02:00',
      });

      expect(file.createdAt, DateTime.utc(2021, 1, 1));
      expect(file.updatedAt, DateTime.utc(2021, 1, 1, 22));
      expect(FileObject.fromJson({'name': 'photo.png'}).createdAt, isNull);
    });

    test('throws a FormatException when the JSON is not an object', () {
      expect(
        () => FileObject.fromJson(['not', 'a', 'map']),
        throwsFormatException,
      );
    });
  });

  group('FileObjectV2.fromJson', () {
    test('parses all fields', () {
      final file = FileObjectV2.fromJson({
        'id': 'file-id',
        'version': 'v1',
        'name': 'photo.png',
        'bucket_id': 'avatars',
        'created_at': '2021-01-01T00:00:00Z',
        'size': 42,
        'content_type': 'image/png',
        'etag': 'abc',
        'metadata': {'foo': 'bar'},
      });

      expect(file.id, 'file-id');
      expect(file.version, 'v1');
      expect(file.size, 42);
      expect(file.contentType, 'image/png');
      expect(file.createdAt, DateTime.utc(2021, 1, 1));
      expect(file.lastModified, isNull);
    });

    test('reads the last update from last_modified', () {
      final file = FileObjectV2.fromJson({
        'id': 'file-id',
        'version': 'v1',
        'name': 'photo.png',
        'bucket_id': 'avatars',
        'created_at': '2021-01-01T00:00:00Z',
        'last_modified': '2021-01-02T00:00:00Z',
      });

      expect(file.lastModified, DateTime.utc(2021, 1, 2));
    });
  });

  group('ListBucketsOptions.toQueryParameters', () {
    test('omits null values and empty search', () {
      const options = ListBucketsOptions(search: '');
      expect(options.toQueryParameters(), isEmpty);
    });

    test('serializes sort column to snake_case and order to its value', () {
      const options = ListBucketsOptions(
        limit: 10,
        offset: 5,
        search: 'photo',
        sortColumn: BucketSortColumn.createdAt,
        sortOrder: SortDirection.descending,
      );

      expect(options.toQueryParameters(), {
        'limit': '10',
        'offset': '5',
        'search': 'photo',
        'sortColumn': 'created_at',
        'sortOrder': 'desc',
      });
    });
  });

  group('FileSort.toJson', () {
    test('serializes column to snake_case and order to its value', () {
      const sort = FileSort(
        column: FileSortColumn.updatedAt,
        order: SortDirection.descending,
      );
      expect(sort.toJson(), {'column': 'updated_at', 'order': 'desc'});
    });
  });

  group('ListFilesOptions.toJson', () {
    test('omits null values', () {
      const options = ListFilesOptions(limit: 50, prefix: 'folder/');
      expect(options.toJson(), {'limit': 50, 'prefix': 'folder/'});
    });
  });

  group('ListFilesResult.fromJson', () {
    test('parses folders and objects', () {
      final result = ListFilesResult.fromJson({
        'hasNext': true,
        'nextCursor': 'cursor-1',
        'folders': [
          {'name': 'images', 'key': 'images/'},
        ],
        'objects': [
          {'name': 'photo.png', 'key': 'images/photo.png'},
        ],
      });

      expect(result.hasNext, isTrue);
      expect(result.nextCursor, 'cursor-1');
      expect(result.folders.single.name, 'images');
      expect(result.objects.single.name, 'photo.png');
    });

    test('defaults to an empty page when fields are missing', () {
      final result = ListFilesResult.fromJson({});
      expect(result.hasNext, isFalse);
      expect(result.folders, isEmpty);
      expect(result.objects, isEmpty);
      expect(result.nextCursor, isNull);
    });
  });

  group('SignedUploadUrlResponse', () {
    const response = SignedUploadUrlResponse(
      path: 'a.png',
      signedUrl: 'https://x/a.png?token=t1',
      token: 't1',
    );

    test('toString includes path and url', () {
      expect(
        response.toString(),
        'SignedUploadUrlResponse(path: a.png, '
        'signedUrl: https://x/a.png?token=t1)',
      );
    });

    test('value equality and hashCode include the token', () {
      const same = SignedUploadUrlResponse(
        path: 'a.png',
        signedUrl: 'https://x/a.png?token=t1',
        token: 't1',
      );
      const differentToken = SignedUploadUrlResponse(
        path: 'a.png',
        signedUrl: 'https://x/a.png?token=t1',
        token: 't2',
      );

      expect(response, same);
      expect(response.hashCode, same.hashCode);
      expect(response, isNot(differentToken));
      expect(response.hashCode, isNot(differentToken.hashCode));
    });
  });

  group('SignedUrlResult', () {
    test('success exposes the url and a descriptive toString', () {
      const result = SignedUrlSuccess(path: 'a.png', signedUrl: 'https://x/a');
      expect(result, isA<SignedUrlResult>());
      expect(
        result.toString(),
        'SignedUrlSuccess(path: a.png, signedUrl: https://x/a)',
      );
    });

    test('failure exposes the error and a descriptive toString', () {
      const result = SignedUrlFailure(path: 'a.png', error: 'not found');
      expect(
        result.toString(),
        'SignedUrlFailure(path: a.png, error: not found)',
      );
    });

    test('can be matched exhaustively with a switch', () {
      const results = <SignedUrlResult>[
        SignedUrlSuccess(path: 'a.png', signedUrl: 'https://x/a'),
        SignedUrlFailure(path: 'b.png', error: 'missing'),
      ];

      final outcomes = results.map((result) {
        return switch (result) {
          SignedUrlSuccess(:final signedUrl) => 'ok:$signedUrl',
          SignedUrlFailure(:final error) => 'fail:$error',
        };
      }).toList();

      expect(outcomes, ['ok:https://x/a', 'fail:missing']);
    });
  });

  group('VersioningStatus', () {
    test('is parsed from the upper case value the server reports', () {
      final bucket = Bucket.fromJson({
        'id': 'avatars',
        'name': 'avatars',
        'created_at': '2021-01-01T00:00:00Z',
        'updated_at': '2021-01-02T00:00:00Z',
        'public': false,
        'versioning_status': 'SUSPENDED',
      });

      expect(bucket.versioningStatus, VersioningStatus.suspended);
    });

    test('is null when the server does not report it', () {
      final bucket = Bucket.fromJson({
        'id': 'avatars',
        'name': 'avatars',
        'created_at': '2021-01-01T00:00:00Z',
        'updated_at': '2021-01-02T00:00:00Z',
        'public': false,
      });

      expect(bucket.versioningStatus, isNull);
    });

    test('is null when the server reports a status this client lacks', () {
      final bucket = Bucket.fromJson({
        'id': 'avatars',
        'name': 'avatars',
        'created_at': '2021-01-01T00:00:00Z',
        'updated_at': '2021-01-02T00:00:00Z',
        'public': false,
        'versioning_status': 'ARCHIVED',
      });

      expect(bucket.versioningStatus, isNull);
    });

    test('can be matched exhaustively', () {
      String describe(VersioningStatus status) {
        return switch (status) {
          VersioningStatus.disabled => 'off',
          VersioningStatus.enabled => 'on',
          VersioningStatus.suspended => 'paused',
        };
      }

      expect(VersioningStatus.values.map(describe), ['off', 'on', 'paused']);
    });
  });

  group('LifecycleRule', () {
    test('fromJson parses the stored rule', () {
      final rule = LifecycleRule.fromJson({
        'id': 'expire-history',
        'status': 'Disabled',
        'filter': <String, dynamic>{},
        'noncurrentVersionExpiration': {
          'noncurrentDays': 30,
          'newerNoncurrentVersions': 2,
        },
      });

      expect(rule.id, 'expire-history');
      expect(rule.status, LifecycleRuleStatus.disabled);
      expect(rule.noncurrentVersionExpiration?.noncurrentDays, 30);
      expect(rule.noncurrentVersionExpiration?.newerNoncurrentVersions, 2);
    });

    test('fromJson parses a rule with only the abort action', () {
      final rule = LifecycleRule.fromJson({
        'id': 'abort-uploads',
        'status': 'Enabled',
        'filter': <String, dynamic>{},
        'abortIncompleteMultipartUpload': {'daysAfterInitiation': 3},
      });

      expect(rule.noncurrentVersionExpiration, isNull);
      expect(rule.abortIncompleteMultipartUpload?.daysAfterInitiation, 3);
    });

    test('toJson sends both actions of a rule', () {
      const rule = LifecycleRule(
        noncurrentVersionExpiration: NoncurrentVersionExpiration(
          noncurrentDays: 7,
        ),
        abortIncompleteMultipartUpload: AbortIncompleteMultipartUpload(
          daysAfterInitiation: 3,
        ),
      );

      expect(rule.toJson(), {
        'status': 'Enabled',
        'filter': <String, dynamic>{},
        'noncurrentVersionExpiration': {'noncurrentDays': 7},
        'abortIncompleteMultipartUpload': {'daysAfterInitiation': 3},
      });
    });

    test('toJson sends the empty filter and omits what is unset', () {
      const rule = LifecycleRule(
        noncurrentVersionExpiration: NoncurrentVersionExpiration(
          noncurrentDays: 7,
        ),
      );

      expect(rule.toJson(), {
        'status': 'Enabled',
        'filter': <String, dynamic>{},
        'noncurrentVersionExpiration': {'noncurrentDays': 7},
      });
    });

    test('toJson includes the id and the kept version count', () {
      const rule = LifecycleRule(
        id: 'expire-history',
        status: LifecycleRuleStatus.disabled,
        noncurrentVersionExpiration: NoncurrentVersionExpiration(
          noncurrentDays: 30,
          newerNoncurrentVersions: 2,
        ),
      );

      expect(rule.toJson(), {
        'id': 'expire-history',
        'status': 'Disabled',
        'filter': <String, dynamic>{},
        'noncurrentVersionExpiration': {
          'noncurrentDays': 30,
          'newerNoncurrentVersions': 2,
        },
      });
    });
  });

  group('version fields', () {
    const versionJson = {
      'version': 'version-1',
      'archived_at': '2024-05-01T10:00:00Z',
      'is_delete_marker': false,
      'is_versioned': true,
    };

    test('FileObject.fromJson parses them and leaves absent ones null', () {
      final versioned = FileObject.fromJson({'name': 'a.txt', ...versionJson});
      final plain = FileObject.fromJson({'name': 'a.txt'});

      expect(versioned.version, 'version-1');
      expect(versioned.archivedAt, DateTime.utc(2024, 5, 1, 10));
      expect(versioned.isDeleteMarker, isFalse);
      expect(versioned.isVersioned, isTrue);
      expect(plain.version, isNull);
      expect(plain.archivedAt, isNull);
      expect(plain.isDeleteMarker, isNull);
      expect(plain.isVersioned, isNull);
    });

    test('FileObjectV2.fromJson parses them', () {
      final file = FileObjectV2.fromJson({
        'id': 'file-id',
        'name': 'a.txt',
        'bucket_id': 'avatars',
        'created_at': '2024-01-01T00:00:00Z',
        ...versionJson,
      });

      expect(file.version, 'version-1');
      expect(file.archivedAt, DateTime.utc(2024, 5, 1, 10));
      expect(file.isDeleteMarker, isFalse);
      expect(file.isVersioned, isTrue);
    });

    test('ListedFile.fromJson parses them', () {
      final file = ListedFile.fromJson({'name': 'a.txt', ...versionJson});

      expect(file.version, 'version-1');
      expect(file.archivedAt, DateTime.utc(2024, 5, 1, 10));
      expect(file.isDeleteMarker, isFalse);
      expect(file.isVersioned, isTrue);
    });
  });

  group('version listing options', () {
    test('ListFilesOptions.toJson serializes them', () {
      const options = ListFilesOptions(
        noncurrentVersions: ListInclusion.exclude,
        deleteMarkers: ListInclusion.include,
        exactMatch: false,
      );

      expect(options.toJson(), {
        'noncurrentVersions': 'exclude',
        'deleteMarkers': 'include',
        'exactMatch': false,
      });
      expect(const ListFilesOptions().toJson(), isEmpty);
    });
  });

  group('StorageException', () {
    test('a client raised failure is not a SupabaseApiException', () {
      const SupabaseException exception = StorageException('boom');

      expect(exception, isNot(isA<SupabaseApiException>()));
    });
  });

  group('StorageTransportException', () {
    test('is a StorageException that reports the cause', () {
      const SupabaseException exception = StorageTransportException(
        'offline',
        cause: 'no route',
      );

      expect(exception, isA<StorageException>());
      expect(exception, isA<SupabaseTransportException>());
      expect(exception, isNot(isA<SupabaseApiException>()));
      expect(
        exception.toString(),
        'StorageTransportException(message: offline, errorCode: null, '
        'requestId: null, traceId: null, cause: no route)',
      );
    });
  });

  group('StorageApiException', () {
    test('is a StorageException that reports the response status', () {
      const SupabaseException exception = StorageApiException(
        'boom',
        statusCode: 500,
      );

      expect(exception, isA<StorageException>());
      expect(exception, isA<SupabaseApiException>());
    });

    test('fromJson reads message, error and statusCode', () {
      final exception = StorageApiException.fromJson({
        'message': 'not found',
        'error': 'NotFound',
        'statusCode': 404,
      }, 400);
      expect(exception.message, 'not found');
      expect(exception.errorCode, 'NotFound');
      expect(exception.statusCode, 404);
      expect(exception.requestId, isNull);
    });

    test('fromJson keeps the request id of the response', () {
      final exception = StorageApiException.fromJson(
        {'message': 'not found', 'code': 'NoSuchKey'},
        404,
        requestId: 'request-1',
      );

      expect(exception.requestId, 'request-1');
      expect(
        exception.toString(),
        'StorageApiException(message: not found, statusCode: 404, '
        'errorCode: NoSuchKey, requestId: request-1, traceId: null)',
      );
    });

    test('fromJson keeps the response headers and body', () {
      final exception = StorageApiException.fromJson(
        {'message': 'not found', 'code': 'NoSuchKey'},
        404,
        headers: {'content-type': 'application/json'},
        body: '{"message":"not found","code":"NoSuchKey"}',
      );

      expect(exception.headers, {'content-type': 'application/json'});
      expect(exception.body, '{"message":"not found","code":"NoSuchKey"}');
    });

    test('built by hand it has no headers or body', () {
      const exception = StorageApiException('boom', statusCode: 500);

      expect(exception.headers, isEmpty);
      expect(exception.body, isNull);
    });

    test('fromJson reads a stringified statusCode', () {
      final exception = StorageApiException.fromJson({
        'message': 'not found',
        'statusCode': '404',
      }, 400);
      expect(exception.statusCode, 404);
    });

    test('fromJson tolerates unexpected field types', () {
      final exception = StorageApiException.fromJson({
        'message': {'nested': 'object'},
        'error': 502,
      }, 502);

      expect(exception.message, '{message: {nested: object}, error: 502}');
      expect(exception.errorCode, '502');
      expect(exception.statusCode, 502);
    });

    test('fromJson reads the service error code apart from statusCode', () {
      final exception = StorageApiException.fromJson({
        'message': 'Object not found',
        'statusCode': '404',
        'error': 'not_found',
        'code': 'NoSuchKey',
      }, 404);
      expect(exception.errorCode, 'NoSuchKey');
      expect(exception.statusCode, 404);
    });

    test('fromJson falls back to error when the body carries no code', () {
      final exception = StorageApiException.fromJson({
        'message': 'Object not found',
        'statusCode': '404',
        'error': 'not_found',
      }, 404);
      expect(exception.errorCode, 'not_found');
    });

    test('fromJson leaves the error code null when the body has neither', () {
      final exception = StorageApiException.fromJson({
        'message': 'not found',
        'statusCode': '404',
      }, 404);
      expect(exception.errorCode, isNull);
    });

    test('fromJson unwraps the Iceberg error envelope', () {
      final exception = StorageApiException.fromJson({
        'error': {
          'message': 'Bucket already exists',
          'type': 'BucketAlreadyExists',
          'code': 409,
        },
      }, 409);

      expect(exception.message, 'Bucket already exists');
      expect(exception.errorCode, 'BucketAlreadyExists');
      expect(exception.statusCode, 409);
    });

    test('fromJson falls back to the top level of a partial envelope', () {
      final exception = StorageApiException.fromJson({
        'message': 'Rate limit exceeded',
        'code': 'TooManyRequests',
        'error': {'detail': 'slow down'},
      }, 429);

      expect(exception.message, 'Rate limit exceeded');
      expect(exception.errorCode, 'TooManyRequests');
      expect(exception.statusCode, 429);
    });

    test('fromJson tolerates an empty Iceberg error envelope', () {
      final exception = StorageApiException.fromJson({
        'error': <String, dynamic>{},
      }, 500);

      expect(exception.message, '{error: {}}');
      expect(exception.errorCode, isNull);
      expect(exception.statusCode, 500);
    });

    test(
      'fromJson falls back to the response status code and stringified body',
      () {
        final exception = StorageApiException.fromJson({'foo': 'bar'}, 400);
        expect(exception.message, "{foo: bar}");
        expect(exception.statusCode, 400);
      },
    );
  });

  group('TransformOptions.toQueryParameters', () {
    test('omits null values and snake-cases the resize mode', () {
      const options = TransformOptions(
        width: 100,
        height: 200,
        resize: ResizeMode.cover,
        quality: 80,
        format: RequestImageFormat.origin,
      );

      expect(options.toQueryParameters, {
        'width': '100',
        'height': '200',
        'resize': 'cover',
        'quality': '80',
        'format': 'origin',
      });
    });

    test('is empty when nothing is set', () {
      const options = TransformOptions();
      expect(options.toQueryParameters, isEmpty);
    });
  });

  group('DownloadBehavior', () {
    test('withOriginalName has an empty query value', () {
      expect(DownloadBehavior.withOriginalName.queryValue, '');
    });

    test('named carries the provided file name', () {
      expect(
        const DownloadBehavior.named('report.pdf').queryValue,
        'report.pdf',
      );
    });
  });
}
