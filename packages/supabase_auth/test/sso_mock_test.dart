import 'package:supabase_auth/src/pkce_verifier_store.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'utils.dart';

void main() {
  const providerId = 'b7b84310-745a-4e3a-9721-cb233b8a1c97';
  const redirectUrl =
      'https://idp.example.com/sso/saml/login?id=test-id&scope=openid';

  group('getSSOSignInUrl with mocked server', () {
    late MockSupabaseHttpClient mockClient;
    late TestAsyncStorage storage;

    setUp(() {
      storage = TestAsyncStorage();
      mockClient = MockSupabaseHttpClient()..stub({'url': redirectUrl});
    });

    AuthClient createClient({AuthFlowType flowType = AuthFlowType.pkce}) {
      final client = AuthClient(
        url: 'http://localhost:9999',
        httpClient: mockClient,
        autoRefreshToken: false,
        asyncStorage: storage,
        flowType: flowType,
      );
      addTearDown(client.dispose);
      return client;
    }

    test('returns the redirect URL as a Uri with addressable parts', () async {
      final response = await createClient().getSSOSignInUrl(
        providerId: providerId,
      );
      final uri = response.url;

      expect(uri.scheme, 'https');
      expect(uri.host, 'idp.example.com');
      expect(uri.path, '/sso/saml/login');
      expect(uri.queryParameters, {'id': 'test-id', 'scope': 'openid'});
    });

    test('posts the provider id to the sso endpoint', () async {
      await createClient().getSSOSignInUrl(providerId: providerId);

      expect(mockClient.requests.last.url.path, endsWith('/sso'));
      expect(
        mockClient.requests.last.jsonBody,
        containsPair('provider_id', providerId),
      );
      expect(
        mockClient.requests.last.jsonBody,
        containsPair('skip_http_redirect', true),
      );
      expect(mockClient.requests.last.jsonBody, isNot(contains('domain')));
    });

    test('posts the domain, redirect target and captcha token', () async {
      await createClient().getSSOSignInUrl(
        domain: 'company.com',
        redirectTo: 'my-app://callback',
        captchaToken: 'test-captcha-token',
      );

      expect(
        mockClient.requests.last.jsonBody,
        containsPair('domain', 'company.com'),
      );
      expect(
        mockClient.requests.last.jsonBody,
        containsPair('redirect_to', 'my-app://callback'),
      );
      expect(
        mockClient.requests.last.jsonBody,
        containsPair('gotrue_meta_security', {
          'captcha_token': 'test-captcha-token',
        }),
      );
      expect(mockClient.requests.last.jsonBody, isNot(contains('provider_id')));
    });

    test('sends a PKCE challenge in the PKCE flow', () async {
      final response = await createClient(
        flowType: AuthFlowType.pkce,
      ).getSSOSignInUrl(providerId: providerId);

      expect(PKCEVerifierStore.validateFlowId(response.flowId), isNotNull);

      expect(mockClient.requests.last.jsonBody['code_challenge'], isNotEmpty);
      expect(
        mockClient.requests.last.jsonBody['code_challenge_method'],
        's256',
      );
    });

    test('sends no PKCE challenge in the implicit flow', () async {
      final response = await createClient(
        flowType: AuthFlowType.implicit,
      ).getSSOSignInUrl(providerId: providerId);

      expect(response.flowId, isNull);

      expect(mockClient.requests.last.jsonBody['code_challenge'], isNull);
      expect(
        mockClient.requests.last.jsonBody['code_challenge_method'],
        isNull,
      );
    });

    test('exchanges a code with the verifier of the SSO flow', () async {
      final client = createClient();
      final sso = await client.getSSOSignInUrl(providerId: providerId);
      await client.getOAuthSignInUrl(provider: OAuthProvider.github);
      final expectedVerifier = await PKCEVerifierStore(
        storage,
        storageKey: client.storageKey,
      ).retrieve(flowId: sso.flowId);
      mockClient.stubSignIn();

      await client.exchangeCodeForSession('my-auth-code', flowId: sso.flowId);

      expect(
        mockClient.requestsTo('/token').single.jsonBody['code_verifier'],
        expectedVerifier,
      );
    });

    test('throws when neither a provider id nor a domain is given', () async {
      await expectLater(
        createClient().getSSOSignInUrl(),
        throwsA(isA<AssertionError>()),
      );

      expect(mockClient.requests, isEmpty);
    });
  });
}
