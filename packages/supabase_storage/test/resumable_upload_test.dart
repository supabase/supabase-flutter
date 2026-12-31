import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart';
import 'package:supabase_common/supabase_common.dart' show TraceScope;
import 'package:supabase_storage/supabase_storage.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

const storageUrl = 'http://localhost/storage/v1';
const uploadUrl = '$storageUrl/upload/resumable/upload-1';
final uploadUrlPath = Uri.parse(uploadUrl).path;

/// A tus server holding one upload, answering the way storage does.
class FakeTusServer {
  FakeTusServer(this.httpClient) {
    httpClient
      ..stubHandler(
        _create,
        method: HttpMethod.post,
        path: '/upload/resumable',
      )
      ..stubHandler(
        _create,
        method: HttpMethod.post,
        path: '/upload/resumable/sign',
      )
      ..stubHandler(_head, method: HttpMethod.head, path: uploadUrlPath)
      ..stubHandler(
        _append,
        method: HttpMethod.patch,
        path: uploadUrlPath,
      )
      ..stubHandler(
        (_) {
          length = null;
          return Response('', 204);
        },
        method: HttpMethod.delete,
        path: uploadUrlPath,
      );
  }

  final MockSupabaseHttpClient httpClient;
  final traceScopes = <TraceScope?>[];
  int? length;
  String location = uploadUrl;
  final received = BytesBuilder();

  Response _create(RecordedRequest request) {
    traceScopes.add(TraceScope.current);
    length = int.parse(request.headers['upload-length']!);
    received.clear();
    if (length == 0) {
      return Response(
        '',
        201,
        headers: {'tus-complete': '1', ..._completeHeaders},
      );
    }
    return Response('', 201, headers: {'location': location});
  }

  Response _head(RecordedRequest request) {
    traceScopes.add(TraceScope.current);
    final length = this.length;
    if (length == null) return Response('Not Found', 404);
    return Response(
      '',
      200,
      headers: {
        'upload-offset': '${received.length}',
        'upload-length': '$length',
        if (received.length == length) ..._completeHeaders,
      },
    );
  }

  Response _append(RecordedRequest request) {
    traceScopes.add(TraceScope.current);
    final length = this.length;
    if (length == null) return Response('Not Found', 404);
    if (request.headers['upload-offset'] != '${received.length}') {
      return Response('Upload-Offset conflict', 409);
    }
    received.add(request.bodyBytes);
    return Response(
      '',
      204,
      headers: {
        'upload-offset': '${received.length}',
        if (received.length == length) ...{
          'tus-complete': '1',
          ..._completeHeaders,
        },
      },
    );
  }

  static const _completeHeaders = {
    'supabase-object-id': 'object-1',
    'supabase-object-version-id': 'version-1',
  };
}

Map<String, String> decodeUploadMetadata(String header) => {
  for (final pair in header.split(','))
    pair.split(' ').first: utf8.decode(base64.decode(pair.split(' ').last)),
};

