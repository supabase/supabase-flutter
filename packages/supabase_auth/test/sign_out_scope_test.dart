import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:http/http.dart';
import 'package:logging/logging.dart';
import 'package:supabase_auth/src/pkce_verifier_store.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'utils.dart';

void main() {
  late MockSupabaseHttpClient httpClient;
  late AuthClient client;
  late List<AuthChangeEvent> events;
  late List<SignOutReason?> signOutReasons;
  late TestAsyncStorage storage;

  setUp(() async {
    httpClient = MockSupabaseHttpClient();
    storage = TestAsyncStorage();
    client = AuthClient(
      url: 'http://localhost:9999/auth/v1',
      httpClient: httpClient,
      autoRefreshToken: false,
      asyncStorage: storage,
    );
    await signInTestUser(client);
    events = [];
    signOutReasons = [];
    client.onAuthStateChange.listen((state) {
      events.add(state.event);
      if (state is AuthSignedOut) signOutReasons.add(state.reason);
    }, onError: (_) {});
    await pumpEventQueue();
    events.clear();
  });

  tearDown(() => client.dispose());

  void stubOffline() {
    httpClient.stubError(ClientException('Offline'), path: '/auth/v1/logout');
  }

  void stubServerError() {
    httpClient.stub(
      {'code': 500, 'msg': 'Internal server error'},
      path: '/auth/v1/logout',
      statusCode: 500,
    );
  }

  String expiredAccessToken() => unsignedTestJwt({
    'sub': testUserId,
    'exp':
        DateTime.now()
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch ~/
        1000,
  });

  Future<void> restoreExpiredSession() async {
    client.signInWithSession(
      Session.fromJson(
        testSessionResponseJson(accessToken: expiredAccessToken()),
      ),
    );
    await pumpEventQueue();
    events.clear();
  }

  void stubRateLimitedRefresh({int statusCode = 429}) {
    httpClient.stub(
      {'code': 'over_request_rate_limit', 'msg': 'Too many requests'},
      method: HttpMethod.post,
      path: '/auth/v1/token',
      query: {'grant_type': 'refresh_token'},
      statusCode: statusCode,
    );
  }

  void stubExpiredTokenRejected() {
    httpClient.stub(
      {
        'code': 'bad_jwt',
        'msg':
            'invalid JWT: unable to parse or verify signature, token has '
            'invalid claims: token is expired',
      },
      method: HttpMethod.post,
      path: '/auth/v1/logout',
      statusCode: 403,
    );
  }

  void stubRejectedRefresh([String errorCode = 'refresh_token_not_found']) {
    httpClient.stub(
      {'code': errorCode, 'msg': 'Invalid Refresh Token'},
      method: HttpMethod.post,
      path: '/auth/v1/token',
      statusCode: 400,
    );
  }

  Matcher throwsSessionsNotRevoked(
    SignOutScope scope, {
    String errorCode = 'refresh_token_not_found',
  }) => throwsA(
    isA<AuthSessionsNotRevokedException>()
        .having((error) => error.scope, 'scope', scope)
        .having((error) => error.cause.errorCode, 'cause.errorCode', errorCode),
  );

  void stubLogoutAnswer(int statusCode, String? errorCode) {
    if (errorCode == null) {
      httpClient.stubSignOut();
      return;
    }
    httpClient.stub(
      {'code': errorCode, 'msg': 'Not found'},
      method: HttpMethod.post,
      path: '/auth/v1/logout',
      statusCode: statusCode,
    );
  }

  group('signOut answered by the server', () {
    const succeeds = [(204, null), (403, 'user_not_found')];

    for (final (statusCode, errorCode) in [
      ...succeeds,
      (403, 'session_not_found'),
      (403, 'session_expired'),
    ]) {
      final answer = '$statusCode ${errorCode ?? ''}'.trim();

      test('local signs out on this device on $answer', () async {
        stubLogoutAnswer(statusCode, errorCode);

        await client.signOut();
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(events, [AuthChangeEvent.signedOut]);
        expect(
          httpClient.requestsTo('/auth/v1/logout').single.url.queryParameters,
          {'scope': 'local'},
        );
      });
    }

    for (final (statusCode, errorCode) in succeeds) {
      final answer = '$statusCode ${errorCode ?? ''}'.trim();

      test('global signs out on this device on $answer', () async {
        stubLogoutAnswer(statusCode, errorCode);

        await client.signOut(scope: SignOutScope.global);
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(events, [AuthChangeEvent.signedOut]);
      });

      test('others keeps the session on $answer', () async {
        stubLogoutAnswer(statusCode, errorCode);
        final session = client.currentSession;

        await client.signOut(scope: SignOutScope.others);
        await pumpEventQueue();

        expect(client.currentSession, session);
        expect(events, isEmpty);
      });
    }

    test(
      'global throws and keeps the session on 403 session_not_found',
      () async {
        stubLogoutAnswer(403, 'session_not_found');
        final session = client.currentSession;

        await expectLater(
          () => client.signOut(scope: SignOutScope.global),
          throwsA(
            isA<AuthApiException>().having(
              (error) => error.errorCode,
              'errorCode',
              'session_not_found',
            ),
          ),
        );
        await pumpEventQueue();

        expect(client.currentSession, session);
        expect(events, isEmpty);
      },
    );

    test(
      'others throws and keeps the session on 403 session_not_found',
      () async {
        stubLogoutAnswer(403, 'session_not_found');
        final session = client.currentSession;

        await expectLater(
          () => client.signOut(scope: SignOutScope.others),
          throwsA(
            isA<AuthApiException>().having(
              (error) => error.errorCode,
              'errorCode',
              'session_not_found',
            ),
          ),
        );
        await pumpEventQueue();

        expect(client.currentSession, session);
        expect(events, isEmpty);
      },
    );
  });

  group('signOut with the local scope', () {
    late List<LogRecord> warnings;

    setUp(() {
      warnings = [];
      final subscription = Logger.root.onRecord
          .where(
            (record) =>
                record.loggerName == 'supabase.auth' &&
                record.level == Level.WARNING,
          )
          .listen(warnings.add);
      addTearDown(subscription.cancel);
    });

    test('signs out on this device and throws while offline', () async {
      stubOffline();

      await expectLater(
        client.signOut,
        throwsA(isA<AuthRetryableFetchException>()),
      );
      await pumpEventQueue();

      expect(client.currentSession, isNull);
      expect(events, [AuthChangeEvent.signedOut]);
      expect(httpClient.requestsTo('/auth/v1/logout'), hasLength(1));
      expect(warnings, isEmpty);
    });

    test('signs out on this device and throws a server error', () async {
      stubServerError();

      await expectLater(
        client.signOut,
        throwsA(isA<AuthRetryableApiException>()),
      );
      await pumpEventQueue();

      expect(client.currentSession, isNull);
      expect(events, [AuthChangeEvent.signedOut]);
    });

    test('signs out on this device and throws on a rejected token', () async {
      stubExpiredTokenRejected();

      await expectLater(
        client.signOut,
        throwsA(
          isA<AuthApiException>().having(
            (error) => error.errorCode,
            'errorCode',
            'bad_jwt',
          ),
        ),
      );

      expect(client.currentSession, isNull);
    });

    test('signs out on this device before the call completes', () async {
      httpClient.stubStall(path: '/auth/v1/logout');

      unawaited(client.signOut());

      expect(client.currentSession, isNull);
      await pumpEventQueue();
      expect(events, [AuthChangeEvent.signedOut]);
    });

    test('waits for the server to revoke the session', () async {
      final logout = Completer<Response>();
      httpClient.stubHandler((_) => logout.future, path: '/auth/v1/logout');

      var done = false;
      final signOut = client.signOut().then((_) => done = true);
      await pumpEventQueue();

      expect(client.currentSession, isNull);
      expect(done, isFalse);

      logout.complete(Response('', 204));
      await signOut;

      expect(done, isTrue);
      expect(warnings, isEmpty);
    });

    test('stops waiting for the revoke after a timeout and logs it', () {
      fakeAsync((async) {
        httpClient.stubStall(path: '/auth/v1/logout');
        var done = false;
        unawaited(client.signOut().then((_) => done = true));

        async.elapse(const Duration(seconds: 9));
        expect(done, isFalse);
        expect(client.currentSession, isNull);

        async.elapse(const Duration(seconds: 1));
        expect(done, isTrue);
        expect(warnings.single.message, contains('still being revoked'));
      });
    });

    test('logs a revoke that fails after the timeout', () {
      fakeAsync((async) {
        httpClient.stubHandler(
          (_) => Future.delayed(
            const Duration(seconds: 15),
            () => Response('', 500),
          ),
          path: '/auth/v1/logout',
        );
        Object? thrown;
        unawaited(
          client.signOut().catchError((Object error) => thrown = error),
        );

        async.elapse(const Duration(seconds: 10));
        expect(warnings, hasLength(1));

        async.elapse(const Duration(seconds: 5));
        expect(thrown, isNull);
        expect(warnings, hasLength(2));
        expect(warnings.last.error, isA<AuthRetryableApiException>());
      });
    });

    test('refreshes an expired access token before revoking', () async {
      await restoreExpiredSession();
      final expired = client.currentSession!.accessToken;
      httpClient
        ..stubSignIn()
        ..stubSignOut();

      await client.signOut();
      await pumpEventQueue();

      final logout = httpClient.requestsTo('/auth/v1/logout').single;
      expect(logout.headers['authorization'], startsWith('Bearer '));
      expect(logout.headers['authorization'], isNot('Bearer $expired'));
      expect(httpClient.requestsTo('/auth/v1/token'), hasLength(1));
      expect(client.currentSession, isNull);
      expect(events, [AuthChangeEvent.signedOut]);
      expect(warnings, isEmpty);
    });

    for (final errorCode in [
      'refresh_token_not_found',
      'session_not_found',
      'session_expired',
    ]) {
      test('treats a refresh answered $errorCode as revoked', () async {
        await restoreExpiredSession();
        stubRejectedRefresh(errorCode);

        await client.signOut();
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(events, [AuthChangeEvent.signedOut]);
        expect(httpClient.requestsTo('/auth/v1/logout'), isEmpty);
        expect(warnings, isEmpty);
      });
    }

    test(
      'signs out on this device and throws on a refresh token already used',
      () async {
        await restoreExpiredSession();
        stubRejectedRefresh('refresh_token_already_used');

        await expectLater(
          client.signOut,
          throwsA(
            isA<AuthApiException>().having(
              (error) => error.errorCode,
              'errorCode',
              'refresh_token_already_used',
            ),
          ),
        );
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(events, [AuthChangeEvent.signedOut]);
        expect(httpClient.requestsTo('/auth/v1/logout'), isEmpty);
      },
    );

    test(
      'revokes with a token inside the expiry margin when the refresh fails',
      () async {
        await signInTestUser(
          client,
          expiresAt: DateTime.now().add(const Duration(seconds: 20)),
        );
        final token = client.currentSession!.accessToken;
        stubRateLimitedRefresh();
        httpClient.stubSignOut();

        await client.signOut();

        expect(
          httpClient
              .requestsTo('/auth/v1/logout')
              .single
              .headers['authorization'],
          'Bearer $token',
        );
        expect(client.currentSession, isNull);
        expect(warnings, isEmpty);
      },
    );

    test('throws when an expired access token cannot be refreshed', () async {
      await restoreExpiredSession();
      stubRateLimitedRefresh();
      stubExpiredTokenRejected();

      await expectLater(client.signOut, throwsA(isA<AuthApiException>()));

      expect(client.currentSession, isNull);
      expect(httpClient.requestsTo('/auth/v1/logout'), isEmpty);
    });
  });

  group('signOut without a stored session', () {
    late List<String> flowIds;

    setUp(() async {
      httpClient.stubSignOut();
      await client.signOut();
      httpClient.reset();
      flowIds = [
        for (final provider in [OAuthProvider.google, OAuthProvider.github])
          (await client.getOAuthSignInUrl(provider: provider)).flowId!,
      ];
      await pumpEventQueue();
      events.clear();
      signOutReasons.clear();
    });

    Future<void> expectVerifiersRemoved() async {
      final store = PKCEVerifierStore(storage, storageKey: client.storageKey);
      for (final flowId in flowIds) {
        expect(await store.retrieve(flowId: flowId), isNull);
      }
    }

    for (final scope in [SignOutScope.local, SignOutScope.global]) {
      test('${scope.name} succeeds and emits a sign-out', () async {
        await client.signOut(scope: scope);
        await pumpEventQueue();

        expect(events, [AuthChangeEvent.signedOut]);
        expect(signOutReasons, [SignOutReason.userInitiated]);
        expect(httpClient.requests, isEmpty);
        await expectVerifiersRemoved();
      });
    }

    test('others throws that the session is missing', () async {
      await expectLater(
        () => client.signOut(scope: SignOutScope.others),
        throwsA(isA<AuthSessionMissingException>()),
      );
      await pumpEventQueue();

      expect(events, isEmpty);
      expect(httpClient.requests, isEmpty);
    });
  });

  group('signOut with the global scope', () {
    test('throws and keeps the session while offline', () async {
      stubOffline();
      final session = client.currentSession;

      await expectLater(
        client.signOut(scope: SignOutScope.global),
        throwsA(isA<AuthRetryableFetchException>()),
      );
      await pumpEventQueue();

      expect(client.currentSession, session);
      expect(events, isEmpty);
    });

    test('can be retried once the server answers', () async {
      stubServerError();
      await expectLater(
        client.signOut(scope: SignOutScope.global),
        throwsA(isA<AuthRetryableApiException>()),
      );

      httpClient
        ..reset()
        ..stubSignOut();
      await client.signOut(scope: SignOutScope.global);
      await pumpEventQueue();

      expect(client.currentSession, isNull);
      expect(events, [AuthChangeEvent.signedOut]);
      expect(
        httpClient.requestsTo('/auth/v1/logout').single.url.queryParameters,
        {'scope': 'global'},
      );
    });

    test('refreshes an expired access token before revoking', () async {
      final expired = unsignedTestJwt({
        'sub': testUserId,
        'exp':
            DateTime.now()
                .subtract(const Duration(hours: 1))
                .millisecondsSinceEpoch ~/
            1000,
      });
      client.signInWithSession(
        Session.fromJson(testSessionResponseJson(accessToken: expired)),
      );
      httpClient
        ..stubSignIn()
        ..stubSignOut();

      await client.signOut(scope: SignOutScope.global);

      final logout = httpClient.requestsTo('/auth/v1/logout').single;
      expect(logout.headers['authorization'], isNot('Bearer $expired'));
      expect(httpClient.requestsTo('/auth/v1/token'), hasLength(1));
      expect(client.currentSession, isNull);
    });

    for (final statusCode in [302, 429]) {
      test(
        'throws and keeps an expired session whose refresh got a $statusCode',
        () async {
          await restoreExpiredSession();
          final session = client.currentSession;
          stubRateLimitedRefresh(statusCode: statusCode);
          stubExpiredTokenRejected();

          await expectLater(
            () => client.signOut(scope: SignOutScope.global),
            throwsA(isA<AuthApiException>()),
          );
          await pumpEventQueue();

          expect(client.currentSession, session);
          expect(events, isEmpty);
          expect(httpClient.requestsTo('/auth/v1/logout'), isEmpty);
        },
      );
    }

    for (final statusCode in [401, 403, 404]) {
      test('throws on a $statusCode without an error code', () async {
        final session = client.currentSession;
        httpClient.stub(
          {'code': statusCode, 'msg': 'invalid JWT'},
          method: HttpMethod.post,
          path: '/auth/v1/logout',
          statusCode: statusCode,
        );

        await expectLater(
          () => client.signOut(scope: SignOutScope.global),
          throwsA(isA<AuthApiException>()),
        );

        expect(client.currentSession, session);
      });
    }

    test('throws when the server says the token has expired', () async {
      final session = client.currentSession;
      stubExpiredTokenRejected();

      await expectLater(
        () => client.signOut(scope: SignOutScope.global),
        throwsA(isA<AuthApiException>()),
      );

      expect(client.currentSession, session);
    });

    test('throws when the server rejects the token signature', () async {
      final session = client.currentSession;
      httpClient.stub(
        {
          'code': 'bad_jwt',
          'msg':
              'invalid JWT: unable to parse or verify signature, token '
              'signature is invalid: crypto/rsa: verification error',
        },
        method: HttpMethod.post,
        path: '/auth/v1/logout',
        statusCode: 403,
      );

      await expectLater(
        () => client.signOut(scope: SignOutScope.global),
        throwsA(isA<AuthApiException>()),
      );

      expect(client.currentSession, session);
    });

    test(
      'keeps a session signed in while the expired session was refreshed',
      () async {
        await restoreExpiredSession();
        final refresh = Completer<Response>();
        httpClient
          ..stubSignIn()
          ..stubSignOut()
          ..stubHandler(
            (_) => refresh.future,
            method: HttpMethod.post,
            path: '/auth/v1/token',
            query: {'grant_type': 'refresh_token'},
          );

        final signOut = client.signOut(scope: SignOutScope.global);
        await pumpEventQueue();
        final session = await client.signInWithPassword(
          email: 'fake2@email.com',
          password: 'password',
        );
        refresh.complete(
          Response(
            jsonEncode(
              testSessionResponseJson(
                accessToken: unsignedTestJwt({'sub': testUserId}),
                refreshToken: 'refreshed',
              ),
            ),
            200,
          ),
        );
        await signOut;
        await pumpEventQueue();

        expect(httpClient.requestsTo('/auth/v1/logout'), hasLength(1));
        expect(client.currentSession, session);
        expect(events, isNot(contains(AuthChangeEvent.signedOut)));
      },
    );

    test(
      'throws when the PKCE verifiers cannot be removed',
      () async {
        final failingClient = AuthClient(
          url: 'http://localhost:9999/auth/v1',
          httpClient: httpClient,
          autoRefreshToken: false,
          asyncStorage: _FailingRemoveStorage(),
        );
        addTearDown(failingClient.dispose);
        failingClient.signInWithSession(
          Session.fromJson(
            testSessionResponseJson(accessToken: expiredAccessToken()),
          ),
        );
        stubRejectedRefresh();

        await expectLater(
          () => failingClient.signOut(scope: SignOutScope.global),
          throwsSessionsNotRevoked(SignOutScope.global),
        );
      },
    );

    test(
      'signs out as asked and throws when the refresh token was rejected',
      () async {
        await restoreExpiredSession();
        stubRejectedRefresh();

        await expectLater(
          () => client.signOut(scope: SignOutScope.global),
          throwsSessionsNotRevoked(SignOutScope.global),
        );
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(events, [AuthChangeEvent.signedOut]);
        expect(signOutReasons, [SignOutReason.userInitiated]);
        expect(httpClient.requestsTo('/auth/v1/logout'), isEmpty);
      },
    );

    test(
      'signs out and throws when the refresh got an unknown client error',
      () async {
        await restoreExpiredSession();
        stubRejectedRefresh('unknown_code');

        await expectLater(
          () => client.signOut(scope: SignOutScope.global),
          throwsSessionsNotRevoked(
            SignOutScope.global,
            errorCode: 'unknown_code',
          ),
        );
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(signOutReasons, [SignOutReason.userInitiated]);
        expect(httpClient.requestsTo('/auth/v1/logout'), isEmpty);
      },
    );

    test('stores the session it refreshed to revoke', () async {
      await restoreExpiredSession();
      final logout = Completer<Response>();
      httpClient
        ..stubSignIn()
        ..stubHandler((_) => logout.future, path: '/auth/v1/logout');

      final signOut = client.signOut(scope: SignOutScope.global);
      await pumpEventQueue();

      expect(client.currentSession?.isExpired, isFalse);
      expect(events, [AuthChangeEvent.tokenRefreshed]);

      logout.complete(Response('', 204));
      await signOut;
      await pumpEventQueue();

      expect(client.currentSession, isNull);
      expect(signOutReasons, [SignOutReason.userInitiated]);
    });

    test('keeps a session signed in while the request was sent', () async {
      final logout = Completer<Response>();
      httpClient
        ..stubHandler((_) => logout.future, path: '/auth/v1/logout')
        ..stubSignIn();

      final signOut = client.signOut(scope: SignOutScope.global);
      await pumpEventQueue();
      final session = await client.signInWithPassword(
        email: 'fake2@email.com',
        password: 'password',
      );
      logout.complete(Response('', 204));
      await signOut;
      await pumpEventQueue();

      expect(client.currentSession, session);
      expect(events, isNot(contains(AuthChangeEvent.signedOut)));
    });

    test(
      'signs out when the session was refreshed during the request',
      () async {
        await signInTestUser(client, claims: {'session_id': 'session-1'});
        await pumpEventQueue();
        events.clear();
        final refresh = Completer<Response>();
        final logout = Completer<Response>();
        httpClient
          ..stubHandler(
            (_) => refresh.future,
            path: '/auth/v1/token',
            query: {'grant_type': 'refresh_token'},
          )
          ..stubHandler((_) => logout.future, path: '/auth/v1/logout');

        final refreshed = client.refreshSession();
        final signOut = client.signOut(scope: SignOutScope.global);
        await pumpEventQueue();
        refresh.complete(
          jsonResponse(
            testSessionResponseJson(
              accessToken: unsignedTestJwt({
                'sub': testUserId,
                'session_id': 'session-1',
              }),
              refreshToken: 'rotated',
            ),
          ),
        );
        await refreshed;
        logout.complete(Response('', 204));
        await signOut;
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(events, [
          AuthChangeEvent.tokenRefreshed,
          AuthChangeEvent.signedOut,
        ]);
        expect(signOutReasons, [SignOutReason.userInitiated]);
      },
    );

    test('keeps another session of the same user signed in', () async {
      await signInTestUser(client, claims: {'session_id': 'session-1'});
      final logout = Completer<Response>();
      httpClient.stubHandler((_) => logout.future, path: '/auth/v1/logout');

      final signOut = client.signOut(scope: SignOutScope.global);
      await pumpEventQueue();
      final session = await signInTestUser(
        client,
        claims: {'session_id': 'session-2'},
      );
      logout.complete(Response('', 204));
      await signOut;
      await pumpEventQueue();

      expect(client.currentSession?.accessToken, session.accessToken);
    });
  });

  group('signOut with the others scope', () {
    test('throws and keeps the session while offline', () async {
      stubOffline();
      final session = client.currentSession;

      await expectLater(
        client.signOut(scope: SignOutScope.others),
        throwsA(isA<AuthRetryableFetchException>()),
      );

      expect(client.currentSession, session);
    });

    test(
      'throws and keeps an expired session that cannot be refreshed',
      () async {
        await restoreExpiredSession();
        final session = client.currentSession;
        stubRateLimitedRefresh();
        stubExpiredTokenRejected();

        await expectLater(
          () => client.signOut(scope: SignOutScope.others),
          throwsA(isA<AuthApiException>()),
        );

        expect(client.currentSession, session);
        expect(httpClient.requestsTo('/auth/v1/logout'), isEmpty);
      },
    );

    test(
      'signs out as expired and throws when the refresh token was rejected',
      () async {
        await restoreExpiredSession();
        stubRejectedRefresh();

        await expectLater(
          () => client.signOut(scope: SignOutScope.others),
          throwsSessionsNotRevoked(SignOutScope.others),
        );
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(events, [AuthChangeEvent.signedOut]);
        expect(signOutReasons, [SignOutReason.sessionExpired]);
        expect(httpClient.requestsTo('/auth/v1/logout'), isEmpty);
      },
    );

    test(
      'signs out as expired and throws when the refresh got an unknown '
      'client error',
      () async {
        await restoreExpiredSession();
        stubRejectedRefresh('unknown_code');

        await expectLater(
          () => client.signOut(scope: SignOutScope.others),
          throwsSessionsNotRevoked(
            SignOutScope.others,
            errorCode: 'unknown_code',
          ),
        );
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(signOutReasons, [SignOutReason.sessionExpired]);
        expect(httpClient.requestsTo('/auth/v1/logout'), isEmpty);
      },
    );

    test(
      'signs out as expired and throws when the expired session has no '
      'refresh token',
      () async {
        client.signInWithSession(
          Session.fromJson(
            testSessionResponseJson(accessToken: expiredAccessToken())
              ..remove('refresh_token'),
          ),
        );
        await pumpEventQueue();
        events.clear();

        await expectLater(
          () => client.signOut(scope: SignOutScope.others),
          throwsA(
            isA<AuthSessionsNotRevokedException>()
                .having((error) => error.scope, 'scope', SignOutScope.others)
                .having(
                  (error) => error.cause,
                  'cause',
                  isA<AuthSessionMissingException>(),
                ),
          ),
        );
        await pumpEventQueue();

        expect(client.currentSession, isNull);
        expect(events, [AuthChangeEvent.signedOut]);
        expect(signOutReasons, [SignOutReason.sessionExpired]);
        expect(httpClient.requests, isEmpty);
      },
    );

    test('keeps the session it refreshed to revoke', () async {
      await restoreExpiredSession();
      httpClient
        ..stubSignIn()
        ..stubSignOut();

      await client.signOut(scope: SignOutScope.others);
      await pumpEventQueue();

      final logout = httpClient.requestsTo('/auth/v1/logout').single;
      expect(
        logout.headers['authorization'],
        'Bearer ${client.currentSession?.accessToken}',
      );
      expect(client.currentSession?.isExpired, isFalse);
      expect(events, [AuthChangeEvent.tokenRefreshed]);
    });
  });
}

class _FailingRemoveStorage extends MemoryAuthAsyncStorage {
  @override
  Future<void> removeItem(String key) =>
      Future.error(StateError('Storage is unavailable'));
}
