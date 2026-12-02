@TestOn('browser')
/// The link the page was loaded with is only handled once per page, so this
/// test needs a page of its own.
library;

import 'package:app_links_platform_interface/app_links_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart';

import 'utils.dart';
import 'widget_test_stubs.dart';

void main() {
  const supabaseUrl = 'http://localhost:54321';

  test('the auth parameters of the URL the page was loaded with are cleared '
      'from the address bar when the exchange fails', () async {
    final originalUrl = window.location.href;
    addTearDown(() => window.history.replaceState(null, '', originalUrl));
    final callbackUrl = Uri.parse(originalUrl).replace(
      queryParameters: {'code': 'spent-code', 'tab': 'settings'},
    );
    window.history.replaceState(null, '', callbackUrl.toString());
    AppLinksPlatform.instance = FakeInitialAppLinks(callbackUrl);

    final httpClient = MockSupabaseHttpClient()
      ..stub(
        {'error_code': 'flow_state_not_found', 'msg': 'invalid flow state'},
        statusCode: 404,
      );
    final asyncStorage = MockAsyncStorage();
    await asyncStorage.setItem(
      '${defaultPersistSessionKey(supabaseUrl)}-code-verifier',
      'raw-code-verifier',
    );

    final supabase = await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: '',
      httpClient: httpClient,
      authOptions: FlutterAuthClientOptions(asyncStorage: asyncStorage),
    );
    addTearDown(supabase.dispose);
    await expectLater(
      supabase.client.auth.onAuthStateChange,
      emitsInOrder([
        isA<AuthState>().having(
          (state) => state.event,
          'event',
          AuthChangeEvent.initialSession,
        ),
        emitsError(isA<AuthApiException>()),
      ]),
    );

    expect(httpClient.requests.single.jsonBody['auth_code'], 'spent-code');
    expect(supabase.client.auth.currentSession, isNull);
    expect(Uri.parse(window.location.href).queryParameters, {
      'tab': 'settings',
    });
  });
}
