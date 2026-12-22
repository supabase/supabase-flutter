import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' show ClientException;
import 'package:supabase_common/supabase_common.dart' show runWithRetryJitter;
import 'package:supabase_storage/supabase_storage.dart';
import 'package:supabase_test/internal.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

const String supabaseUrl = 'SUPABASE_TEST_URL';
const String supabaseKey = 'SUPABASE_TEST_KEY';

Map<String, dynamic> get testBucketJson => {
  'id': 'test_bucket',
  'name': 'test_bucket',
  'owner': 'owner_id',
  'created_at': '2024-01-01T00:00:00.000Z',
  'updated_at': '2024-01-02T00:00:00.000Z',
  'public': false,
};

Map<String, dynamic> get testAnalyticsBucketJson => {
  'id': 'warehouse',
  'name': 'warehouse',
  'created_at': '2024-01-01T00:00:00.000Z',
  'updated_at': '2024-01-02T00:00:00.000Z',
};

Map<String, dynamic> get testFileObjectJson => {
  'name': 'test_bucket',
  'id': 'test_bucket',
  'bucket_id': 'public',
  'owner': 'owner_id',
  'updated_at': null,
  'created_at': null,
  'buckets': testBucketJson,
};

String get bucketUrl => '$supabaseUrl/storage/v1/bucket';
String get objectUrl => '$supabaseUrl/storage/v1/object';

