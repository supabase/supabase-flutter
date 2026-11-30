import 'dart:typed_data';

import 'package:supabase_storage/supabase_storage.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

const storageUrl = 'http://localhost/storage/v1';
const headers = {'Authorization': 'Bearer token'};

void main() {
  test('object paths with reserved characters are percent-encoded', () async {
    final mockClient = MockSupabaseHttpClient();
    mockClient.stub(Uint8List.fromList([1, 2, 3]));
    final client = SupabaseStorageClient(
      storageUrl,
      headers,
      httpClient: mockClient,
    );

    await client.from('public').download('report?v=2 final.pdf');

    final url = mockClient.requests.single.url;
    // The `?` and space must stay part of the object key, not be parsed as the
    // start of a query string (which would fetch the wrong object).
    expect(url.query, isEmpty);
    expect(url.pathSegments.last, 'report?v=2 final.pdf');
    expect(url.path, contains('/object/public/'));
  });

  group('object paths with dot segments', () {
    late MockSupabaseHttpClient mockClient;
    late StorageFileApi bucket;

    setUp(() {
      mockClient = MockSupabaseHttpClient();
      bucket = SupabaseStorageClient(
        storageUrl,
        headers,
        httpClient: mockClient,
      ).from('uploads');
    });

    for (final path in ['../../rest/v1/rpc/f', 'a/./b', 'a/..', '/..//x']) {
      test('$path is rejected before a request is sent', () async {
        await expectLater(
          () => bucket.uploadBinary(path, Uint8List(1)),
          throwsArgumentError,
        );
        await expectLater(() => bucket.download(path), throwsArgumentError);
        await expectLater(
          () => bucket.createSignedUrl(path, 60),
          throwsArgumentError,
        );
        await expectLater(
          () => bucket.createSignedUploadUrl(path),
          throwsArgumentError,
        );
        await expectLater(() => bucket.getMetadata(path), throwsArgumentError);
        await expectLater(() => bucket.exists(path), throwsArgumentError);
        await expectLater(() => bucket.purgeCache(path), throwsArgumentError);
        expect(() => bucket.getPublicUrl(path), throwsArgumentError);
        expect(mockClient.requests, isEmpty);
      });
    }

    test('keys that only start with a dot are kept', () async {
      mockClient.stub(Uint8List.fromList([1]));

      await bucket.download('.hidden/..config/...');

      expect(
        mockClient.requests.single.url.path,
        endsWith('/object/uploads/.hidden/..config/...'),
      );
    });

    test('encoded dot segments stay part of the key', () async {
      mockClient.stub(Uint8List.fromList([1]));

      await bucket.download('%2e%2e/x');

      expect(
        mockClient.requests.single.url.path,
        endsWith('/object/uploads/%252e%252e/x'),
      );
    });
  });
}
