@Tags(['integration'])
library;

import 'package:dotenv/dotenv.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../utils.dart';

void main() {
  final env = DotEnv();

  env.load(); // Load env variables from .env file

  final authUrl = getAuthUrl(env);
  final serviceRoleToken = getServiceRoleToken(env);

  late AuthClient client;

  setUp(() async {
    final response = await http.post(
      Uri.parse(resetAuthDataUrl),
      headers: {
        'x-forwarded-for': '127.0.0.1',
        'apikey': serviceRoleToken,
        'Authorization': 'Bearer $serviceRoleToken',
      },
    );
    if (response.body.isNotEmpty) throw response.body;

    client = AuthClient(
      url: authUrl,
      headers: {
        'Authorization': 'Bearer $serviceRoleToken',
        'apikey': serviceRoleToken,
        'x-forwarded-for': '127.0.0.1',
      },
      asyncStorage: TestAsyncStorage(),
    );
  });

  group('OAuth client management', () {
    test('create OAuth client', () async {
      final parameters = CreateOAuthClientOptions(
        clientName: 'Test OAuth Client',
        redirectUris: ['https://example.com/callback'],
        clientUri: 'https://example.com',
      );

      final oauthClient = await client.admin.oauth.createClient(parameters);
      expect(oauthClient.clientName, 'Test OAuth Client');
      expect(oauthClient.redirectUris, ['https://example.com/callback']);
      expect(oauthClient.clientSecret, isNotNull);
      expect(oauthClient.clientId, isNotEmpty);
    });

    test('list OAuth clients', () async {
      // First create a client
      final parameters = CreateOAuthClientOptions(
        clientName: 'Test OAuth Client for List',
        redirectUris: ['https://example.com/callback'],
      );
      await client.admin.oauth.createClient(parameters);

      final clients = await client.admin.oauth.listClients();
      expect(
        clients.map((oauthClient) => oauthClient.clientName),
        contains('Test OAuth Client for List'),
      );
    });

    test('get OAuth client by ID', () async {
      // First create a client
      final parameters = CreateOAuthClientOptions(
        clientName: 'Test OAuth Client for Get',
        redirectUris: ['https://example.com/callback'],
      );
      final created = await client.admin.oauth.createClient(parameters);
      final clientId = created.clientId;

      final oauthClient = await client.admin.oauth.getClient(clientId);
      expect(oauthClient.clientId, clientId);
      expect(oauthClient.clientName, 'Test OAuth Client for Get');
    });

    test('update OAuth client', () async {
      // First create a client
      final createParameters = CreateOAuthClientOptions(
        clientName: 'Test OAuth Client for Update',
        redirectUris: ['https://example.com/callback'],
      );
      final created = await client.admin.oauth.createClient(createParameters);
      final clientId = created.clientId;

      // Update the client
      final updateParameters = UpdateOAuthClientOptions(
        clientName: 'Updated OAuth Client Name',
      );
      final updated = await client.admin.oauth.updateClient(
        clientId,
        updateParameters,
      );
      expect(updated.clientId, clientId);
      expect(updated.clientName, 'Updated OAuth Client Name');

      // Verify the update by getting the client again
      final fetched = await client.admin.oauth.getClient(clientId);
      expect(fetched.clientName, 'Updated OAuth Client Name');
    });

    test('regenerate OAuth client secret', () async {
      // First create a client
      final parameters = CreateOAuthClientOptions(
        clientName: 'Test OAuth Client for Regenerate',
        redirectUris: ['https://example.com/callback'],
      );
      final created = await client.admin.oauth.createClient(parameters);
      final clientId = created.clientId;
      final originalSecret = created.clientSecret;

      final regenerated = await client.admin.oauth.regenerateClientSecret(
        clientId,
      );
      expect(regenerated.clientSecret, isNotNull);
      expect(regenerated.clientSecret, isNot(originalSecret));
    });

    test('delete OAuth client', () async {
      // First create a client
      final parameters = CreateOAuthClientOptions(
        clientName: 'Test OAuth Client for Delete',
        redirectUris: ['https://example.com/callback'],
      );
      final created = await client.admin.oauth.createClient(parameters);
      final clientId = created.clientId;

      await client.admin.oauth.deleteClient(clientId);

      final clients = await client.admin.oauth.listClients();
      expect(
        clients.map((oauthClient) => oauthClient.clientId),
        isNot(contains(clientId)),
      );
    });
  });

  group('validates ids', () {
    test('getClient() validates ids', () {
      expect(
        () => client.admin.oauth.getClient('invalid-id'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('deleteClient() validates ids', () {
      expect(
        () => client.admin.oauth.deleteClient('invalid-id'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('regenerateClientSecret() validates ids', () {
      expect(
        () => client.admin.oauth.regenerateClientSecret('invalid-id'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('updateClient() validates ids', () {
      final parameters = UpdateOAuthClientOptions(clientName: 'Updated Name');
      expect(
        () => client.admin.oauth.updateClient('invalid-id', parameters),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
