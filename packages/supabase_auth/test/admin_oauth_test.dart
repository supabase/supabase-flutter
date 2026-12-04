import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'utils.dart';

const _clientId = '8f2a1c33-3a1e-4f56-9f0b-2d1d5b8a91c4';

const _clientJson = {
  'client_id': _clientId,
  'client_name': 'Test OAuth Client',
  'client_secret': 'secret',
  'client_type': 'confidential',
  'token_endpoint_auth_method': 'client_secret_basic',
  'registration_type': 'manual',
  'redirect_uris': ['https://example.com/callback'],
  'grant_types': ['authorization_code', 'refresh_token'],
  'response_types': ['code'],
  'created_at': '2025-01-01T00:00:00.000Z',
  'updated_at': '2025-01-02T03:04:05.000Z',
};

void main() {
  late MockSupabaseHttpClient mockClient;
  late AuthClient client;

  setUp(() {
    mockClient = MockSupabaseHttpClient();
    client = AuthClient(
      url: 'http://localhost:9999',
      httpClient: mockClient,
      asyncStorage: TestAsyncStorage(),
    );
    addTearDown(client.dispose);
  });

  group('listClients()', () {
    test('returns the listed clients', () async {
      mockClient.stub({
        'clients': [_clientJson],
      });

      final clients = await client.admin.oauth.listClients();

      expect(clients.single.clientId, _clientId);
      expect(clients.single.clientName, 'Test OAuth Client');
    });

    test('returns an empty list when the server omits clients', () async {
      mockClient.stub(<String, dynamic>{});

      expect(await client.admin.oauth.listClients(), isEmpty);
    });
  });

  test('createClient() returns the created client', () async {
    mockClient.stub(_clientJson, statusCode: 201);

    final oauthClient = await client.admin.oauth.createClient(
      CreateOAuthClientOptions(
        clientName: 'Test OAuth Client',
        redirectUris: ['https://example.com/callback'],
      ),
    );

    expect(oauthClient.clientId, _clientId);
    expect(oauthClient.clientSecret, 'secret');
  });

  test('getClient() returns the client', () async {
    mockClient.stub(_clientJson);

    final oauthClient = await client.admin.oauth.getClient(_clientId);

    expect(oauthClient.clientId, _clientId);
    expect(
      mockClient.requestsTo(
        '/admin/oauth/clients/$_clientId',
        method: HttpMethod.get,
      ),
      hasLength(1),
    );
  });

  test('updateClient() returns the updated client', () async {
    mockClient.stub(_clientJson);

    final oauthClient = await client.admin.oauth.updateClient(
      _clientId,
      UpdateOAuthClientOptions(clientName: 'Test OAuth Client'),
    );

    expect(oauthClient.clientName, 'Test OAuth Client');
  });

  test('regenerateClientSecret() returns the client', () async {
    mockClient.stub(_clientJson);

    final oauthClient = await client.admin.oauth.regenerateClientSecret(
      _clientId,
    );

    expect(oauthClient.clientSecret, 'secret');
  });

  test('deleteClient() completes on an empty 204 response', () async {
    mockClient.stub(null, statusCode: 204);

    await client.admin.oauth.deleteClient(_clientId);

    expect(
      mockClient.requestsTo(
        '/admin/oauth/clients/$_clientId',
        method: HttpMethod.delete,
      ),
      hasLength(1),
    );
  });
}
