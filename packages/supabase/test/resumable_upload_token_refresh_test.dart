import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:http/http.dart';
import 'package:supabase/supabase.dart';
import 'package:supabase_test/supabase_test.dart';
import 'package:test/test.dart';

void main() {
  const uploadPath = '/storage/v1/upload/resumable/upload-1';
  final data = Uint8List.fromList(List.generate(8, (index) => index));
  late MockSupabaseHttpClient httpClient;
  late SupabaseClient supabase;
  late DateTime now;
  late BytesBuilder received;

  /// Answers a chunk, and lets the session expire once the first one arrived.
  Response append(RecordedRequest request) {
    received.add(request.bodyBytes);
    now = now.add(const Duration(hours: 2));
    return Response(
      '',
      204,
      headers: {
        'upload-offset': '${received.length}',
        if (received.length == data.length) 'tus-complete': '1',
      },
    );
  }

  setUp(() {
    now = DateTime.now();
    received = BytesBuilder();
    httpClient = MockSupabaseHttpClient()
      ..stubSignIn()
      ..stub(
        null,
        method: HttpMethod.post,
        path: '/storage/v1/upload/resumable',
        statusCode: 201,
        headers: {'location': uploadPath},
      )
      ..stubHandler(
        (_) => Response(
          '',
          200,
          headers: {'upload-offset': '${received.length}'},
        ),
        method: HttpMethod.head,
        path: uploadPath,
      )
      ..stubHandler(append, method: HttpMethod.patch, path: uploadPath);
    supabase = SupabaseClient(
      'http://localhost:54321',
      'publishable-key',
      httpClient: httpClient,
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        persistSession: false,
        retryOptions: SupabaseRetryOptions(enabled: false),
      ),
      storageOptions: const StorageClientOptions(
        resumableUploadOptions: ResumableUploadOptions(
          chunkSize: 4,
          retryDelays: [Duration.zero, Duration.zero],
        ),
      ),
    );
  });

  tearDown(() => supabase.dispose());

  Future<ResumableUpload> upload() => withClock(Clock(() => now), () async {
    await signInTestUser(supabase.auth);
    final upload = supabase.storage
        .from('videos')
        .resumableUploadBinary('clip.mp4', data);
    await upload.done.then((_) {}, onError: (_) {});
    return upload;
  });

  test('retries a chunk whose token refresh failed on the network', () async {
    httpClient.stubError(
      ClientException('Offline'),
      method: HttpMethod.post,
      path: '/auth/v1/token',
      times: 2,
    );

    final result = await upload();

    await expectLater(result.done, completes);
    expect(received.toBytes(), data);
  });

  test('retries a chunk whose token refresh was answered with a 5xx', () async {
    httpClient.stubHandler(
      (_) => Response('Service Unavailable', 503),
      method: HttpMethod.post,
      path: '/auth/v1/token',
      times: 2,
    );

    final result = await upload();

    await expectLater(result.done, completes);
    expect(received.toBytes(), data);
  });

  test('keeps the record when the token refresh keeps failing', () async {
    httpClient.stubError(
      ClientException('Offline'),
      method: HttpMethod.post,
      path: '/auth/v1/token',
    );

    final result = await upload();

    await expectLater(result.done, throwsA(isA<AuthRetryableException>()));
    expect(httpClient.requestsTo('/auth/v1/token'), hasLength(3));
    expect(await supabase.storage.resumableUploads(), hasLength(1));
  });
}
