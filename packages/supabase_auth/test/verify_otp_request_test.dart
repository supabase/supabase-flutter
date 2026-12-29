import 'package:supabase_auth/supabase_auth.dart';
import 'package:supabase_common/supabase_common.dart';
import 'package:test/test.dart';

import 'utils.dart';

void main() {
  late MockSupabaseHttpClient httpClient;
  late AuthClient client;

  setUp(() {
    httpClient = MockSupabaseHttpClient()
      ..stub(
        testSessionResponseJson(
          accessToken: unsignedTestJwt({'sub': 'user-id'}),
        ),
        method: HttpMethod.post,
        path: '/verify',
      );
    client = AuthClient(
      url: 'http://localhost:9999',
      asyncStorage: TestAsyncStorage(),
      httpClient: httpClient,
      autoRefreshToken: false,
    );
  });

  tearDown(() => client.dispose());

  Map<String, dynamic> sentBody() =>
      httpClient.requestsTo('/verify').single.jsonBody as Map<String, dynamic>;

  test(
    'sends only the token hash and type when no other field is set',
    () async {
      await client.verifyOTP(tokenHash: 'hash', type: OtpType.email);

      expect(sentBody(), {
        'type': 'email',
        'token_hash': 'hash',
        'gotrue_meta_security': {'captcha_token': null},
      });
    },
  );

  for (final type in OtpType.values) {
    test('sends every field it is given for ${type.name}', () async {
      await client.verifyOTP(
        email: 'user@example.com',
        tokenHash: 'hash',
        redirectTo: 'https://example.com',
        type: type,
      );

      expect(sentBody(), {
        'email': 'user@example.com',
        'type': type.snakeCase,
        'redirect_to': 'https://example.com',
        'token_hash': 'hash',
        'gotrue_meta_security': {'captcha_token': null},
      });
    });
  }
}