void main() {
  final data = Uint8List.fromList(List.generate(10, (index) => index));
  late MockSupabaseHttpClient httpClient;
  late FakeTusServer server;
  late MemoryResumableUploadStorage recordStorage;
  late SupabaseStorageClient storage;

  SupabaseStorageClient createClient() => SupabaseStorageClient(
    storageUrl,
    {'Authorization': 'Bearer token', 'apikey': 'key'},
    httpClient: httpClient,
    resumableUploadOptions: ResumableUploadOptions(
      chunkSize: 4,
      retryDelays: const [Duration.zero, Duration.zero],
      storage: recordStorage,
    ),
  );

  List<RecordedRequest> patches() =>
      httpClient.requestsTo(uploadUrlPath, method: HttpMethod.patch);

  List<RecordedRequest> heads() =>
      httpClient.requestsTo(uploadUrlPath, method: HttpMethod.head);

  setUp(() {
    httpClient = MockSupabaseHttpClient();
    server = FakeTusServer(httpClient);
    recordStorage = MemoryResumableUploadStorage();
    storage = createClient();
  });

  test('creates the upload and sends it in chunks', () async {
    final upload = storage
        .from('videos')
        .resumableUploadBinary(
          '/folder//clip.mp4',
          data,
          fileOptions: const FileOptions(
            cacheControl: '60',
            metadata: {'owner': 'test'},
          ),
        );
    final progress = upload.progress.toList();

    final response = await upload.done;

    expect(response.id, 'object-1');
    expect(response.versionId, 'version-1');
    expect(response.path, 'folder/clip.mp4');
    expect(response.fullPath, 'videos/folder/clip.mp4');
    expect(upload.status, ResumableUploadStatus.completed);
    expect(server.received.toBytes(), data);

    final create = httpClient
        .requestsTo('/upload/resumable', method: HttpMethod.post)
        .single;
    expect(create.headers['tus-resumable'], '1.0.0');
    expect(create.headers['upload-length'], '10');
    expect(create.headers['x-upsert'], 'false');
    expect(create.headers['authorization'], 'Bearer token');
    expect(create.headers['apikey'], 'key');
    expect(decodeUploadMetadata(create.headers['upload-metadata']!), {
      'bucketName': 'videos',
      'objectName': 'folder/clip.mp4',
      'contentType': 'video/mp4',
      'cacheControl': '60',
      'metadata': '{"owner":"test"}',
    });

    expect(patches().map((request) => request.headers['upload-offset']), [
      '0',
      '4',
      '8',
    ]);
    for (final patch in patches()) {
      expect(
        patch.headers['content-type'],
        'application/offset+octet-stream',
      );
      expect(patch.headers['x-upsert'], 'false');
      expect(patch.headers['authorization'], 'Bearer token');
    }

    expect(
      (await progress).last,
      const ResumableUploadProgress(
        status: ResumableUploadStatus.completed,
        bytesUploaded: 10,
        totalBytes: 10,
      ),
    );
    expect(await storage.resumableUploads(), isEmpty);
  });

  for (final (cacheControl, sent) in [
    ('60', '60'),
    ('max-age=60', '60'),
    ('Max-Age=60', '60'),
    ('no-store', 'no-store'),
  ]) {
    test('sends a cacheControl of $cacheControl as $sent', () async {
      await storage
          .from('docs')
          .resumableUploadBinary(
            'notes.txt',
            data,
            fileOptions: FileOptions(cacheControl: cacheControl),
          )
          .done;

      final create = httpClient
          .requestsTo('/upload/resumable', method: HttpMethod.post)
          .single;
      expect(
        decodeUploadMetadata(
          create.headers['upload-metadata']!,
        )['cacheControl'],
        sent,
      );
    });
  }

  test('streams a file from disk', () async {
    final directory = Directory.systemTemp.createTempSync('resumable_upload');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/notes.txt')..writeAsBytesSync(data);

    final upload = storage.from('docs').resumableUpload('notes.txt', file);
    await upload.done;

    expect(server.received.toBytes(), data);
    final create = httpClient
        .requestsTo('/upload/resumable', method: HttpMethod.post)
        .single;
    expect(
      decodeUploadMetadata(create.headers['upload-metadata']!)['contentType'],
      'text/plain',
    );
  });

  test(
    'guesses the content type from the object path for a file without '
    'an extension',
    () async {
      final directory = Directory.systemTemp.createTempSync(
        'resumable_upload',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/upload-1234')
        ..writeAsBytesSync(data);

      await storage.from('docs').resumableUpload('avatar.png', file).done;

      final create = httpClient
          .requestsTo('/upload/resumable', method: HttpMethod.post)
          .single;
      expect(
        decodeUploadMetadata(
          create.headers['upload-metadata']!,
        )['contentType'],
        'image/png',
      );
    },
  );

  test('records the upload before the first chunk is sent', () async {
    httpClient.stubStall(method: HttpMethod.patch, times: 1);

    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    await upload.progress.first;
    await pumpEventQueue();

    final records = await storage.resumableUploads();
    expect(records.single.id, upload.id);
    expect(records.single.bucketId, 'videos');
    expect(records.single.path, 'clip.mp4');
    expect(records.single.totalBytes, 10);
    await upload.cancel();
  });

  test('finishes an empty file with the creation request', () async {
    final response = await storage
        .from('videos')
        .resumableUploadBinary('empty.txt', Uint8List(0))
        .done;

    expect(response.id, 'object-1');
    expect(patches(), isEmpty);
    expect(await storage.resumableUploads(), isEmpty);
  });

  test(
    'pauses the chunk in flight and resumes from the server offset',
    () async {
      httpClient.stubStall(method: HttpMethod.patch, times: 1);
      final upload = storage
          .from('videos')
          .resumableUploadBinary('clip.mp4', data);
      await upload.progress.first;
      await pumpEventQueue();

      upload.pause();
      expect(upload.status, ResumableUploadStatus.paused);
      await pumpEventQueue();
      expect(heads(), isEmpty);

      upload.resume();
      await upload.done;

      expect(heads(), hasLength(1));
      expect(server.received.toBytes(), data);
    },
  );

  test('reads the offset again after a conflict', () async {
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    httpClient.stubHandler(
      (_) {
        server.received.add(data.sublist(0, 4));
        return Response('Upload-Offset conflict', 409);
      },
      method: HttpMethod.patch,
      times: 1,
    );

    await upload.done;

    expect(heads(), hasLength(1));
    expect(server.received.toBytes(), data);
  });

  test('retries a chunk that failed on the network', () async {
    httpClient.stubError(
      ClientException('Offline'),
      method: HttpMethod.patch,
      times: 2,
    );

    await storage.from('videos').resumableUploadBinary('clip.mp4', data).done;

    expect(heads(), hasLength(2));
    expect(server.received.toBytes(), data);
  });

  test('retries a chunk the server answered with a 5xx', () async {
    httpClient.stubHandler(
      (_) => Response('Service Unavailable', 503),
      method: HttpMethod.patch,
      times: 1,
    );

    await storage.from('videos').resumableUploadBinary('clip.mp4', data).done;

    expect(server.received.toBytes(), data);
  });

  test('waits for the server to commit when the last answer is lost', () async {
    httpClient
      ..stubHandler(
        (request) {
          server.received.add(request.bodyBytes);
          throw ClientException('Connection closed');
        },
        method: HttpMethod.patch,
        times: 1,
      )
      ..stubText(
        'The resource is locked',
        statusCode: 423,
        method: HttpMethod.head,
        times: 1,
      );

    final response = await storage
        .from('videos')
        .resumableUploadBinary('note.txt', data.sublist(0, 4))
        .done;

    expect(response.id, 'object-1');
    expect(patches(), hasLength(1));
    expect(heads(), hasLength(2));
    expect(await storage.resumableUploads(), isEmpty);
  });

  test('retries a chunk the server answered as locked', () async {
    httpClient.stubText(
      'The resource is locked',
      statusCode: 423,
      method: HttpMethod.patch,
      times: 1,
    );

    await storage.from('videos').resumableUploadBinary('clip.mp4', data).done;

    expect(heads(), hasLength(1));
    expect(server.received.toBytes(), data);
  });

  test('retries a creation the server answered as locked', () async {
    httpClient.stubText(
      'The resource is locked',
      statusCode: 423,
      method: HttpMethod.post,
      times: 1,
    );

    await storage.from('videos').resumableUploadBinary('clip.mp4', data).done;

    expect(
      httpClient.requestsTo('/upload/resumable', method: HttpMethod.post),
      hasLength(2),
    );
    expect(server.received.toBytes(), data);
  });

  test('keeps the record when the upload stays locked', () async {
    httpClient
      ..stubError(
        ClientException('Offline'),
        method: HttpMethod.patch,
        times: 1,
      )
      ..stubText(
        'The resource is locked',
        statusCode: 423,
        method: HttpMethod.head,
        times: 2,
      );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);

    await expectLater(
      upload.done,
      throwsA(
        isA<StorageApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          423,
        ),
      ),
    );
    expect(heads(), hasLength(2));
    expect(await storage.resumableUploads(), hasLength(1));

    upload.resume();
    await upload.done;

    expect(server.received.toBytes(), data);
  });

  test('sends the retries of a request in one trace scope', () async {
    Response unavailable(RecordedRequest _) {
      server.traceScopes.add(TraceScope.current);
      return Response('Service Unavailable', 503);
    }

    httpClient
      ..stubHandler(unavailable, method: HttpMethod.post, times: 1)
      ..stubHandler(unavailable, method: HttpMethod.patch, times: 1);

    await storage.from('videos').resumableUploadBinary('clip.mp4', data).done;

    final [
      failedCreate,
      create,
      failedChunk,
      resync,
      retriedChunk,
      secondChunk,
      thirdChunk,
    ] = server.traceScopes;
    expect(failedCreate, isNotNull);
    expect(create, same(failedCreate));
    expect(failedChunk, isNot(same(create)));
    expect(resync, same(failedChunk));
    expect(retriedChunk, same(failedChunk));
    expect(secondChunk, isNot(same(retriedChunk)));
    expect(thirdChunk, isNot(same(secondChunk)));
  });

  test(
    'sends the first chunk after a retried resync in a scope of its own',
    () async {
      httpClient.stubError(
        ClientException('Offline'),
        method: HttpMethod.patch,
        times: 3,
      );
      final upload = storage
          .from('videos')
          .resumableUploadBinary('clip.mp4', data);
      await expectLater(
        upload.done,
        throwsA(isA<StorageTransportException>()),
      );
      server.traceScopes.clear();
      httpClient.stubHandler(
        (_) {
          server.traceScopes.add(TraceScope.current);
          return Response('Service Unavailable', 503);
        },
        method: HttpMethod.head,
        times: 1,
      );

      await (await storage.resumeUploadBinary(upload.id, data)).done;

      final [failedResync, resync, firstChunk, ...] = server.traceScopes;
      expect(failedResync, isNotNull);
      expect(resync, same(failedResync));
      expect(firstChunk, isNot(same(resync)));
    },
  );

  test('keeps the record once the retries run out, to resume later', () async {
    httpClient.stubError(
      ClientException('Offline'),
      method: HttpMethod.patch,
      times: 3,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);

    await expectLater(
      upload.done,
      throwsA(isA<StorageTransportException>()),
    );
    expect(upload.status, ResumableUploadStatus.failed);
    expect(await storage.resumableUploads(), hasLength(1));

    upload.resume();
    await upload.done;

    expect(upload.status, ResumableUploadStatus.completed);
    expect(server.received.toBytes(), data);
  });

  test('resumes a failed upload through the same handle', () async {
    httpClient.stubError(
      ClientException('Offline'),
      method: HttpMethod.patch,
      times: 3,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    await expectLater(
      upload.done,
      throwsA(isA<StorageTransportException>()),
    );

    final resumed = await storage.resumeUploadBinary(upload.id, data);
    await resumed.done;

    expect(resumed, same(upload));
    expect(upload.status, ResumableUploadStatus.completed);
    expect(server.received.toBytes(), data);
  });

  test('fails without a record when the server refuses a chunk', () async {
    httpClient.stubText(
      'Forbidden',
      statusCode: 403,
      method: HttpMethod.patch,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);

    await expectLater(
      upload.done,
      throwsA(
        isA<StorageApiException>()
            .having((error) => error.statusCode, 'statusCode', 403)
            .having((error) => error.message, 'message', 'Forbidden'),
      ),
    );
    expect(await storage.resumableUploads(), isEmpty);
  });

  test('reports only the confirmed bytes once a chunk failed', () async {
    httpClient.stubText(
      'Service Unavailable',
      statusCode: 503,
      method: HttpMethod.patch,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    final progress = <ResumableUploadProgress>[];
    upload.progress.listen(progress.add);

    await expectLater(upload.done, throwsA(isA<StorageApiException>()));

    expect(progress.map((event) => event.bytesUploaded), contains(4));
    expect(
      progress.last,
      const ResumableUploadProgress(
        status: ResumableUploadStatus.failed,
        bytesUploaded: 0,
        totalBytes: 10,
      ),
    );
  });

  test('starts over when the upload expired', () async {
    httpClient.stubHandler(
      (request) {
        server.received.add(request.bodyBytes);
        server.length = null;
        return Response('Not Found', 404);
      },
      method: HttpMethod.patch,
      times: 1,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    final progress = upload.progress.toList();

    await upload.done;

    expect(
      httpClient.requestsTo('/upload/resumable', method: HttpMethod.post),
      hasLength(2),
    );
    expect(server.received.toBytes(), data);
    expect(
      (await progress).map((event) => event.bytesUploaded),
      containsAllInOrder([4, 0, 10]),
    );
  });

  test(
    'fails when the upload is gone again right after starting over',
    () async {
      httpClient.stubText(
        'Not Found',
        statusCode: 404,
        method: HttpMethod.patch,
      );
      final upload = storage
          .from('videos')
          .resumableUploadBinary('clip.mp4', data);

      await expectLater(
        upload.done,
        throwsA(
          isA<StorageApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            404,
          ),
        ),
      );
      expect(
        httpClient.requestsTo(
          '/upload/resumable',
          method: HttpMethod.post,
        ),
        hasLength(2),
      );
      expect(await storage.resumableUploads(), isEmpty);
    },
  );

  test('fails when the last chunk loses the upload every time', () async {
    var lastChunks = 0;
    httpClient.stubHandler(
      (request) {
        if (request.headers['upload-offset'] != '8') {
          return server._append(request);
        }
        server.length = null;
        // The client error ends the test when the upload never stops.
        return ++lastChunks > 5
            ? Response('Bad Request', 400)
            : Response('Internal Server Error', 500);
      },
      method: HttpMethod.patch,
      path: uploadUrlPath,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);

    await expectLater(
      upload.done,
      throwsA(
        isA<StorageApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          404,
        ),
      ),
    );
    expect(upload.status, ResumableUploadStatus.failed);
    expect(
      httpClient.requestsTo('/upload/resumable', method: HttpMethod.post),
      hasLength(2),
    );
    expect(lastChunks, 2);
    expect(await storage.resumableUploads(), isEmpty);
  });

  test('starts over again when the upload got further', () async {
    final expiresAt = ['4', '8'];
    httpClient.stubHandler(
      (request) {
        if (expiresAt.isNotEmpty &&
            request.headers['upload-offset'] == expiresAt.first) {
          expiresAt.removeAt(0);
          server.length = null;
        }
        return server._append(request);
      },
      method: HttpMethod.patch,
      path: uploadUrlPath,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);

    await upload.done;

    expect(
      httpClient.requestsTo('/upload/resumable', method: HttpMethod.post),
      hasLength(3),
    );
    expect(server.received.toBytes(), data);
  });

  test('fails when the upload is gone again before it got further', () async {
    final expiresAt = ['8', '4'];
    httpClient.stubHandler(
      (request) {
        if (expiresAt.isNotEmpty &&
            request.headers['upload-offset'] == expiresAt.first) {
          expiresAt.removeAt(0);
          server.length = null;
        }
        return server._append(request);
      },
      method: HttpMethod.patch,
      path: uploadUrlPath,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);

    await expectLater(
      upload.done,
      throwsA(
        isA<StorageApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          404,
        ),
      ),
    );
    expect(
      httpClient.requestsTo('/upload/resumable', method: HttpMethod.post),
      hasLength(2),
    );
  });

  test('counts the bytes that only a resync confirmed as further', () async {
    final answers = [
      server._append,
      (RecordedRequest request) {
        server.length = null;
        return server._append(request);
      },
      server._append,
      (RecordedRequest request) {
        server._append(request);
        return Response('Bad Gateway', 502);
      },
      (RecordedRequest request) {
        server.length = null;
        return server._append(request);
      },
    ];
    httpClient.stubHandler(
      (request) => answers.isEmpty
          ? server._append(request)
          : answers.removeAt(0)(request),
      method: HttpMethod.patch,
      path: uploadUrlPath,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);

    await upload.done;

    expect(
      httpClient.requestsTo('/upload/resumable', method: HttpMethod.post),
      hasLength(3),
    );
    expect(server.received.toBytes(), data);
  });

  test('surfaces an existing object like a single-request upload', () async {
    httpClient.stubText(
      'The resource already exists',
      statusCode: 409,
      method: HttpMethod.post,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);

    await expectLater(
      upload.done,
      throwsA(
        isA<StorageApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          409,
        ),
      ),
    );
    expect(await storage.resumableUploads(), isEmpty);
  });

  test('carries the single request error codes on the creation', () async {
    for (final (statusCode, message, errorCode) in [
      (409, 'The resource already exists', 'KeyAlreadyExists'),
      (413, 'Maximum size exceeded', 'EntityTooLarge'),
    ]) {
      httpClient.stubText(
        message,
        statusCode: statusCode,
        method: HttpMethod.post,
        times: 1,
      );
      final upload = storage
          .from('videos')
          .resumableUploadBinary('clip$statusCode.mp4', data);

      await expectLater(
        upload.done,
        throwsA(
          isA<StorageApiException>()
              .having((error) => error.statusCode, 'statusCode', statusCode)
              .having((error) => error.errorCode, 'errorCode', errorCode),
        ),
      );
    }
  });

  group('carries the trace id of the request', () {
    const traceId = '4bf92f3577b34da6a3ce929d0e0e4736';

    Future<void> uploadWithTrace() => SupabaseStorageClient(
      storageUrl,
      {'traceparent': '00-$traceId-00f067aa0ba902b7-00'},
      httpClient: httpClient,
    ).from('videos').resumableUploadBinary('clip.mp4', data).done;

    test('on a plain text error', () async {
      httpClient.stubText(
        'Maximum size exceeded',
        statusCode: 413,
        method: HttpMethod.post,
        times: 1,
      );

      await expectLater(
        uploadWithTrace(),
        throwsA(
          isA<StorageApiException>()
              .having((error) => error.errorCode, 'errorCode', 'EntityTooLarge')
              .having((error) => error.traceId, 'traceId', traceId),
        ),
      );
    });

    test('on a response the client cannot use', () async {
      httpClient.stub(null, method: HttpMethod.post, statusCode: 201, times: 1);

      await expectLater(
        uploadWithTrace(),
        throwsA(
          isA<StorageException>().having(
            (error) => error.traceId,
            'traceId',
            traceId,
          ),
        ),
      );
    });
  });

  test(
    'fails with a duplicate when the final chunk finds the object',
    () async {
      httpClient.stubText(
        'The resource already exists',
        statusCode: 409,
        method: HttpMethod.patch,
      );
      final upload = storage
          .from('videos')
          .resumableUploadBinary('clip.mp4', data);

      await expectLater(
        upload.done,
        throwsA(
          isA<StorageApiException>()
              .having((error) => error.statusCode, 'statusCode', 409)
              .having(
                (error) => error.errorCode,
                'errorCode',
                'KeyAlreadyExists',
              ),
        ),
      );
      expect(
        httpClient.requestsTo(uploadUrlPath, method: HttpMethod.patch),
        hasLength(1),
      );
      expect(await storage.resumableUploads(), isEmpty);
    },
  );

  test('fails at once on a duplicate the server reports in JSON', () async {
    for (final (index, envelope) in [
      {
        'statusCode': '409',
        'code': 'KeyAlreadyExists',
        'error': 'Duplicate',
        'message': 'The resource already exists',
      },
      {
        'statusCode': '409',
        'error': 'Duplicate',
        'message': 'The resource already exists',
      },
    ].indexed) {
      httpClient.stub(
        envelope,
        statusCode: 409,
        method: HttpMethod.patch,
        times: 1,
      );
      final patchesBefore = httpClient
          .requestsTo(uploadUrlPath, method: HttpMethod.patch)
          .length;
      final upload = storage
          .from('videos')
          .resumableUploadBinary('clip$index.mp4', data);

      await expectLater(
        upload.done,
        throwsA(
          isA<StorageApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            409,
          ),
        ),
      );
      expect(
        httpClient.requestsTo(uploadUrlPath, method: HttpMethod.patch),
        hasLength(patchesBefore + 1),
      );
      expect(await storage.resumableUploads(), isEmpty);
    }
  });

  test('requires Tus-Complete to complete the upload', () async {
    httpClient.stubHandler(
      (request) => Response(
        '',
        204,
        headers: {
          'upload-offset': '10',
          'supabase-object-id': 'object-1',
        },
      ),
      method: HttpMethod.patch,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);

    await expectLater(upload.done, throwsA(isA<StorageException>()));
    expect(upload.status, ResumableUploadStatus.failed);
  });

  test('sends upsert on the creation and every chunk', () async {
    await storage
        .from('videos')
        .resumableUploadBinary(
          'clip.mp4',
          data,
          fileOptions: const FileOptions(upsert: true),
        )
        .done;

    expect(
      httpClient
          .requestsTo('/upload/resumable', method: HttpMethod.post)
          .single
          .headers['x-upsert'],
      'true',
    );
    expect(
      patches().map((request) => request.headers['x-upsert']),
      everyElement('true'),
    );
  });

  test('cancels the upload on the server and forgets it', () async {
    httpClient.stubStall(method: HttpMethod.patch, times: 1);
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    final progress = upload.progress.toList();
    await upload.progress.first;
    await pumpEventQueue();

    await upload.cancel();

    expect(upload.status, ResumableUploadStatus.cancelled);
    await expectLater(
      upload.done,
      throwsA(
        isA<ResumableUploadCancelledException>().having(
          (error) => error.uploadId,
          'uploadId',
          upload.id,
        ),
      ),
    );
    expect(
      httpClient.requestsTo(uploadUrlPath, method: HttpMethod.delete),
      hasLength(1),
    );
    expect(await storage.resumableUploads(), isEmpty);
    expect(
      (await progress).last.status,
      ResumableUploadStatus.cancelled,
    );
  });

  test('forgets every upload without deleting it on the server', () async {
    const key = 'sb-localhost-resumable-uploads';
    await recordStorage.setItem(
      key,
      jsonEncode({'future-upload': 'from a newer version'}),
    );
    httpClient.stubStall(method: HttpMethod.patch, times: 1);
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    await upload.progress.first;
    await pumpEventQueue();

    await storage.forgetResumableUploads();

    expect(upload.status, ResumableUploadStatus.cancelled);
    await expectLater(
      upload.done,
      throwsA(isA<ResumableUploadCancelledException>()),
    );
    expect(
      httpClient.requestsTo(uploadUrlPath, method: HttpMethod.delete),
      isEmpty,
    );
    expect(await recordStorage.getItem(key), isNull);
    expect(await storage.resumableUploads(), isEmpty);
  });

  test('dispose pauses every upload and keeps its record', () async {
    httpClient.stubStall(method: HttpMethod.patch, times: 1);
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    await upload.progress.first;
    await pumpEventQueue();

    await storage.dispose();

    expect(upload.status, ResumableUploadStatus.paused);
    expect(
      httpClient.requestsTo(uploadUrlPath, method: HttpMethod.delete),
      isEmpty,
    );
    final records = await createClient().resumableUploads();
    expect(records.single.id, upload.id);
  });

  test('cancels a failed upload resumed after forgetting it', () async {
    httpClient.stubText(
      'Forbidden',
      statusCode: 403,
      method: HttpMethod.patch,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    await expectLater(upload.done, throwsA(isA<StorageApiException>()));

    await storage.forgetResumableUploads();
    upload.resume();

    await expectLater(
      upload.done,
      throwsA(isA<ResumableUploadCancelledException>()),
    );
    expect(upload.status, ResumableUploadStatus.cancelled);
    expect(
      httpClient.requestsTo('/upload/resumable', method: HttpMethod.post),
      hasLength(1),
    );
  });

  test('completes instead of cancelling once the last chunk landed', () async {
    final answer = Completer<void>();
    httpClient.stubHandler(
      (request) async {
        await answer.future;
        server.received.add(request.bodyBytes);
        return Response(
          '',
          204,
          headers: {
            'upload-offset': '10',
            'tus-complete': '1',
            'supabase-object-id': 'object-1',
          },
        );
      },
      method: HttpMethod.patch,
      times: 1,
    );
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    await upload.progress.first;
    await pumpEventQueue();

    final cancellation = upload.cancel();
    answer.complete();
    await cancellation;

    expect(upload.status, ResumableUploadStatus.completed);
    expect((await upload.done).id, 'object-1');
    expect(
      httpClient.requestsTo(uploadUrlPath, method: HttpMethod.delete),
      isEmpty,
    );
  });

  test('keeps a stored record it cannot read', () async {
    const key = 'sb-localhost-resumable-uploads';
    const unreadable = {'future-upload': 'from a newer version'};
    await recordStorage.setItem(key, jsonEncode(unreadable));
    httpClient.stubStall(method: HttpMethod.patch, times: 1);

    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    await upload.progress.first;
    await pumpEventQueue();

    expect((await storage.resumableUploads()).single.id, upload.id);
    final stored =
        jsonDecode((await recordStorage.getItem(key))!) as Map<String, dynamic>;
    expect(stored, containsPair('future-upload', 'from a newer version'));

    await upload.cancel();
    expect(
      jsonDecode((await recordStorage.getItem(key))!),
      unreadable,
    );
  });

  test('keeps a stored record with a field of the wrong type', () async {
    const key = 'sb-localhost-resumable-uploads';
    const unreadable = {
      'broken-upload': {'id': 'broken-upload', 'totalBytes': 'ten'},
    };
    await recordStorage.setItem(key, jsonEncode(unreadable));

    expect(await storage.resumableUploads(), isEmpty);
    expect(jsonDecode((await recordStorage.getItem(key))!), unreadable);
  });

  test(
    'keeps the upload on the storage origin when Location names another',
    () async {
      server.location = 'https://storage.example:8443$uploadUrlPath';

      await storage.from('videos').resumableUploadBinary('clip.mp4', data).done;

      expect(server.received.toBytes(), data);
      expect(patches(), isNotEmpty);
      expect(
        httpClient.requests.map((request) => request.url.origin).toSet(),
        {'http://localhost'},
      );
    },
  );

  test('uploads with a signed upload token and the client headers', () async {
    await storage
        .from('videos')
        .resumableUploadBinary(
          'clip.mp4',
          data,
          fileOptions: const FileOptions(upsert: true),
          token: 'signed-token',
        )
        .done;

    final create = httpClient
        .requestsTo('/upload/resumable/sign', method: HttpMethod.post)
        .single;
    expect(create.headers['x-signature'], 'signed-token');
    expect(create.headers.containsKey('x-upsert'), isFalse);
    expect(create.headers['apikey'], 'key');
    expect(create.headers['x-client-info'], startsWith('storage-dart/'));
    for (final patch in patches()) {
      expect(patch.headers['x-signature'], 'signed-token');
      expect(patch.headers.containsKey('x-upsert'), isFalse);
      expect(patch.headers['apikey'], 'key');
    }
  });

  test('rejects metadata that cannot be encoded as JSON', () {
    expect(
      () => storage
          .from('videos')
          .resumableUploadBinary(
            'clip.mp4',
            data,
            fileOptions: FileOptions(metadata: {'at': DateTime(2026)}),
          ),
      throwsArgumentError,
    );
    expect(httpClient.requests, isEmpty);
  });

  test('completes without ids when the server omits them', () async {
    httpClient.stubStall(method: HttpMethod.patch, times: 1);
    final upload = storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    await upload.progress.first;
    await pumpEventQueue();
    upload.pause();
    httpClient.stubHandler(
      (_) => Response(
        '',
        200,
        headers: {'upload-offset': '10', 'upload-length': '10'},
      ),
      method: HttpMethod.head,
      times: 1,
    );

    upload.resume();
    final response = await upload.done;

    expect(response.id, isNull);
    expect(response.versionId, isNull);
    expect(upload.status, ResumableUploadStatus.completed);
    expect(await storage.resumableUploads(), isEmpty);
  });

  group('after a restart', () {
    Future<String> interruptedUpload() async {
      httpClient.stubHandler(
        (request) {
          server.received.add(request.bodyBytes);
          return Response('', 204, headers: {'upload-offset': '4'});
        },
        method: HttpMethod.patch,
        times: 1,
      );
      httpClient.stubStall(method: HttpMethod.patch, times: 1);
      final upload = storage
          .from('videos')
          .resumableUploadBinary('clip.mp4', data);
      await upload.progress.firstWhere(
        (progress) => progress.bytesUploaded == 4,
      );
      upload.pause();
      return upload.id;
    }

    test('lists the record and continues it with the same data', () async {
      final id = await interruptedUpload();
      final restarted = createClient();

      final records = await restarted.resumableUploads();
      expect(records.single.id, id);

      final upload = await restarted.resumeUploadBinary(id, data);
      final response = await upload.done;

      expect(upload.id, id);
      expect(response.path, 'clip.mp4');
      expect(server.received.toBytes(), data);
      expect(
        httpClient.requestsTo(
          '/upload/resumable',
          method: HttpMethod.post,
        ),
        hasLength(1),
      );
      expect(await restarted.resumableUploads(), isEmpty);
    });

    test('rejects data of another size', () async {
      final id = await interruptedUpload();

      await expectLater(
        createClient().resumeUploadBinary(id, Uint8List(3)),
        throwsArgumentError,
      );
    });

    test('rejects an unknown id', () async {
      await expectLater(
        storage.resumeUploadBinary('unknown', data),
        throwsA(isA<StorageException>()),
      );
    });

    test('forgets the records of an earlier run', () async {
      final id = await interruptedUpload();
      final restarted = createClient();

      await restarted.forgetResumableUploads();

      expect(await restarted.resumableUploads(), isEmpty);
      await expectLater(
        restarted.resumeUploadBinary(id, data),
        throwsA(isA<StorageException>()),
      );
      expect(
        httpClient.requestsTo(uploadUrlPath, method: HttpMethod.delete),
        isEmpty,
      );
    });

    test('does not continue an upload forgotten while resuming it', () async {
      final id = await interruptedUpload();
      final restarted = createClient();

      final resumed = restarted.resumeUploadBinary(id, data);
      await restarted.forgetResumableUploads();

      await expectLater(resumed, throwsA(isA<StorageException>()));
      expect(heads(), isEmpty);
      expect(await restarted.resumableUploads(), isEmpty);
    });

    test('skips a record with an upload URL on another origin', () async {
      const key = 'sb-localhost-resumable-uploads';
      final id = await interruptedUpload();
      final stored =
          jsonDecode((await recordStorage.getItem(key))!)
              as Map<String, dynamic>;
      (stored[id] as Map<String, dynamic>)['uploadUrl'] =
          'https://storage.example$uploadUrlPath';
      await recordStorage.setItem(key, jsonEncode(stored));
      final restarted = createClient();
      final sent = httpClient.requests.length;

      expect(await restarted.resumableUploads(), isEmpty);
      await expectLater(
        restarted.resumeUploadBinary(id, data),
        throwsA(isA<StorageException>()),
      );
      await restarted.discardResumableUpload(id);

      expect(httpClient.requests.skip(sent), isEmpty);
      expect(jsonDecode((await recordStorage.getItem(key))!), stored);
    });

    test('discards a record without the data', () async {
      final id = await interruptedUpload();
      final restarted = createClient();

      await restarted.discardResumableUpload(id);

      expect(await restarted.resumableUploads(), isEmpty);
      expect(
        httpClient.requestsTo(uploadUrlPath, method: HttpMethod.delete),
        hasLength(1),
      );
    });
  });
}
