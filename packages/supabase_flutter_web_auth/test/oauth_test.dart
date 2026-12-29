@TestOn('!browser')
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_web_auth_2_platform_interface/flutter_web_auth_2_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:supabase_flutter_web_auth/supabase_flutter_web_auth.dart';
import 'package:supabase_test/supabase_test.dart';

import 'test_stubs.dart';

void main() {
  late FakeFlutterWebAuth2 fakeWebAuth;
  late MockSupabaseHttpClient pkceHttpClient;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    try {
      await Supabase.instance.dispose();
    } catch (_) {}

    fakeWebAuth = FakeFlutterWebAuth2(
      'io.supabase.flutter://callback/?code=my-code-verifier',
    );
    FlutterWebAuth2Platform.instance = fakeWebAuth;

    pkceHttpClient = createPkceHttpClient();

    await Supabase.initialize(
      url: 'https://test.supabase.co',
      publishableKey: '',
      httpClient: pkceHttpClient,
      authOptions: FlutterAuthClientOptions(
        asyncStorage: MockAsyncStorage(),
        oauthLauncher: const FlutterWebAuth2OAuthLauncher(),
      ),
    );
  });

  tearDown(() async {
    await Supabase.instance.dispose();
  });

  test(
    'signInWithOAuth runs the web auth session and exchanges the returned code',
    () async {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: 'io.supabase.flutter://callback',
      );

      expect(fakeWebAuth.authenticatedUrl, contains('/authorize'));
      expect(fakeWebAuth.authenticatedUrl, contains('provider=github'));
      expect(fakeWebAuth.capturedCallbackUrlScheme, 'io.supabase.flutter');

      expect(
        pkceHttpClient.requests.last.jsonBody['auth_code'],
        'my-code-verifier',
      );
      expect(
        Supabase.instance.client.auth.currentUser?.email,
        'fake1@email.com',
      );
    },
  );

  test(
    'preferEphemeral is forwarded to the web auth session options',
    () async {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: 'io.supabase.flutter://callback',
        preferEphemeral: true,
      );

      expect(fakeWebAuth.capturedOptions?['preferEphemeral'], true);
    },
  );

  test('https redirectTo forwards host and path for universal links', () async {
    fakeWebAuth = FakeFlutterWebAuth2(
      'https://myapp.com/auth/callback?code=my-code-verifier',
    );
    FlutterWebAuth2Platform.instance = fakeWebAuth;

    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.github,
      redirectTo: 'https://myapp.com/auth/callback',
    );

    expect(fakeWebAuth.capturedCallbackUrlScheme, 'https');
    expect(fakeWebAuth.capturedOptions?['httpsHost'], 'myapp.com');
    expect(fakeWebAuth.capturedOptions?['httpsPath'], '/auth/callback');
  });

  test('http redirectTo forwards host and path for desktop webviews', () async {
    fakeWebAuth = FakeFlutterWebAuth2(
      'http://localhost:3000/callback?code=my-code-verifier',
    );
    FlutterWebAuth2Platform.instance = fakeWebAuth;

    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.github,
      redirectTo: 'http://localhost:3000/callback',
    );

    expect(fakeWebAuth.capturedCallbackUrlScheme, 'http');
    expect(fakeWebAuth.capturedOptions?['httpsHost'], 'localhost');
    expect(fakeWebAuth.capturedOptions?['httpsPath'], '/callback');
    expect(Supabase.instance.client.auth.currentUser?.email, 'fake1@email.com');
  });

  test('an http redirectTo without a path forwards the root path', () async {
    fakeWebAuth = FakeFlutterWebAuth2(
      'http://localhost:3000/?code=my-code-verifier',
    );
    FlutterWebAuth2Platform.instance = fakeWebAuth;

    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.github,
      redirectTo: 'http://localhost:3000',
    );

    expect(fakeWebAuth.capturedOptions?['httpsHost'], 'localhost');
    expect(fakeWebAuth.capturedOptions?['httpsPath'], '/');
  });

  test('a custom scheme redirectTo forwards no host or path', () async {
    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.github,
      redirectTo: 'io.supabase.flutter://callback',
    );

    expect(fakeWebAuth.capturedOptions?['httpsHost'], isNull);
    expect(fakeWebAuth.capturedOptions?['httpsPath'], isNull);
  });

  test(
    'signInWithOAuth without redirectTo throws on native platforms',
    () async {
      await expectLater(
        Supabase.instance.client.auth.signInWithOAuth(OAuthProvider.github),
        throwsA(isA<AuthException>()),
      );
    },
  );

  test('signInWithSSO does not open a non-http URL', () async {
    pkceHttpClient.stub(
      {'url': 'javascript:alert(1)'},
      method: HttpMethod.post,
      path: '/sso',
    );

    await expectLater(
      () => Supabase.instance.client.auth.signInWithSSO(
        domain: 'example.com',
        redirectTo: 'io.supabase.flutter://callback',
      ),
      throwsA(isA<AuthException>()),
    );
    expect(fakeWebAuth.authenticatedUrl, isNull);
  });

  for (final (description, callbackUrl, redirectTo) in [
    (
      'a different host',
      'io.supabase.flutter://other-host/?code=my-code-verifier',
      'io.supabase.flutter://callback',
    ),
    (
      'a different https path',
      'https://myapp.com/other/callback?code=my-code-verifier',
      'https://myapp.com/auth/callback',
    ),
  ]) {
    test('a callback with $description is not exchanged', () async {
      FlutterWebAuth2Platform.instance = FakeFlutterWebAuth2(callbackUrl);
      final error = expectLater(
        Supabase.instance.client.auth.onAuthStateChange,
        emitsThrough(emitsError(isA<AuthException>())),
      );

      final launched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: redirectTo,
      );

      expect(launched, isTrue);
      await error;
      expect(pkceHttpClient.requestsTo('/token'), isEmpty);
      expect(Supabase.instance.client.auth.currentSession, isNull);
    });
  }

  test('a trailing slash on redirectTo still matches the callback', () async {
    FlutterWebAuth2Platform.instance = FakeFlutterWebAuth2(
      'io.supabase.flutter://callback?code=my-code-verifier',
    );

    await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.github,
      redirectTo: 'io.supabase.flutter://callback/',
    );

    expect(pkceHttpClient.requestsTo('/token'), hasLength(1));
    expect(Supabase.instance.client.auth.currentSession, isNotNull);
  });

  group('when the user cancels the web auth session', () {
    setUp(() {
      fakeWebAuth.error = PlatformException(
        code: 'CANCELED',
        message: 'User canceled login',
      );
    });

    test('signInWithOAuth returns false without an exchange', () async {
      final launched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: 'io.supabase.flutter://callback',
      );

      expect(launched, isFalse);
      expect(pkceHttpClient.requestsTo('/token'), isEmpty);
      expect(Supabase.instance.client.auth.currentSession, isNull);
    });

    test('signInWithSSO returns false', () async {
      pkceHttpClient.stub(
        {'url': 'https://idp.example.com/sso'},
        method: HttpMethod.post,
        path: '/sso',
      );

      final launched = await Supabase.instance.client.auth.signInWithSSO(
        domain: 'example.com',
        redirectTo: 'io.supabase.flutter://callback',
      );

      expect(launched, isFalse);
    });

    test('linkIdentity returns false', () async {
      await signInTestUser(Supabase.instance.client.auth);
      pkceHttpClient.stub(
        {'url': 'https://github.com/login/oauth/authorize'},
        method: HttpMethod.get,
        path: '/user/identities/authorize',
      );

      final launched = await Supabase.instance.client.auth.linkIdentity(
        OAuthProvider.github,
        redirectTo: 'io.supabase.flutter://callback',
      );

      expect(launched, isFalse);
    });
  });

  test('other web auth session errors are rethrown', () async {
    fakeWebAuth.error = PlatformException(code: 'EUNKNOWN');

    await expectLater(
      () => Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: 'io.supabase.flutter://callback',
      ),
      throwsA(isA<PlatformException>()),
    );
  });

  test('a failed code exchange is emitted on onAuthStateChange', () async {
    pkceHttpClient.stub(
      {
        'code': 400,
        'error_code': 'flow_state_not_found',
        'msg': 'invalid flow state, no valid flow state found',
      },
      method: HttpMethod.post,
      path: '/token',
      statusCode: 400,
    );
    final error = expectLater(
      Supabase.instance.client.auth.onAuthStateChange,
      emitsThrough(emitsError(isA<AuthException>())),
    );

    final launched = await Supabase.instance.client.auth.signInWithOAuth(
      OAuthProvider.github,
      redirectTo: 'io.supabase.flutter://callback',
    );

    expect(launched, isTrue);
    await error;
    expect(Supabase.instance.client.auth.currentSession, isNull);
  });

  test(
    'a callback without a session is emitted on onAuthStateChange',
    () async {
      FlutterWebAuth2Platform.instance = FakeFlutterWebAuth2(
        'io.supabase.flutter://callback',
      );
      final error = expectLater(
        Supabase.instance.client.auth.onAuthStateChange,
        emitsThrough(emitsError(isA<AuthException>())),
      );

      final launched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: 'io.supabase.flutter://callback',
      );

      expect(launched, isTrue);
      await error;
      expect(pkceHttpClient.requestsTo('/token'), isEmpty);
    },
  );
}