void main() {
  late SupabaseStorageClient client;
  late MockSupabaseHttpClient customHttpClient = MockSupabaseHttpClient();
  tearDown(() {
    final file = File('a.txt');
    if (file.existsSync()) file.deleteSync();
    customHttpClient.reset();
  });

  group('Client with custom http client', () {
    setUp(() {
      client = SupabaseStorageClient(
        '$supabaseUrl/storage/v1',
        {
          'Authorization': 'Bearer $supabaseKey',
        },
        httpClient: customHttpClient,
      );
    });

    test('should list buckets', () async {
      customHttpClient.stub([testBucketJson, testBucketJson]);

      final response = await client.listBuckets();
      expect(response, isA<List<Bucket>>());
      expect(customHttpClient.requests.last.url.query, isEmpty);
    });

    test('should list buckets without query params when no options', () async {
      customHttpClient.stub([testBucketJson]);

      await client.listBuckets(const ListBucketsOptions());
      expect(customHttpClient.requests.last.url.query, isEmpty);
    });

    test(
      'should list buckets with filter, sort and pagination options',
      () async {
        customHttpClient.stub([testBucketJson]);

        await client.listBuckets(
          const ListBucketsOptions(
            limit: 10,
            offset: 5,
            search: 'prod',
            sortColumn: BucketSortColumn.createdAt,
            sortOrder: SortDirection.descending,
          ),
        );

        final queryParameters =
            customHttpClient.requests.last.url.queryParameters;
        expect(queryParameters['limit'], '10');
        expect(queryParameters['offset'], '5');
        expect(queryParameters['search'], 'prod');
        expect(queryParameters['sortColumn'], 'created_at');
        expect(queryParameters['sortOrder'], 'desc');
      },
    );

    test('should include limit and offset of zero', () async {
      customHttpClient.stub([testBucketJson]);

      await client.listBuckets(
        const ListBucketsOptions(limit: 0, offset: 0),
      );

      final queryParameters =
          customHttpClient.requests.last.url.queryParameters;
      expect(queryParameters['limit'], '0');
      expect(queryParameters['offset'], '0');
    });

    test('should create bucket', () async {
      const testBucketId = 'test_bucket';

      customHttpClient.stub({'name': 'test_bucket'});

      await client.createBucket(testBucketId);

      expect(customHttpClient.requests.last.jsonBody, {
        'id': testBucketId,
        'name': testBucketId,
      });
    });

    test('should get bucket', () async {
      const testBucketId = 'test_bucket';

      customHttpClient.stub(testBucketJson);

      final response = await client.getBucket(testBucketId);
      expect(response, isA<Bucket>());
      expect(response.id, testBucketId);
      expect(response.name, testBucketId);
    });

    test('should empty bucket', () async {
      const testBucketId = 'test_bucket';

      customHttpClient.stub({'message': 'Emptied'});

      await client.emptyBucket(testBucketId);

      expect(
        customHttpClient.requestsTo(
          '/storage/v1/bucket/$testBucketId/empty',
          method: HttpMethod.post,
        ),
        hasLength(1),
      );
    });

    test('should delete bucket', () async {
      const testBucketId = 'test_bucket';

      customHttpClient.stub({'message': 'Deleted'});

      await client.deleteBucket(testBucketId);

      expect(
        customHttpClient.requestsTo(
          '/storage/v1/bucket/$testBucketId',
          method: HttpMethod.delete,
        ),
        hasLength(1),
      );
    });

    test('should purgeBucketCache issuing DELETE to /cdn/{bucket}', () async {
      customHttpClient.stub({'message': 'success'});

      await client.purgeBucketCache('test_bucket');

      final request = customHttpClient.requests.last;
      expect(request.method, 'DELETE');
      expect(
        request.url.toString(),
        endsWith('/storage/v1/cdn/test_bucket'),
      );
      expect(request.url.query, isEmpty);
    });

    test('should purgeBucketCache with transformations query param', () async {
      customHttpClient.stub({'message': 'success'});

      await client.purgeBucketCache(
        'test_bucket',
        transformations: true,
      );

      final request = customHttpClient.requests.last;
      expect(request.method, 'DELETE');
      expect(request.url.queryParameters['transformations'], 'true');
    });

    test('should purgeProjectCache issuing DELETE to /cdn/', () async {
      customHttpClient.stub({'message': 'success'});

      await client.purgeProjectCache();

      final request = customHttpClient.requests.last;
      expect(request.method, HttpMethod.delete.value);
      expect(request.url.toString(), endsWith('/storage/v1/cdn/'));
      expect(request.url.query, isEmpty);
    });

    test('should purgeProjectCache with transformations query param', () async {
      customHttpClient.stub({'message': 'success'});

      await client.purgeProjectCache(transformations: true);

      final request = customHttpClient.requests.last;
      expect(request.method, HttpMethod.delete.value);
      expect(request.url.path, endsWith('/storage/v1/cdn/'));
      expect(request.url.queryParameters['transformations'], 'true');
    });

    test('encodes a bucket id as a single path segment', () async {
      const id = 'my bucket?x#y/z';
      const encoded = 'my%20bucket%3Fx%23y%2Fz';
      customHttpClient
        ..stub(testBucketJson, method: HttpMethod.get)
        ..stub({'message': 'ok'}, method: HttpMethod.put)
        ..stub({'message': 'ok'}, method: HttpMethod.post)
        ..stub({'message': 'ok'}, method: HttpMethod.delete);

      await client.getBucket(id);
      await client.updateBucket(id, const BucketOptions(public: true));
      await client.emptyBucket(id);
      await client.deleteBucket(id);
      await client.purgeBucketCache(id);
      await client.deleteAnalyticsBucket(id);

      expect(
        customHttpClient.requests.map((request) => request.url.path),
        [
          endsWith('/storage/v1/bucket/$encoded'),
          endsWith('/storage/v1/bucket/$encoded'),
          endsWith('/storage/v1/bucket/$encoded/empty'),
          endsWith('/storage/v1/bucket/$encoded'),
          endsWith('/storage/v1/cdn/$encoded'),
          endsWith('/storage/v1/iceberg/bucket/$encoded'),
        ],
      );
      for (final request in customHttpClient.requests) {
        expect(request.url.hasQuery, isFalse);
        expect(request.url.hasFragment, isFalse);
      }
    });

    test('rejects a bucket id that is not a single path segment', () async {
      for (final id in ['', '.', '..']) {
        await expectLater(client.purgeBucketCache(id), throwsArgumentError);
        await expectLater(client.emptyBucket(id), throwsArgumentError);
        expect(
          () => client.from(id).getPublicUrl('a.txt'),
          throwsArgumentError,
        );
      }
      expect(customHttpClient.requests, isEmpty);
    });

    test('encodes the bucket id of a file operation', () async {
      const encoded = 'my%20bucket%3Fx';
      customHttpClient
        ..stub({'Key': 'my bucket?x/a.txt'}, method: HttpMethod.post)
        ..stub(<String, dynamic>{}, method: HttpMethod.post, times: 1)
        ..stub([], method: HttpMethod.delete);
      final api = client.from('my bucket?x');

      await api.list();
      await api.uploadBinary('a.txt', Uint8List(1));
      await api.remove(['a.txt']);

      expect(
        customHttpClient.requests.map((request) => request.url.path),
        [
          endsWith('/storage/v1/object/list-v2/$encoded'),
          endsWith('/storage/v1/object/$encoded/a.txt'),
          endsWith('/storage/v1/object/$encoded'),
        ],
      );
      expect(
        api.getPublicUrl('a.txt'),
        '$supabaseUrl/storage/v1/object/public/$encoded/a.txt',
      );
    });

    test('should create analytics bucket', () async {
      customHttpClient.stub(testAnalyticsBucketJson);

      final response = await client.createAnalyticsBucket('warehouse');

      final request = customHttpClient.requests.last;
      expect(request.method, 'POST');
      expect(request.url.toString(), endsWith('/storage/v1/iceberg/bucket'));
      expect(request.jsonBody, {'name': 'warehouse'});
      expect(response, isA<AnalyticsBucket>());
      expect(response.id, 'warehouse');
      expect(response.name, 'warehouse');
      expect(response.createdAt, DateTime.parse('2024-01-01T00:00:00.000Z'));
      expect(response.updatedAt, DateTime.parse('2024-01-02T00:00:00.000Z'));
    });

    test('should list analytics buckets without query params', () async {
      customHttpClient.stub([testAnalyticsBucketJson]);

      final response = await client.listAnalyticsBuckets();

      final request = customHttpClient.requests.last;
      expect(request.method, 'GET');
      expect(request.url.toString(), endsWith('/storage/v1/iceberg/bucket'));
      expect(request.url.query, isEmpty);
      expect(response, isA<List<AnalyticsBucket>>());
      expect(response.single.name, 'warehouse');
    });

    test('should list analytics buckets with options', () async {
      customHttpClient.stub([testAnalyticsBucketJson]);

      await client.listAnalyticsBuckets(
        const ListBucketsOptions(
          limit: 10,
          offset: 5,
          search: 'ware',
          sortColumn: BucketSortColumn.createdAt,
          sortOrder: SortDirection.descending,
        ),
      );

      final queryParameters =
          customHttpClient.requests.last.url.queryParameters;
      expect(queryParameters['limit'], '10');
      expect(queryParameters['offset'], '5');
      expect(queryParameters['search'], 'ware');
      expect(queryParameters['sortColumn'], 'created_at');
      expect(queryParameters['sortOrder'], 'desc');
    });

    test('reads the error of a failed analytics bucket request', () async {
      customHttpClient.stub({
        'error': {
          'message': 'Bucket already exists',
          'type': 'BucketAlreadyExists',
          'code': 409,
        },
      }, statusCode: 409);

      await expectLater(
        client.createAnalyticsBucket('warehouse'),
        throwsA(
          isA<StorageApiException>()
              .having((e) => e.message, 'message', 'Bucket already exists')
              .having((e) => e.errorCode, 'errorCode', 'BucketAlreadyExists')
              .having((e) => e.statusCode, 'statusCode', 409),
        ),
      );
    });

    test('should delete analytics bucket', () async {
      customHttpClient.stub({'message': 'Successfully deleted'});

      await client.deleteAnalyticsBucket('warehouse');

      final request = customHttpClient.requests.last;
      expect(request.method, 'DELETE');
      expect(
        request.url.toString(),
        endsWith('/storage/v1/iceberg/bucket/warehouse'),
      );
    });

    test('should upload file', () async {
      final file = File('a.txt');
      file.writeAsStringSync('File content');

      customHttpClient.stub({
        'Id': 'e668cf46-2f9b-4a89-8889-9d95f2653c78',
        'Key': 'public/a.txt',
        'version': 'version-1',
      });

      final response = await client.from('public').upload('a.txt', file);
      expect(response.id, 'e668cf46-2f9b-4a89-8889-9d95f2653c78');
      expect(response.path, 'a.txt');
      expect(response.fullPath, 'public/a.txt');
      expect(response.versionId, 'version-1');
    });

    test('should update file', () async {
      final file = File('a.txt');
      file.writeAsStringSync('Updated content');

      customHttpClient.stub({
        'Id': 'e668cf46-2f9b-4a89-8889-9d95f2653c78',
        'Key': 'public/a.txt',
        'version': 'version-1',
      });

      final response = await client.from('public').update('a.txt', file);
      expect(response.id, 'e668cf46-2f9b-4a89-8889-9d95f2653c78');
      expect(response.path, 'a.txt');
      expect(response.fullPath, 'public/a.txt');
      expect(response.versionId, 'version-1');
    });

    test('should move file', () async {
      customHttpClient.stub({'message': 'Move'});

      await client.from('public').move('a.txt', 'b.txt');

      expect(customHttpClient.requests.last.jsonBody, {
        'bucketId': 'public',
        'sourceKey': 'a.txt',
        'destinationKey': 'b.txt',
      });
    });

    test('should purgeCache issuing DELETE to /cdn/{bucket}/{path}', () async {
      customHttpClient.stub({'message': 'success'});

      await client.from('public').purgeCache('folder/a.txt');

      final request = customHttpClient.requests.last;
      expect(request.method, 'DELETE');
      expect(
        request.url.toString(),
        endsWith('/storage/v1/cdn/public/folder/a.txt'),
      );
      expect(request.url.query, isEmpty);
    });

    test('should purgeCache with transformations query param', () async {
      customHttpClient.stub({'message': 'success'});

      await client
          .from('public')
          .purgeCache('folder/a.txt', transformations: true);

      final request = customHttpClient.requests.last;
      expect(request.method, 'DELETE');
      expect(
        request.url.queryParameters['transformations'],
        'true',
      );
    });

    test('should createSignedUrl file', () async {
      customHttpClient.stub({'signedURL': '/signed/url'});

      final response = await client.from('public').createSignedUrl('b.txt', 60);
      expect(response, isA<String>());
      expect(response, endsWith('/signed/url'));
    });

    test(
      'createSignedUrl throws StorageException when signedURL is null',
      () async {
        customHttpClient.stub({'signedURL': null});

        await expectLater(
          client.from('public').createSignedUrl('missing.txt', 60),
          throwsA(
            allOf(
              isA<StorageException>().having(
                (e) => e.message,
                'message',
                'No signed URL returned by API',
              ),
              isNot(isA<SupabaseApiException>()),
            ),
          ),
        );
      },
    );

    test(
      'createSignedUrls returns success and failure for mixed paths',
      () async {
        customHttpClient.stub([
          {
            'path': 'exists.txt',
            'signedURL': '/storage/v1/object/sign/public/exists.txt?token=abc',
          },
          {
            'path': 'missing.txt',
            'signedURL': null,
            'error': 'not_found',
          },
        ]);

        final results = await client.from('public').createSignedUrls([
          'exists.txt',
          'missing.txt',
        ], 60);

        expect(results.length, 2);
        expect(results[0], isA<SignedUrlSuccess>());
        expect(results[1], isA<SignedUrlFailure>());

        final success = results[0] as SignedUrlSuccess;
        expect(success.path, 'exists.txt');
        expect(
          success.signedUrl,
          endsWith('/storage/v1/object/sign/public/exists.txt?token=abc'),
        );

        final failure = results[1] as SignedUrlFailure;
        expect(failure.path, 'missing.txt');
        expect(failure.error, 'not_found');
      },
    );

    test('createSignedUploadUrl omits x-upsert by default', () async {
      customHttpClient.stub({
        'url': '/object/upload/sign/public/a.txt?token=xyz',
      });

      await client.from('public').createSignedUploadUrl('a.txt');

      final request = customHttpClient.requests.single;
      expect(request.headers.containsKey('x-upsert'), isFalse);
    });

    test('createSignedUploadUrl sends x-upsert when upserting', () async {
      customHttpClient.stub({
        'url': '/object/upload/sign/public/a.txt?token=xyz',
      });

      final response = await client
          .from('public')
          .createSignedUploadUrl('a.txt', upsert: true);

      expect(response.token, 'xyz');

      final request = customHttpClient.requests.single;
      expect(request.headers['x-upsert'], 'true');
    });

    test('list posts options and parses the result', () async {
      customHttpClient.stub({
        'hasNext': true,
        'nextCursor': 'cursor-2',
        'folders': [
          {'name': 'folder', 'key': 'prefix/folder/'},
        ],
        'objects': [
          {
            'name': 'image.png',
            'key': 'prefix/image.png',
            'id': 'object-id',
            'updated_at': '2026-01-01T00:00:00Z',
            'created_at': '2026-01-01T00:00:00Z',
            'metadata': {'size': 10},
          },
        ],
      });

      final result = await client
          .from('public')
          .list(
            options: const ListFilesOptions(
              prefix: 'prefix/',
              limit: 100,
              withDelimiter: true,
              sortBy: FileSort(
                column: FileSortColumn.createdAt,
                order: SortDirection.descending,
              ),
            ),
          );

      final request = customHttpClient.requests.single;
      expect(request.url.toString(), '$objectUrl/list-v2/public');
      expect(request.jsonBody, {
        'prefix': 'prefix/',
        'limit': 100,
        'with_delimiter': true,
        'sortBy': {'column': 'created_at', 'order': 'desc'},
      });

      expect(result.hasNext, isTrue);
      expect(result.nextCursor, 'cursor-2');
      expect(result.folders.single.name, 'folder');
      expect(result.folders.single.key, 'prefix/folder/');
      expect(result.objects.single.name, 'image.png');
      expect(result.objects.single.id, 'object-id');
      expect(result.objects.single.metadata, {'size': 10});
    });

    test('list defaults to an empty body and empty result', () async {
      customHttpClient.stub({
        'hasNext': false,
        'objects': <dynamic>[],
      });

      final result = await client.from('public').list();

      final request = customHttpClient.requests.single;
      expect(request.jsonBody, <String, dynamic>{});
      expect(result.hasNext, isFalse);
      expect(result.folders, isEmpty);
      expect(result.objects, isEmpty);
      expect(result.nextCursor, isNull);
    });

    test('should download public file', () async {
      final file = File('a.txt');
      file.writeAsStringSync('Updated content');

      customHttpClient.stub(file.readAsBytesSync());

      final response = await client.from('public_bucket').download('b.txt');
      expect(response, isA<Uint8List>());
      expect(String.fromCharCodes(response), 'Updated content');
    });

    test('should download public file with query params', () async {
      final file = File('a.txt');
      file.writeAsStringSync('Updated content');

      customHttpClient.stub(file.readAsBytesSync());

      final response = await client
          .from('public_bucket')
          .download('b.txt', queryParameters: {'version': '1'});
      expect(response, isA<Uint8List>());
      expect(String.fromCharCodes(response), 'Updated content');

      expect(customHttpClient.requests.length, 1);

      final request = customHttpClient.requests.first;
      expect(request.url.queryParameters, {'version': '1'});
    });

    test('downloadStream yields the response body as a byte stream', () async {
      final file = File('a.txt');
      file.writeAsStringSync('Streamed content');
      customHttpClient.stub(file.readAsBytesSync());

      final download = await client
          .from('public_bucket')
          .downloadStream('b.txt');
      expect(download, isA<Stream<Uint8List>>());
      final bytes = await download.expand((chunk) => chunk).toList();

      expect(String.fromCharCodes(bytes), 'Streamed content');

      final request = customHttpClient.requests.single;
      expect(request.url.toString(), contains('/object/public_bucket/b.txt'));
    });

    test('downloadStream appends transform and cacheNonce', () async {
      customHttpClient.stub(Uint8List.fromList([1, 2, 3]));

      final download = await client
          .from('public_bucket')
          .downloadStream(
            'b.txt',
            transform: const TransformOptions(width: 200),
            cacheNonce: 'v2',
          );
      await download.drain<void>();

      final request = customHttpClient.requests.single;
      expect(
        request.url.toString(),
        contains('/render/image/authenticated/public_bucket/b.txt'),
      );
      expect(request.url.queryParameters, {'width': '200', 'cacheNonce': 'v2'});
    });

    test('download sends a byte range as a Range header', () async {
      customHttpClient.stub(Uint8List.fromList([1, 2]), statusCode: 206);

      final response = await client
          .from('public_bucket')
          .download('b.txt', range: ByteRange(10, 11));

      expect(response, [1, 2]);
      expect(customHttpClient.requests.single.headers['range'], 'bytes=10-11');
    });

    test('downloadStream sends a range that runs to the end', () async {
      customHttpClient.stub(Uint8List.fromList([1, 2]), statusCode: 206);

      final download = await client
          .from('public_bucket')
          .downloadStream('b.txt', range: ByteRange(10));
      final bytes = await download.expand((chunk) => chunk).toList();

      expect(download.statusCode, 206);
      expect(bytes, [1, 2]);
      expect(customHttpClient.requests.single.headers['range'], 'bytes=10-');
    });

    test('a range answered with the whole file fails the download', () async {
      customHttpClient.stub(Uint8List.fromList([1, 2, 3]));

      await expectLater(
        client.from('public_bucket').download('b.txt', range: ByteRange(1, 2)),
        throwsA(
          isA<StorageException>().having(
            (error) => error.message,
            'message',
            allOf(contains('bytes=1-2'), contains('status 200')),
          ),
        ),
      );
    });

    test('a range answered with the whole file is streamed as it is', () async {
      customHttpClient.stub(Uint8List.fromList([1, 2, 3]));

      final download = await client
          .from('public_bucket')
          .downloadStream('b.txt', range: ByteRange(1));

      expect(download.statusCode, 200);
      expect(download.contentRange, isNull);
      expect(await download.expand((chunk) => chunk).toList(), [1, 2, 3]);
    });

    test(
      'a range of a transformed image is sent to the render endpoint',
      () async {
        customHttpClient.stub(Uint8List.fromList([1, 2]), statusCode: 206);

        await client
            .from('public_bucket')
            .download(
              'b.png',
              transform: const TransformOptions(width: 200),
              range: ByteRange(0, 1023),
            );

        final request = customHttpClient.requests.single;
        expect(
          request.url.path,
          endsWith('/render/image/authenticated/public_bucket/b.png'),
        );
        expect(request.headers['range'], 'bytes=0-1023');
      },
    );

    test('download sends no Range header without a range', () async {
      customHttpClient.stub(Uint8List.fromList([1, 2]));

      await client.from('public_bucket').download('b.txt');

      expect(customHttpClient.requests.single.headers['range'], isNull);
    });

    test('a range with a negative start or an end before it is rejected', () {
      expect(() => ByteRange(-1, 10), throwsRangeError);
      expect(() => ByteRange(10, 9), throwsRangeError);
      expect(ByteRange(10, 10).end, 10);
    });

    test('downloadStream throws an error status from the future', () async {
      customHttpClient.stub({'message': 'Object not found'}, statusCode: 404);

      await expectLater(
        client.from('public_bucket').downloadStream('missing.txt'),
        throwsA(
          isA<StorageApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            404,
          ),
        ),
      );
    });

    test('surfaces the service error code from the response body', () async {
      customHttpClient.stub({
        'statusCode': '404',
        'error': 'not_found',
        'code': 'NoSuchKey',
        'message': 'Object not found',
      }, statusCode: 404);

      await expectLater(
        client.from('public_bucket').download('missing.txt'),
        throwsA(
          isA<StorageApiException>()
              .having((e) => e.errorCode, 'errorCode', 'NoSuchKey')
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.message, 'message', 'Object not found'),
        ),
      );
    });

    test('falls back to error when the response body has no code', () async {
      customHttpClient.stub({
        'statusCode': '404',
        'error': 'not_found',
        'message': 'Object not found',
      }, statusCode: 404);

      await expectLater(
        client.from('public_bucket').download('missing.txt'),
        throwsA(
          isA<StorageException>().having(
            (e) => e.errorCode,
            'errorCode',
            'not_found',
          ),
        ),
      );
    });

    test('should get public URL of a path', () {
      final response = client.from('files').getPublicUrl('b.txt');
      expect(response, '$objectUrl/public/files/b.txt');
    });

    test('getPublicUrl appends download with the original file name', () {
      final response = client
          .from('files')
          .getPublicUrl(
            'b.txt',
            download: DownloadBehavior.withOriginalName,
          );
      expect(response, '$objectUrl/public/files/b.txt?download=');
    });

    test('getPublicUrl appends download with a custom file name', () {
      final response = client
          .from('files')
          .getPublicUrl(
            'b.txt',
            download: DownloadBehavior.named('my file.txt'),
          );
      expect(
        response,
        '$objectUrl/public/files/b.txt?download=my+file.txt',
      );
    });

    test('getPublicUrl with empty transform does not use render endpoint', () {
      final response = client
          .from('files')
          .getPublicUrl('b.txt', transform: const TransformOptions());
      expect(response, '$objectUrl/public/files/b.txt');
      expect(response, isNot(contains('/render/image/')));
    });

    test('getPublicUrl with actual transform uses render endpoint', () {
      final response = client
          .from('files')
          .getPublicUrl('b.txt', transform: const TransformOptions(width: 200));
      expect(
        response,
        '$supabaseUrl/storage/v1/render/image/public/files/b.txt?width=200',
      );
    });

    test(
      'download with empty transform does not use render endpoint',
      () async {
        final file = File('a.txt');
        file.writeAsStringSync('Updated content');
        customHttpClient.stub(file.readAsBytesSync());

        await client
            .from('public_bucket')
            .download('b.txt', transform: const TransformOptions());

        final request = customHttpClient.requests.first;
        expect(request.url.toString(), contains('/object/public_bucket/b.txt'));
        expect(request.url.toString(), isNot(contains('/render/image/')));
      },
    );

    test('download with actual transform uses render endpoint', () async {
      final file = File('a.txt');
      file.writeAsStringSync('Updated content');
      customHttpClient.stub(file.readAsBytesSync());

      await client
          .from('public_bucket')
          .download('b.txt', transform: const TransformOptions(width: 200));

      final request = customHttpClient.requests.first;
      expect(
        request.url.toString(),
        contains('/render/image/authenticated/public_bucket/b.txt'),
      );
      expect(request.url.queryParameters, {'width': '200'});
    });

    test('createSignedUrl appends download to the token query', () async {
      customHttpClient.stub({
        'signedURL': '/object/sign/public/b.txt?token=abc',
      });

      final response = await client
          .from('public')
          .createSignedUrl(
            'b.txt',
            60,
            download: DownloadBehavior.named('report.pdf'),
          );
      expect(response, endsWith('?token=abc&download=report.pdf'));
    });

    test('createSignedUrls appends download to each URL', () async {
      customHttpClient.stub([
        {
          'path': 'exists.txt',
          'signedURL': '/object/sign/public/exists.txt?token=abc',
        },
      ]);

      final results = await client
          .from('public')
          .createSignedUrls(
            ['exists.txt'],
            60,
            download: DownloadBehavior.withOriginalName,
          );

      final success = results.single as SignedUrlSuccess;
      expect(success.signedUrl, endsWith('?token=abc&download='));
    });

    test('getPublicUrl appends cacheNonce', () {
      final response = client
          .from('files')
          .getPublicUrl('b.txt', cacheNonce: 'v2');
      expect(response, '$objectUrl/public/files/b.txt?cacheNonce=v2');
    });

    test('getPublicUrl appends download before cacheNonce', () {
      final response = client
          .from('files')
          .getPublicUrl(
            'b.txt',
            download: DownloadBehavior.withOriginalName,
            cacheNonce: 'v2',
          );
      expect(response, '$objectUrl/public/files/b.txt?download=&cacheNonce=v2');
    });

    test('download appends cacheNonce query parameter', () async {
      final file = File('a.txt');
      file.writeAsStringSync('Updated content');
      customHttpClient.stub(file.readAsBytesSync());

      await client.from('public_bucket').download('b.txt', cacheNonce: 'v2');

      final request = customHttpClient.requests.first;
      expect(request.url.queryParameters, {'cacheNonce': 'v2'});
    });

    test('createSignedUrl omits an empty transform from the body', () async {
      customHttpClient.stub({
        'signedURL': '/object/sign/public/b.txt?token=abc',
      });

      await client
          .from('public')
          .createSignedUrl('b.txt', 60, transform: const TransformOptions());

      expect(customHttpClient.requests.single.jsonBody, {'expiresIn': 60});
    });

    test('createSignedUrl sends a non-empty transform in the body', () async {
      customHttpClient.stub({
        'signedURL': '/object/sign/public/b.txt?token=abc',
      });

      await client
          .from('public')
          .createSignedUrl(
            'b.txt',
            60,
            transform: const TransformOptions(width: 200),
          );

      expect(customHttpClient.requests.single.jsonBody, {
        'expiresIn': 60,
        'transform': {'width': '200'},
      });
    });

    test('createSignedUrl appends cacheNonce to the token query', () async {
      customHttpClient.stub({
        'signedURL': '/object/sign/public/b.txt?token=abc',
      });

      final response = await client
          .from('public')
          .createSignedUrl('b.txt', 60, cacheNonce: 'v2');
      expect(response, endsWith('?token=abc&cacheNonce=v2'));
    });

    test('createSignedUrls appends cacheNonce to each URL', () async {
      customHttpClient.stub([
        {
          'path': 'exists.txt',
          'signedURL': '/object/sign/public/exists.txt?token=abc',
        },
      ]);

      final results = await client
          .from('public')
          .createSignedUrls(['exists.txt'], 60, cacheNonce: 'v2');

      final success = results.single as SignedUrlSuccess;
      expect(success.signedUrl, endsWith('?token=abc&cacheNonce=v2'));
    });

    test('should remove file', () async {
      customHttpClient.stub([testFileObjectJson, testFileObjectJson]);

      final response = await client.from('public').remove(['a.txt', 'b.txt']);
      expect(response, isA<List<dynamic>>());
      expect(response.length, 2);
    });

    group('exists', () {
      test('reads the object info and is true when it is returned', () async {
        customHttpClient.stub({
          'id': 'file-id',
          'version': 'version-1',
          'name': 'a.txt',
          'bucket_id': 'public',
          'created_at': '2024-01-01T00:00:00.000Z',
        });

        final exists = await client.from('public').exists('a.txt');

        expect(exists, isTrue);
        final request = customHttpClient.requests.single;
        expect(request.method, HttpMethod.get.value);
        expect(request.url.path, endsWith('/object/info/public/a.txt'));
      });

      test('is false for a missing object', () async {
        customHttpClient.stub({
          'statusCode': '404',
          'code': 'NoSuchKey',
          'error': 'NoSuchKey',
          'message': 'Object not found',
        }, statusCode: 404);

        expect(await client.from('public').exists('missing.txt'), isFalse);
      });

      test('is false for a 404 that carries no error code', () async {
        customHttpClient.stub({
          'statusCode': '404',
          'message': 'Object not found',
        }, statusCode: 404);

        expect(await client.from('public').exists('missing.txt'), isFalse);
      });

      test(
        'throws for an invalid JWT instead of reporting a missing object',
        () async {
          customHttpClient.stub({
            'statusCode': '400',
            'code': 'InvalidJWT',
            'error': 'InvalidJWT',
            'message': 'Invalid JWT',
          }, statusCode: 400);

          await expectLater(
            client.from('public').exists('a.txt'),
            throwsA(
              isA<StorageApiException>().having(
                (error) => error.errorCode,
                'errorCode',
                'InvalidJWT',
              ),
            ),
          );
        },
      );

      test('throws for a missing bucket', () async {
        customHttpClient.stub({
          'statusCode': '404',
          'code': 'NoSuchBucket',
          'error': 'NoSuchBucket',
          'message': 'Bucket not found',
        }, statusCode: 404);

        await expectLater(
          client.from('missing').exists('a.txt'),
          throwsA(
            isA<StorageApiException>().having(
              (error) => error.errorCode,
              'errorCode',
              'NoSuchBucket',
            ),
          ),
        );
      });
    });

    group('object versioning', () {
      final versionedFileJson = {
        ...testFileObjectJson,
        'version': 'version-1',
        'archived_at': '2024-05-01T10:00:00.000Z',
        'is_delete_marker': false,
        'is_versioned': true,
      };

      Map<String, dynamic> sentBody() {
        return customHttpClient.requests.single.jsonBody
            as Map<String, dynamic>;
      }

      test('createBucket sends the versioning status', () async {
        customHttpClient.stub({'name': 'test_bucket'});

        await client.createBucket(
          'test_bucket',
          const BucketOptions(
            public: false,
            versioningStatus: VersioningStatus.enabled,
          ),
        );

        expect(sentBody()['versioning_status'], 'ENABLED');
      });

      test('createBucket omits the versioning status when unset', () async {
        customHttpClient.stub({'name': 'test_bucket'});

        await client.createBucket('test_bucket');

        expect(sentBody(), isNot(contains('versioning_status')));
      });

      test('updateBucket only sends the options that are set', () async {
        customHttpClient.stub({'message': 'Successfully updated'});

        await client.updateBucket(
          'test_bucket',
          const BucketOptions(versioningStatus: VersioningStatus.enabled),
        );

        expect(sentBody(), {
          'id': 'test_bucket',
          'name': 'test_bucket',
          'versioning_status': 'ENABLED',
        });
      });

      test('createBucket sends the file size limit in bytes', () async {
        customHttpClient.stub({'name': 'test_bucket'});

        await client.createBucket(
          'test_bucket',
          const BucketOptions(public: true, fileSizeLimit: 1024),
        );

        expect(sentBody(), {
          'id': 'test_bucket',
          'name': 'test_bucket',
          'public': true,
          'file_size_limit': 1024,
        });
      });

      test('updateBucket sends the versioning status', () async {
        customHttpClient.stub({'message': 'Successfully updated'});

        await client.updateBucket(
          'test_bucket',
          const BucketOptions(
            public: false,
            versioningStatus: VersioningStatus.suspended,
          ),
        );

        expect(sentBody()['versioning_status'], 'SUSPENDED');
      });

      test('getBucket reports the versioning status', () async {
        customHttpClient.stub({
          ...testBucketJson,
          'versioning_status': 'ENABLED',
        });

        final bucket = await client.getBucket('test_bucket');

        expect(bucket.versioningStatus, VersioningStatus.enabled);
      });

      test('getBucketLifecycle fetches the stored rules', () async {
        customHttpClient.stub({
          'rules': [lifecycleRuleJson(newerNoncurrentVersions: 2)],
        });

        final rules = await client.getBucketLifecycle('test_bucket');

        final request = customHttpClient.requests.single;
        expect(request.method, 'GET');
        expect(request.url.path, endsWith('/bucket/test_bucket/lifecycle'));
        expect(rules.single.id, 'expire-history');
        expect(rules.single.status, LifecycleRuleStatus.enabled);
        expect(rules.single.noncurrentVersionExpiration?.noncurrentDays, 30);
        expect(
          rules.single.noncurrentVersionExpiration?.newerNoncurrentVersions,
          2,
        );
      });

      test(
        'getBucketLifecycle decodes an unrecognized status as unknown',
        () async {
          customHttpClient.stub({
            'rules': [lifecycleRuleJson()..['status'] = 'Paused'],
          });

          final rules = await client.getBucketLifecycle('test_bucket');

          expect(rules.single.status, LifecycleRuleStatus.unknown);
        },
      );

      test('updateBucketLifecycle puts the whole policy', () async {
        customHttpClient.stub({
          'rules': [lifecycleRuleJson(id: 'generated-id', noncurrentDays: 7)],
        });

        final rules = await client.updateBucketLifecycle('test_bucket', [
          const LifecycleRule(
            noncurrentVersionExpiration: NoncurrentVersionExpiration(
              noncurrentDays: 7,
            ),
          ),
        ]);

        final request = customHttpClient.requests.single;
        expect(request.method, 'PUT');
        expect(request.url.path, endsWith('/bucket/test_bucket/lifecycle'));
        expect(request.jsonBody, {
          'rules': [
            {
              'status': 'Enabled',
              'filter': <String, dynamic>{},
              'noncurrentVersionExpiration': {'noncurrentDays': 7},
            },
          ],
        });
        expect(rules.single.id, 'generated-id');
      });

      test(
        'updateBucketLifecycle rejects a rule with an unknown status',
        () async {
          await expectLater(
            () => client.updateBucketLifecycle('test_bucket', [
              const LifecycleRule(
                status: LifecycleRuleStatus.unknown,
                noncurrentVersionExpiration: NoncurrentVersionExpiration(
                  noncurrentDays: 7,
                ),
              ),
            ]),
            throwsArgumentError,
          );
          expect(customHttpClient.requests, isEmpty);
        },
      );

      test('deleteBucketLifecycle deletes the policy', () async {
        customHttpClient.stub({'message': 'Successfully deleted'});

        await client.deleteBucketLifecycle('test_bucket');

        final request = customHttpClient.requests.single;
        expect(request.method, 'DELETE');
        expect(request.url.path, endsWith('/bucket/test_bucket/lifecycle'));
      });

      test('list sends the version options and parses the fields', () async {
        customHttpClient.stub({
          'hasNext': false,
          'folders': [],
          'objects': [versionedFileJson],
        });

        final result = await client
            .from('public')
            .list(
              options: const ListFilesOptions(
                noncurrentVersions: ListInclusion.include,
                deleteMarkers: ListInclusion.only,
                exactMatch: true,
              ),
            );

        final body = sentBody();
        expect(body['noncurrentVersions'], 'include');
        expect(body['deleteMarkers'], 'only');
        expect(body['exactMatch'], isTrue);
        final file = result.objects.single;
        expect(file.version, 'version-1');
        expect(file.archivedAt, DateTime.utc(2024, 5, 1, 10));
        expect(file.isDeleteMarker, isFalse);
        expect(file.isVersioned, isTrue);
      });

      test('list omits the version options by default', () async {
        customHttpClient.stub({'hasNext': false, 'objects': []});

        await client.from('public').list();

        expect(
          sentBody().keys,
          isNot(
            containsAll(['noncurrentVersions', 'deleteMarkers', 'exactMatch']),
          ),
        );
      });

      test('getMetadata requests a specific version', () async {
        customHttpClient.stub({
          'id': 'file-id',
          'version': 'version-1',
          'name': 'a.txt',
          'bucket_id': 'public',
          'created_at': '2024-01-01T00:00:00.000Z',
          'archived_at': '2024-05-01T10:00:00.000Z',
          'is_delete_marker': false,
          'is_versioned': true,
        });

        final file = await client
            .from('public')
            .getMetadata('a.txt', versionId: 'version-1');

        final request = customHttpClient.requests.single;
        expect(request.url.path, endsWith('/object/info/public/a.txt'));
        expect(request.url.queryParameters, {'versionId': 'version-1'});
        expect(file.version, 'version-1');
        expect(file.archivedAt, DateTime.utc(2024, 5, 1, 10));
        expect(file.isDeleteMarker, isFalse);
        expect(file.isVersioned, isTrue);
      });

      test('getMetadata sends no query by default', () async {
        customHttpClient.stub({
          'id': 'file-id',
          'version': 'version-1',
          'name': 'a.txt',
          'bucket_id': 'public',
          'created_at': '2024-01-01T00:00:00.000Z',
        });

        await client.from('public').getMetadata('a.txt');

        final url = customHttpClient.requests.single.url.toString();
        expect(url, endsWith('/object/info/public/a.txt'));
      });

      test('download requests a specific version', () async {
        customHttpClient.stub(Uint8List.fromList([1, 2, 3]));

        await client.from('public').download('a.txt', versionId: 'version-1');

        final request = customHttpClient.requests.single;
        expect(request.url.path, endsWith('/object/public/a.txt'));
        expect(request.url.queryParameters, {'versionId': 'version-1'});
      });

      test('downloadStream requests a specific version', () async {
        customHttpClient.stub(Uint8List.fromList([1, 2, 3]));

        final download = await client
            .from('public')
            .downloadStream('a.txt', versionId: 'version-1');
        await download.drain<void>();

        final request = customHttpClient.requests.single;
        expect(request.url.queryParameters, {'versionId': 'version-1'});
      });

      test('copy sends the source version', () async {
        customHttpClient.stub({'Key': 'public/b.txt'});

        await client
            .from('public')
            .copy('a.txt', 'b.txt', sourceVersionId: 'version-1');

        expect(sentBody()['sourceVersionId'], 'version-1');
      });

      test('move sends the source version', () async {
        customHttpClient.stub({'message': 'Successfully moved'});

        await client
            .from('public')
            .move('a.txt', 'a.txt', sourceVersionId: 'version-1');

        final body = sentBody();
        expect(body['sourceVersionId'], 'version-1');
        expect(body['sourceKey'], 'a.txt');
        expect(body['destinationKey'], 'a.txt');
      });

      test('uploadToSignedUrl returns the stored version', () async {
        customHttpClient.stub({'Key': 'public/a.txt', 'version': 'version-1'});

        final response = await client
            .from('public')
            .uploadBinaryToSignedUrl('a.txt', 'token', Uint8List.fromList([1]));

        expect(response.fullPath, 'public/a.txt');
        expect(response.versionId, 'version-1');
      });

      test('copy returns where the copy was stored', () async {
        customHttpClient.stub({
          'Id': 'copy-id',
          'Key': 'other/folder/b.txt',
          'version': 'version-2',
        });

        final response = await client
            .from('public')
            .copy('a.txt', '/folder//b.txt', destinationBucket: 'other');

        expect(response.id, 'copy-id');
        expect(response.path, 'folder/b.txt');
        expect(response.fullPath, 'other/folder/b.txt');
        expect(response.versionId, 'version-2');
      });

      test('copy omits the source version by default', () async {
        customHttpClient.stub({'Key': 'public/b.txt'});

        await client.from('public').copy('a.txt', 'b.txt');

        expect(sentBody(), isNot(contains('sourceVersionId')));
      });

      test('removeVersions deletes exact path and version pairs', () async {
        customHttpClient.stub([versionedFileJson]);

        final removed = await client.from('public').removeVersions([
          const FileVersion(path: '/folder//a.txt', versionId: 'version-1'),
        ]);

        final request = customHttpClient.requests.single;
        expect(request.method, 'DELETE');
        expect(request.url.path, endsWith('/object/public'));
        expect(request.jsonBody, {
          'prefixes': [
            {'path': 'folder/a.txt', 'versionId': 'version-1'},
          ],
        });
        expect(removed.single.version, 'version-1');
      });

      test('createSignedUrl sends the version in the body', () async {
        customHttpClient.stub({
          'signedURL': '/object/sign/public/a.txt?token=t',
        });

        final url = await client
            .from('public')
            .createSignedUrl('a.txt', 60, versionId: 'version-1');

        expect(sentBody()['versionId'], 'version-1');
        expect(url, endsWith('/object/sign/public/a.txt?token=t'));
      });

      test('getPublicUrl appends the version after the other options', () {
        final url = client
            .from('public')
            .getPublicUrl(
              'a.txt',
              download: DownloadBehavior.withOriginalName,
              cacheNonce: 'nonce',
              versionId: 'version-1',
            );

        expect(
          url,
          '$objectUrl/public/public/a.txt?download=&cacheNonce=nonce'
          '&versionId=version-1',
        );
      });
    });
  });

  group('Automatic retry', () {
    late MockSupabaseHttpClient httpClient;
    late SupabaseStorageClient retryingClient;

    setUp(() {
      httpClient = MockSupabaseHttpClient();
      retryingClient = SupabaseStorageClient(
        '$supabaseUrl/storage/v1',
        {'Authorization': 'Bearer $supabaseKey'},
        httpClient: httpClient,
      );
    });

    /// Declares a test whose retries wait no backoff.
    void retryTest(String description, Future<void> Function() body) =>
        test(description, () => runWithRetryJitter(0, body));

    retryTest('retries a download and counts the retries', () async {
      httpClient.stubStatuses([503, 502, 200], body: {});

      await retryingClient.from('public').download('a.txt');

      expect(
        httpClient.requests.map((request) => request.headers['X-Retry-Count']),
        [null, '1', '2'],
      );
    });

    retryTest('gives up after 3 attempts', () async {
      httpClient.stubStatuses([503], body: {'message': 'unavailable'});

      await expectLater(
        retryingClient.from('public').download('a.txt'),
        throwsA(
          isA<StorageApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            503,
          ),
        ),
      );
      expect(httpClient.requests, hasLength(3));
    });

    retryTest('retries every transient status', () async {
      const statuses = [408, 500, 502, 503, 504, 520, 521, 522, 523, 524, 530];
      for (final status in statuses) {
        httpClient.reset();
        httpClient.stubStatuses([status, 200], body: {});

        await retryingClient.from('public').download('a.txt');

        expect(httpClient.requests, hasLength(2), reason: '$status');
      }
    });

    retryTest('does not retry any other error status', () async {
      for (final status in [400, 401, 404, 409, 501]) {
        httpClient.reset();
        httpClient.stubStatuses([status, 200], body: {'message': 'error'});

        await expectLater(
          retryingClient.from('public').download('a.txt'),
          throwsA(isA<StorageApiException>()),
        );
        expect(httpClient.requests, hasLength(1), reason: '$status');
      }
    });

    retryTest('retries a read that gets no response', () async {
      httpClient
        ..stub(testBucketJson)
        ..stubError(ClientException('Offline'), times: 1);

      final bucket = await retryingClient.getBucket('test_bucket');

      expect(bucket.id, 'test_bucket');
      expect(httpClient.requests, hasLength(2));
    });

    retryTest('retries a listing, which is sent as a POST', () async {
      httpClient.stubStatuses([503, 200], body: {'objects': []});

      await retryingClient.from('public').list();

      expect(httpClient.requests, hasLength(2));
      expect(httpClient.requests.last.method, HttpMethod.post.value);
    });

    retryTest('retries a streamed download until its head arrives', () async {
      httpClient.stubStatuses([503, 200], body: {});

      final download = await retryingClient
          .from('public')
          .downloadStream('a.txt');
      await download.drain<void>();

      expect(httpClient.requests, hasLength(2));
    });

    retryTest('never retries a request that changes something', () async {
      final requests = <Future<void> Function(StorageFileApi api)>[
        (api) => api.createSignedUrl('a.txt', 60),
        (api) => api.move('a.txt', 'b.txt'),
        (api) => api.copy('a.txt', 'b.txt'),
        (api) => api.remove(['a.txt']),
      ];
      for (final request in requests) {
        httpClient.reset();
        httpClient.stubStatuses([503, 200], body: {});

        await expectLater(
          request(retryingClient.from('public')),
          throwsA(isA<StorageApiException>()),
        );
        expect(httpClient.requests, hasLength(1));
      }
    });

    retryTest('retries a 429 only when Retry-After says when', () async {
      httpClient.stubStatuses([429, 200], body: {'message': 'slow down'});

      await expectLater(
        retryingClient.from('public').download('a.txt'),
        throwsA(isA<StorageApiException>()),
      );
      expect(httpClient.requests, hasLength(1));

      httpClient.reset();
      httpClient.stubStatuses(
        [429, 200],
        body: {},
        headers: {'Retry-After': '1'},
      );
      final stopwatch = Stopwatch()..start();

      await retryingClient.from('public').download('a.txt');

      expect(httpClient.requests, hasLength(2));
      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(1000));
    });

    retryTest('does not retry when Retry-After asks for over 20 s', () async {
      httpClient.stubStatuses(
        [503, 200],
        body: {},
        headers: {'Retry-After': '21'},
      );

      await expectLater(
        retryingClient.from('public').download('a.txt'),
        throwsA(isA<StorageApiException>()),
      );
      expect(httpClient.requests, hasLength(1));
    });

    test('the n-th retry waits up to 500 ms times 2^(n - 1)', () async {
      httpClient.stubStatuses([503, 503, 200], body: {});
      final stopwatch = Stopwatch()..start();

      await runWithRetryJitter(
        0.2,
        () => retryingClient.from('public').download('a.txt'),
      );

      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(300));
      expect(httpClient.requests, hasLength(3));
    });

    test('an abort during the delay before a retry ends the request', () async {
      httpClient.stubStatuses([503, 200], body: {});

      await expectLater(
        runWithRetryJitter(
          1,
          () => retryingClient
              .from('public')
              .download(
                'a.txt',
                abortSignal: Future.delayed(const Duration(milliseconds: 50)),
              ),
        ),
        throwsA(isA<RequestAbortedException>()),
      );
      expect(httpClient.requests, hasLength(1));
    });

    retryTest('autoRetry: false sends every request once', () async {
      httpClient.stubStatuses([503, 200], body: {});
      final nonRetryingClient = SupabaseStorageClient(
        '$supabaseUrl/storage/v1',
        {'Authorization': 'Bearer $supabaseKey'},
        httpClient: httpClient,
        autoRetry: false,
      );

      await expectLater(
        nonRetryingClient.from('public').download('a.txt'),
        throwsA(isA<StorageApiException>()),
      );
      expect(httpClient.requests, hasLength(1));
    });

    retryTest(
      'a read that gets no response throws a StorageTransportException',
      () {
        httpClient.stubError(ClientException('Offline'));

        return expectLater(
          retryingClient.from('public').list(),
          throwsA(
            isA<StorageTransportException>()
                .having((error) => error.cause, 'cause', isA<ClientException>())
                .having(
                  (error) => error,
                  'type',
                  isA<SupabaseTransportException>(),
                )
                .having(
                  (error) => error,
                  'type',
                  isNot(isA<SupabaseApiException>()),
                ),
          ),
        );
      },
    );

    test('an error response carries its headers and body', () {
      httpClient.stub(
        {'message': 'Object not found', 'code': 'NoSuchKey'},
        statusCode: 404,
        headers: {'sb-request-id': 'request-1'},
      );

      return expectLater(
        retryingClient.from('public').list(),
        throwsA(
          isA<StorageApiException>()
              .having((error) => error.errorCode, 'errorCode', 'NoSuchKey')
              .having((error) => error.requestId, 'requestId', 'request-1')
              .having(
                (error) => error.headers['sb-request-id'],
                'request id header',
                'request-1',
              )
              .having(
                (error) => error.body,
                'body',
                '{"message":"Object not found","code":"NoSuchKey"}',
              ),
        ),
      );
    });
  });

  group('Client with custom http client', () {
    setUp(() {
      client = SupabaseStorageClient(
        '$supabaseUrl/storage/v1',
        {
          'Authorization': 'Bearer $supabaseKey',
        },
        httpClient: FailingHttpClient(),
      );
    });
    test('should list buckets', () async {
      await expectLater(
        client.listBuckets(),
        throwsA(
          isA<StorageApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            420,
          ),
        ),
      );
    });
  });

  group('header', () {
    test('X-Client-Info header is set', () {
      client = SupabaseStorageClient(
        '$supabaseUrl/storage/v1',
        {
          'Authorization': 'Bearer $supabaseKey',
        },
      );

      expect(client.headers['X-Client-Info']!.split('/').first, 'storage-dart');
    });

    test('X-Client-Info header can be overridden', () {
      client = SupabaseStorageClient('$supabaseUrl/storage/v1', {
        'Authorization': 'Bearer $supabaseKey',
        'X-Client-Info': 'supabase-dart/0.0.0',
      });

      expect(client.headers['X-Client-Info'], 'supabase-dart/0.0.0');
    });

    test('headers cannot be mutated in place', () {
      client = SupabaseStorageClient('$supabaseUrl/storage/v1', {
        'Authorization': 'Bearer $supabaseKey',
      });

      expect(
        () => client.headers['x-custom-header'] = 'value',
        throwsUnsupportedError,
      );
      expect(
        () => client.from('bucket').headers['x-custom-header'] = 'value',
        throwsUnsupportedError,
      );
    });
  });

  group('accessToken', () {
    setUp(() {
      customHttpClient.stub([testBucketJson]);
    });

    test('is resolved before every request', () async {
      var calls = 0;
      final storage = SupabaseStorageClient(
        '$supabaseUrl/storage/v1',
        {},
        httpClient: customHttpClient,
        accessToken: () async => 'token-${calls++}',
      );

      await storage.listBuckets();
      await storage.listBuckets();

      expect(
        customHttpClient.requests
            .map((request) => request.headers['Authorization'])
            .toList(),
        ['Bearer token-0', 'Bearer token-1'],
      );
    });

    test('setHeader wins over the resolved token', () async {
      final storage = SupabaseStorageClient(
        '$supabaseUrl/storage/v1',
        {},
        httpClient: customHttpClient,
        accessToken: () async => 'resolved',
      );

      storage.setHeader('Authorization', 'Bearer pinned');
      await storage.listBuckets();

      expect(
        customHttpClient.requests.last.headers['Authorization'],
        'Bearer pinned',
      );
    });

    test('that throws fails before sending and is not retried', () async {
      final error = Exception('refresh failed');
      var calls = 0;
      final storage = SupabaseStorageClient(
        '$supabaseUrl/storage/v1',
        {},
        httpClient: customHttpClient,
        accessToken: () async {
          calls++;
          throw error;
        },
      );

      await expectLater(
        storage.from('bucket').uploadBinary('a.txt', Uint8List(1)),
        throwsA(
          isA<AccessTokenException>().having(
            (exception) => exception.cause,
            'cause',
            same(error),
          ),
        ),
      );
      expect(calls, 1);
      expect(customHttpClient.requests, isEmpty);
    });

    test('together with an Authorization header asserts', () {
      expect(
        () => SupabaseStorageClient(
          '$supabaseUrl/storage/v1',
          {'Authorization': 'Bearer static'},
          accessToken: () async => 'resolved',
        ),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('URL Construction', () {
    group('default behavior (useNewHostname: false)', () {
      test('should NOT transform legacy prod host by default', () {
        const inputUrl = 'https://blah.supabase.co/storage/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        });
        expect(client.url, inputUrl);
      });

      test('should NOT transform legacy staging host by default', () {
        const inputUrl = 'https://blah.supabase.red/storage/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        });
        expect(client.url, inputUrl);
      });

      test('should NOT transform legacy supabase.in host by default', () {
        const inputUrl = 'https://blah.supabase.in/storage/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        });
        expect(client.url, inputUrl);
      });

      test('should accept new host without modification', () {
        const inputUrl = 'https://blah.storage.supabase.co/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        });
        expect(client.url, inputUrl);
      });

      test('should not modify non-platform hosts', () {
        const inputUrl = 'https://blah.supabase.co.example.com/storage/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        });
        expect(client.url, inputUrl);
      });

      test('should support local host with port without modification', () {
        const inputUrl = 'http://localhost:1234/storage/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        });
        expect(client.url, inputUrl);
      });
    });

    group('opt-in behavior (useNewHostname: true)', () {
      test('should update legacy prod host to new host', () {
        const inputUrl = 'https://blah.supabase.co/storage/v1';
        const expectedUrl = 'https://blah.storage.supabase.co/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        }, useNewHostname: true);
        expect(client.url, expectedUrl);
      });

      test('should update legacy staging host to new host', () {
        const inputUrl = 'https://blah.supabase.red/storage/v1';
        const expectedUrl = 'https://blah.storage.supabase.red/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        }, useNewHostname: true);
        expect(client.url, expectedUrl);
      });

      test('should accept new host without modification', () {
        const inputUrl = 'https://blah.storage.supabase.co/v1';
        const expectedUrl = 'https://blah.storage.supabase.co/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        }, useNewHostname: true);
        expect(client.url, expectedUrl);
      });

      test('should not modify non-platform hosts', () {
        const inputUrl = 'https://blah.supabase.co.example.com/storage/v1';
        const expectedUrl = 'https://blah.supabase.co.example.com/storage/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        }, useNewHostname: true);
        expect(client.url, expectedUrl);
      });

      test('should not modify a host merely ending in the apex domain', () {
        const inputUrl = 'https://mysupabase.co/storage/v1';
        const expectedUrl = 'https://mysupabase.co/storage/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        }, useNewHostname: true);
        expect(client.url, expectedUrl);
      });

      test('should not modify the bare apex domain', () {
        const inputUrl = 'https://supabase.co/storage/v1';
        const expectedUrl = 'https://supabase.co/storage/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        }, useNewHostname: true);
        expect(client.url, expectedUrl);
      });

      test('should support local host with port without modification', () {
        const inputUrl = 'http://localhost:1234/storage/v1';
        const expectedUrl = 'http://localhost:1234/storage/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        }, useNewHostname: true);
        expect(client.url, expectedUrl);
      });

      test('should update legacy supabase.in host to new host', () {
        const inputUrl = 'https://blah.supabase.in/storage/v1';
        const expectedUrl = 'https://blah.storage.supabase.in/v1';
        client = SupabaseStorageClient(inputUrl, {
          'Authorization': 'Bearer $supabaseKey',
        }, useNewHostname: true);
        expect(client.url, expectedUrl);
      });
    });
  });

  group('analyticsCatalog', () {
    late MockSupabaseHttpClient httpClient;

    setUp(() {
      httpClient = MockSupabaseHttpClient();
    });

    test(
      'sends to the iceberg endpoint with the client headers, token and '
      'access delegation',
      () async {
        httpClient
          ..stub({
            'metadata': {
              'format-version': 2,
              'table-uuid': 'uuid-1',
              'location': 's3://bucket/events',
              'schemas': [
                {'type': 'struct', 'schema-id': 0, 'fields': []},
              ],
              'current-schema-id': 0,
            },
          })
          ..stub({
            'defaults': {},
            'overrides': {'prefix': 'warehouse-prefix'},
          }, path: '/storage/v1/iceberg/v1/config');
        final storage = SupabaseStorageClient(
          'http://localhost/storage/v1',
          {'apikey': 'key'},
          httpClient: httpClient,
          accessToken: () async => 'token',
        );

        await storage
            .analyticsCatalog(
              'warehouse',
              accessDelegation: [AccessDelegation.vendedCredentials],
            )
            .loadTable(
              const TableIdentifier(namespace: ['analytics'], name: 'events'),
            );

        final [config, load] = httpClient.requests;
        expect(config.url.path, '/storage/v1/iceberg/v1/config');
        expect(config.url.queryParameters['warehouse'], 'warehouse');
        expect(
          load.url.path,
          '/storage/v1/iceberg/v1/warehouse-prefix/namespaces/analytics/'
          'tables/events',
        );
        for (final request in httpClient.requests) {
          expect(request.headers['apikey'], 'key');
          expect(request.headers['authorization'], 'Bearer token');
          expect(request.headers['x-client-info'], startsWith('storage-dart/'));
        }
        expect(
          load.headers['x-iceberg-access-delegation'],
          'vended-credentials',
        );
      },
    );

    test('applies the request timeout of the storage client', () async {
      httpClient.stubStall();

      await expectLater(
        SupabaseStorageClient(
          '$supabaseUrl/storage/v1',
          {'Authorization': 'Bearer $supabaseKey'},
          httpClient: httpClient,
          requestTimeout: const Duration(milliseconds: 50),
        ).analyticsCatalog('warehouse').listNamespaces(),
        throwsA(
          isA<IcebergNetworkException>().having(
            (error) => error.cause,
            'cause',
            isA<TimeoutException>(),
          ),
        ),
      );
    });
  });
}
