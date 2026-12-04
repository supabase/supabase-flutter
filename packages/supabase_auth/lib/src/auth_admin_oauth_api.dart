import 'package:supabase_common/supabase_common.dart';

import 'fetch.dart';
import 'types/fetch_options.dart';
import 'types/types.dart';

/// Contains all OAuth client administration methods.
/// Only relevant when the OAuth 2.1 server is enabled in Supabase Auth.
class AuthAdminOAuthApi {
  const AuthAdminOAuthApi({
    required String url,
    required Map<String, String> headers,
    required AuthFetch fetch,
  }) : _url = url,
       _headers = headers,
       _fetch = fetch;
  final String _url;
  final Map<String, String> _headers;
  final AuthFetch _fetch;

  /// Lists all OAuth clients, the most recently created first.
  /// Only relevant when the OAuth 2.1 server is enabled in Supabase Auth.
  ///
  /// This function should only be called on a server. Never expose your
  /// `secret` key in the browser.
  Future<List<OAuthClient>> listClients() async {
    final data = await _fetch.requestObject(
      '$_url/admin/oauth/clients',
      HttpMethod.get,
      options: AuthRequestOptions(headers: _headers),
    );

    final clients = data.listOf<Map<String, dynamic>>('clients') ?? const [];
    return clients.map(OAuthClient.fromJson).toList();
  }

  /// Creates a new OAuth client.
  /// Only relevant when the OAuth 2.1 server is enabled in Supabase Auth.
  ///
  /// This function should only be called on a server. Never expose your
  /// `secret` key in the browser.
  Future<OAuthClient> createClient(
    CreateOAuthClientOptions options,
  ) async {
    final data = await _fetch.requestObject(
      '$_url/admin/oauth/clients',
      HttpMethod.post,
      options: AuthRequestOptions(
        headers: _headers,
        body: options.toJson(),
      ),
    );

    return OAuthClient.fromJson(data);
  }

  /// Gets details of a specific OAuth client.
  /// Only relevant when the OAuth 2.1 server is enabled in Supabase Auth.
  ///
  /// This function should only be called on a server. Never expose your
  /// `secret` key in the browser.
  Future<OAuthClient> getClient(String clientId) async {
    validateUuid(clientId);

    final data = await _fetch.requestObject(
      '$_url/admin/oauth/clients/$clientId',
      HttpMethod.get,
      options: AuthRequestOptions(
        headers: _headers,
      ),
    );

    return OAuthClient.fromJson(data);
  }

  /// Updates an existing OAuth client.
  /// Only relevant when the OAuth 2.1 server is enabled in Supabase Auth.
  ///
  /// This function should only be called on a server. Never expose your
  /// `secret` key in the browser.
  Future<OAuthClient> updateClient(
    String clientId,
    UpdateOAuthClientOptions options,
  ) async {
    validateUuid(clientId);

    final data = await _fetch.requestObject(
      '$_url/admin/oauth/clients/$clientId',
      HttpMethod.put,
      options: AuthRequestOptions(
        headers: _headers,
        body: options.toJson(),
      ),
    );

    return OAuthClient.fromJson(data);
  }

  /// Deletes an OAuth client.
  /// Only relevant when the OAuth 2.1 server is enabled in Supabase Auth.
  ///
  /// This function should only be called on a server. Never expose your
  /// `secret` key in the browser.
  Future<void> deleteClient(String clientId) async {
    validateUuid(clientId);

    await _fetch.request(
      '$_url/admin/oauth/clients/$clientId',
      HttpMethod.delete,
      options: AuthRequestOptions(headers: _headers, noResolveJson: true),
    );
  }

  /// Regenerates the secret for an OAuth client.
  /// Only relevant when the OAuth 2.1 server is enabled in Supabase Auth.
  ///
  /// This function should only be called on a server. Never expose your
  /// `secret` key in the browser.
  Future<OAuthClient> regenerateClientSecret(String clientId) async {
    validateUuid(clientId);

    final data = await _fetch.requestObject(
      '$_url/admin/oauth/clients/$clientId/regenerate_secret',
      HttpMethod.post,
      options: AuthRequestOptions(
        headers: _headers,
      ),
    );

    return OAuthClient.fromJson(data);
  }
}
