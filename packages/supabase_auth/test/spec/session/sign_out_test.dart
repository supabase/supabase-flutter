// Spec tests for auth.session.sign_out, scaffolded from supabase/sdk.
// The sync in `packages/spec_test` adds stubs and owns the link above each
// test. Everything else is yours.

import 'dart:async';

import 'package:spec_test/spec_test.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import '../spec_support.dart';

void main() {
  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L352
  specTest(
    'auth.session.sign_out.default_scope_is_sent',
    () async {
      final device = await SpecDevice.signedIn();

      await device.auth.signOut();

      // The default scope of this SDK is local.
      expect(
        device.logoutRequests.single.url.queryParameters['scope'],
        SignOutScope.local.name,
      );
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L359
  specTest(
    'auth.session.sign_out.access_token_is_bearer',
    () async {
      final device = await SpecDevice.signedIn();
      final accessToken = device.session.accessToken;

      await device.auth.signOut(scope: SignOutScope.local);

      expect(bearerOf(device.logoutRequests.single), accessToken);
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L365
  specTest(
    'auth.session.sign_out.invalid_scope_is_rejected',
    skip: SpecSkip.notApplicable(
      'SignOutScope is an enum, so no other scope compiles',
    ),
    () {},
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L373
  specTest(
    'auth.session.sign_out.listener_throws_still_sends',
    () async {
      final device = await SpecDevice.signedIn();
      final thrown = <Object>[];
      runZonedGuarded(
        () => device.auth.onAuthStateChange.listen((state) {
          if (state.event == AuthChangeEvent.signedOut) {
            throw StateError('The listener throws');
          }
        }),
        (error, _) => thrown.add(error),
      );

      await device.auth.signOut(scope: SignOutScope.local);
      await pumpEventQueue();

      expect(thrown, hasLength(1));
      expect(device.logoutRequests, hasLength(1));
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L392
  specTest(
    'auth.session.sign_out.local_no_session',
    () => signOutWithoutSession(SignOutScope.local),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L393
  specTest(
    'auth.session.sign_out.global_no_session',
    () => signOutWithoutSession(SignOutScope.global),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L396
  specTest(
    'auth.session.sign_out.others_no_session',
    () async {
      final device = SpecDevice.onStack();

      await expectLater(
        device.auth.signOut(scope: SignOutScope.others),
        throwsA(isA<AuthSessionMissingException>()),
      );
      await pumpEventQueue();

      expect(device.network.requests, isEmpty);
      expect(device.signOutReasons, isEmpty);
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L406
  specTest(
    'auth.session.sign_out.local_removes_session_before_request',
    () async {
      final device = await SpecDevice.signedIn();
      final logout = device.holdLogoutRequest();

      final signOut = device.auth.signOut(scope: SignOutScope.local);
      await logout.reached;

      await device.expectNoSession();
      expect(device.signOutReasons, [SignOutReason.userInitiated]);

      logout.release();
      await signOut;
      await pumpEventQueue();

      expect(device.signOutReasons, hasLength(1));
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L417
  specTest(
    'auth.session.sign_out.global_removes_session_after_answer',
    () async {
      final device = await SpecDevice.signedIn();
      final session = device.session;
      final logout = device.holdLogoutRequest();

      final signOut = device.auth.signOut(scope: SignOutScope.global);
      await logout.reached;

      await device.expectSession(session);
      expect(device.signOutReasons, isEmpty);

      logout.release();
      await signOut;

      await device.expectNoSession();
      expect(device.signOutReasons, [SignOutReason.userInitiated]);
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L429
  specTest(
    'auth.session.sign_out.others_keeps_session',
    () async {
      final device = await SpecDevice.signedIn();
      final session = device.session;

      await device.auth.signOut(scope: SignOutScope.others);

      await device.expectSession(session);
      expect(device.signOutReasons, isEmpty);
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L447
  specTest(
    'auth.session.sign_out.local_clears_auth_state',
    () => signOutClearsAuthState(SignOutScope.local),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L448
  specTest(
    'auth.session.sign_out.global_clears_auth_state',
    () => signOutClearsAuthState(SignOutScope.global),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L463
  specTest(
    'auth.session.sign_out.local_user_not_found',
    () => signOutOfDeletedUser(SignOutScope.local),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L464
  specTest(
    'auth.session.sign_out.global_user_not_found',
    () => signOutOfDeletedUser(SignOutScope.global),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L467
  specTest(
    'auth.session.sign_out.others_user_not_found',
    () async {
      final device = await SpecDevice.signedIn();
      final session = device.session;
      await deleteUserOf(device);

      await device.auth.signOut(scope: SignOutScope.others);

      device.expectLogoutAnswer(403, 'user_not_found');
      await device.expectSession(session);
      expect(device.signOutReasons, isEmpty);
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L477
  specTest(
    'auth.session.sign_out.local_session_not_found',
    () async {
      final device = await deviceWithEndedSession();

      await device.auth.signOut(scope: SignOutScope.local);

      device.expectLogoutAnswer(403, 'session_not_found');
      await device.expectNoSession();
      expect(device.signOutReasons, hasLength(1));
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L495
  specTest(
    'auth.session.sign_out.global_session_not_found',
    () => signOutOfEndedSessionFails(SignOutScope.global),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L496
  specTest(
    'auth.session.sign_out.others_session_not_found',
    () => signOutOfEndedSessionFails(SignOutScope.others),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L499
  specTest(
    'auth.session.sign_out.global_session_not_found_then_local',
    () async {
      final device = await deviceWithEndedSession();
      await expectLater(
        device.auth.signOut(scope: SignOutScope.global),
        throwsA(serverError(403, 'session_not_found')),
      );

      await device.auth.signOut(scope: SignOutScope.local);

      await device.expectNoSession();
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L508
  specTest(
    'auth.session.sign_out.local_user_banned',
    () async {
      final device = await SpecDevice.signedIn();
      await banUserOf(device);

      await expectLater(
        device.auth.signOut(scope: SignOutScope.local),
        throwsA(serverError(403, 'user_banned')),
      );

      await device.expectNoSession();
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L525
  specTest(
    'auth.session.sign_out.global_user_banned',
    () => signOutOfBannedUserKeepsSession(SignOutScope.global),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L526
  specTest(
    'auth.session.sign_out.others_user_banned',
    () => signOutOfBannedUserKeepsSession(SignOutScope.others),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L540
  specTest(
    'auth.session.sign_out.local_403_bad_jwt',
    mock: true,
    () => localSignOutFailsOnLogoutAnswer(403, 'bad_jwt'),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L541
  specTest(
    'auth.session.sign_out.local_400_bad_jwt',
    mock: true,
    () => localSignOutFailsOnLogoutAnswer(400, 'bad_jwt'),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L542
  specTest(
    'auth.session.sign_out.local_401_no_authorization',
    mock: true,
    () => localSignOutFailsOnLogoutAnswer(401, 'no_authorization'),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L543
  specTest(
    'auth.session.sign_out.local_404',
    mock: true,
    () => localSignOutFailsOnLogoutAnswer(404),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L544
  specTest(
    'auth.session.sign_out.local_500',
    mock: true,
    () => localSignOutFailsOnLogoutAnswer(500),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L557
  specTest(
    'auth.session.sign_out.global_403_bad_jwt',
    mock: true,
    () =>
        signOutKeepsSessionOnLogoutAnswer(SignOutScope.global, 403, 'bad_jwt'),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L558
  specTest(
    'auth.session.sign_out.global_400_bad_jwt',
    mock: true,
    () =>
        signOutKeepsSessionOnLogoutAnswer(SignOutScope.global, 400, 'bad_jwt'),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L559
  specTest(
    'auth.session.sign_out.global_401_no_authorization',
    mock: true,
    () => signOutKeepsSessionOnLogoutAnswer(
      SignOutScope.global,
      401,
      'no_authorization',
    ),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L560
  specTest(
    'auth.session.sign_out.global_404',
    mock: true,
    () => signOutKeepsSessionOnLogoutAnswer(SignOutScope.global, 404),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L561
  specTest(
    'auth.session.sign_out.global_500',
    mock: true,
    () => signOutKeepsSessionOnLogoutAnswer(SignOutScope.global, 500),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L565
  specTest(
    'auth.session.sign_out.others_403_bad_jwt',
    mock: true,
    () =>
        signOutKeepsSessionOnLogoutAnswer(SignOutScope.others, 403, 'bad_jwt'),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L566
  specTest(
    'auth.session.sign_out.others_400_bad_jwt',
    mock: true,
    () =>
        signOutKeepsSessionOnLogoutAnswer(SignOutScope.others, 400, 'bad_jwt'),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L567
  specTest(
    'auth.session.sign_out.others_401_no_authorization',
    mock: true,
    () => signOutKeepsSessionOnLogoutAnswer(
      SignOutScope.others,
      401,
      'no_authorization',
    ),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L568
  specTest(
    'auth.session.sign_out.others_404',
    mock: true,
    () => signOutKeepsSessionOnLogoutAnswer(SignOutScope.others, 404),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L569
  specTest(
    'auth.session.sign_out.others_500',
    mock: true,
    () => signOutKeepsSessionOnLogoutAnswer(SignOutScope.others, 500),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L572
  specTest(
    'auth.session.sign_out.local_network_failure',
    mock: true,
    () async {
      final device = await SpecDevice.signedInMocked();
      device.failLogout();

      await expectLater(
        device.auth.signOut(scope: SignOutScope.local),
        throwsA(networkError),
      );

      await device.expectNoSession();
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L590
  specTest(
    'auth.session.sign_out.global_network_failure',
    mock: true,
    () => signOutKeepsSessionOnNetworkFailure(SignOutScope.global),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L591
  specTest(
    'auth.session.sign_out.others_network_failure',
    mock: true,
    () => signOutKeepsSessionOnNetworkFailure(SignOutScope.others),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L594
  specTest(
    'auth.session.sign_out.global_retry_after_failure',
    mock: true,
    () async {
      final device = await SpecDevice.signedInMocked();
      device
        ..answerLogout(204)
        ..answerLogout(500, times: 1);

      await expectLater(
        device.auth.signOut(scope: SignOutScope.global),
        throwsA(serverError(500)),
      );
      await device.auth.signOut(scope: SignOutScope.global);

      await device.expectNoSession();
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L605
  specTest(
    'auth.session.sign_out.local_expired_token',
    () async {
      final device = await SpecDevice.signedIn();
      await device.expireAccessToken();

      await device.auth.signOut(scope: SignOutScope.local);

      expect(device.refreshRequests, hasLength(1));
      expect(
        bearerOf(device.logoutRequests.single),
        device.refreshedSession.accessToken,
      );
      await device.expectNoSession();
      expect(device.events, [AuthChangeEvent.signedOut]);
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L616
  specTest(
    'auth.session.sign_out.global_expired_token',
    mock: true,
    () async {
      final device = await SpecDevice.signedInMocked();
      await device.expireAccessToken();
      final newSession = device.answerRefreshWithNewSession();
      device.answerLogout(500);

      await expectLater(
        device.auth.signOut(scope: SignOutScope.global),
        throwsA(serverError(500)),
      );

      expect(
        bearerOf(device.logoutRequests.single),
        newSession.accessToken,
      );
      await device.expectSession(newSession);
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L627
  specTest(
    'auth.session.sign_out.others_expired_token',
    () async {
      final device = await SpecDevice.signedIn();
      await device.expireAccessToken();

      await device.auth.signOut(scope: SignOutScope.others);

      final refreshed = device.refreshedSession;
      expect(bearerOf(device.logoutRequests.single), refreshed.accessToken);
      await device.expectSession(refreshed);
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L639
  specTest(
    'auth.session.sign_out.local_refresh_token_not_found',
    () async {
      final device = await deviceWithEndedSession();
      await device.expireAccessToken();

      await device.auth.signOut(scope: SignOutScope.local);

      device.expectRefreshAnswer(400, 'refresh_token_not_found');
      expect(device.logoutRequests, isEmpty);
      await device.expectNoSession();
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L649
  specTest(
    'auth.session.sign_out.global_refresh_token_not_found',
    () async {
      final device = await deviceWithEndedSession();
      await device.expireAccessToken();

      await expectSignOutRemovesSessionOnRejectedRefresh(
        device,
        SignOutScope.global,
        serverError(400, 'refresh_token_not_found'),
      );

      device.expectRefreshAnswer(400, 'refresh_token_not_found');
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L660
  specTest(
    'auth.session.sign_out.others_refresh_token_not_found',
    () async {
      final device = await deviceWithEndedSession();
      await device.expireAccessToken();

      await expectSignOutRemovesSessionOnRejectedRefresh(
        device,
        SignOutScope.others,
        serverError(400, 'refresh_token_not_found'),
      );

      device.expectRefreshAnswer(400, 'refresh_token_not_found');
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L675
  specTest(
    'auth.session.sign_out.local_refresh_session_expired',
    () async {
      final device = await SpecDevice.signedIn();
      await letSessionTimeOut();
      await device.expireAccessToken();

      await device.auth.signOut(scope: SignOutScope.local);

      device.expectRefreshAnswer(400, 'session_expired');
      expect(device.logoutRequests, isEmpty);
      await device.expectNoSession();
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L686
  specTest(
    'auth.session.sign_out.global_refresh_session_expired',
    () async {
      final device = await SpecDevice.signedIn();
      await letSessionTimeOut();
      await device.expireAccessToken();

      await expectSignOutRemovesSessionOnRejectedRefresh(
        device,
        SignOutScope.global,
        serverError(400, 'session_expired'),
      );

      device.expectRefreshAnswer(400, 'session_expired');
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L698
  specTest(
    'auth.session.sign_out.others_refresh_session_expired',
    () async {
      final device = await SpecDevice.signedIn();
      await letSessionTimeOut();
      await device.expireAccessToken();

      await expectSignOutRemovesSessionOnRejectedRefresh(
        device,
        SignOutScope.others,
        serverError(400, 'session_expired'),
      );

      device.expectRefreshAnswer(400, 'session_expired');
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L714
  specTest(
    'auth.session.sign_out.local_refresh_token_already_used',
    () async {
      final device = await SpecDevice.signedIn();
      await refreshTwiceOnSecondClient(device);
      await device.expireAccessToken();

      await expectLater(
        device.auth.signOut(scope: SignOutScope.local),
        throwsA(serverError(400, 'refresh_token_already_used')),
      );

      expect(device.logoutRequests, isEmpty);
      await device.expectNoSession();
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L725
  specTest(
    'auth.session.sign_out.global_refresh_token_already_used',
    () async {
      final device = await SpecDevice.signedIn();
      await refreshTwiceOnSecondClient(device);
      await device.expireAccessToken();

      await expectSignOutRemovesSessionOnRejectedRefresh(
        device,
        SignOutScope.global,
        serverError(400, 'refresh_token_already_used'),
      );

      device.expectRefreshAnswer(400, 'refresh_token_already_used');
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L737
  specTest(
    'auth.session.sign_out.others_refresh_token_already_used',
    () async {
      final device = await SpecDevice.signedIn();
      await refreshTwiceOnSecondClient(device);
      await device.expireAccessToken();

      await expectSignOutRemovesSessionOnRejectedRefresh(
        device,
        SignOutScope.others,
        serverError(400, 'refresh_token_already_used'),
      );

      device.expectRefreshAnswer(400, 'refresh_token_already_used');
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L753
  specTest(
    'auth.session.sign_out.local_refresh_session_not_found',
    mock: true,
    () async {
      final device = await SpecDevice.signedInMocked();
      await device.expireAccessToken();
      device.answerRefresh(400, errorCode: 'session_not_found');

      await device.auth.signOut(scope: SignOutScope.local);

      expect(device.logoutRequests, isEmpty);
      await device.expectNoSession();
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L774
  specTest(
    'auth.session.sign_out.local_refresh_429',
    mock: true,
    () => localSignOutFailsOnRefreshFailure(429, 'over_request_rate_limit'),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L775
  specTest(
    'auth.session.sign_out.local_refresh_500',
    mock: true,
    () => localSignOutFailsOnRefreshFailure(500),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L776
  specTest(
    'auth.session.sign_out.local_refresh_network_failure',
    mock: true,
    () => localSignOutFailsOnRefreshFailure(networkFailure),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L791
  specTest(
    'auth.session.sign_out.global_refresh_session_not_found',
    mock: true,
    () => signOutRemovesSessionOnRefreshAnswer(
      SignOutScope.global,
      400,
      'session_not_found',
    ),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L792
  specTest(
    'auth.session.sign_out.global_refresh_429',
    mock: true,
    // The SDK takes a rate limit for a failure that passes: it keeps the
    // session and throws the 429, where the spec removes the session.
    skip: SpecSkip.pending('TODO: issue for the session kept on a 429 refresh'),
    () => signOutRemovesSessionOnRefreshAnswer(
      SignOutScope.global,
      429,
      'over_request_rate_limit',
    ),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L807
  specTest(
    'auth.session.sign_out.others_refresh_session_not_found',
    mock: true,
    () => signOutRemovesSessionOnRefreshAnswer(
      SignOutScope.others,
      400,
      'session_not_found',
    ),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L808
  specTest(
    'auth.session.sign_out.others_refresh_429',
    mock: true,
    // The SDK takes a rate limit for a failure that passes: it keeps the
    // session and throws the 429, where the spec removes the session.
    skip: SpecSkip.pending('TODO: issue for the session kept on a 429 refresh'),
    () => signOutRemovesSessionOnRefreshAnswer(
      SignOutScope.others,
      429,
      'over_request_rate_limit',
    ),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L822
  specTest(
    'auth.session.sign_out.global_refresh_500',
    mock: true,
    () => signOutKeepsSessionOnRefreshFailure(SignOutScope.global, 500),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L823
  specTest(
    'auth.session.sign_out.global_refresh_network_failure',
    mock: true,
    () => signOutKeepsSessionOnRefreshFailure(
      SignOutScope.global,
      networkFailure,
    ),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L824
  specTest(
    'auth.session.sign_out.others_refresh_500',
    mock: true,
    () => signOutKeepsSessionOnRefreshFailure(SignOutScope.others, 500),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L825
  specTest(
    'auth.session.sign_out.others_refresh_network_failure',
    mock: true,
    () => signOutKeepsSessionOnRefreshFailure(
      SignOutScope.others,
      networkFailure,
    ),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L839
  specTest(
    'auth.session.sign_out.local_refresh_in_flight',
    () => refreshInFlightDoesNotRestoreSession(SignOutScope.local),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L840
  specTest(
    'auth.session.sign_out.global_refresh_in_flight',
    () => refreshInFlightDoesNotRestoreSession(SignOutScope.global),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L843
  specTest(
    'auth.session.sign_out.global_refresh_during_logout',
    () async {
      final device = await SpecDevice.signedIn();
      final logout = device.holdLogoutRequest();

      final signOut = device.auth.signOut(scope: SignOutScope.global);
      await logout.reached;
      // The refresh is over before the logout request goes on, so the client
      // holds a refreshed session when the server answers the logout.
      await device.auth.refreshSession();
      final refreshed = device.refreshedSession;
      await device.expectSession(refreshed);
      logout.release();
      await signOut;

      await device.expectNoSession();
      expect(device.signOutReasons, hasLength(1));
    },
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L862
  specTest(
    'auth.session.sign_out.local_ends_only_this_session',
    () => signOutOnOneOfTwoDevices(SignOutScope.local, endsTheOther: false),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L863
  specTest(
    'auth.session.sign_out.global_ends_every_session',
    () => signOutOnOneOfTwoDevices(SignOutScope.global, endsTheOther: true),
  );

  // https://github.com/supabase/sdk/blob/9066f3ff4f7bd6cb848412f9cbdc8cc2de85453a/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L866
  specTest(
    'auth.session.sign_out.others_ends_every_other_session',
    () async {
      final first = await SpecDevice.signedIn();
      final second = await first.signedInOnSecondDevice();

      await first.auth.signOut(scope: SignOutScope.others);

      await expectLater(
        second.auth.refreshSession(),
        throwsA(isA<AuthException>()),
      );
      await first.auth.refreshSession();
    },
  );

  // spec-tests-insert: new stubs go above this line
}

/// "A user signed in on two devices. The second device has signed out with
/// scope others." Returns the first device, whose session the server ended.
Future<SpecDevice> deviceWithEndedSession() async {
  final first = await SpecDevice.signedIn();
  final second = await first.signedInOnSecondDevice();
  await second.auth.signOut(scope: SignOutScope.others);
  return first;
}

/// The token refresh of [device] fails with [statusCode] and [errorCode], or
/// with a network failure when [statusCode] is [networkFailure]. Returns what
/// matches the refresh error.
Matcher failRefreshOf(SpecDevice device, int? statusCode, [String? errorCode]) {
  if (statusCode == null) {
    device.failRefresh();
    return networkError;
  }
  device.answerRefresh(statusCode, errorCode: errorCode);
  return serverError(statusCode, errorCode);
}

/// What a sign-out with [scope] global or others does when the server rejects
/// its token refresh with [refreshError]: the call fails with the refresh
/// error, no logout request is sent, no session is stored, and the sign-out
/// event is emitted once. Its reason is user-initiated under global, and
/// session-expired under others.
Future<void> expectSignOutRemovesSessionOnRejectedRefresh(
  SpecDevice device,
  SignOutScope scope,
  Matcher refreshError,
) async {
  await expectLater(
    device.auth.signOut(scope: scope),
    throwsA(sessionsNotRevoked(scope, refreshError)),
  );

  expect(device.logoutRequests, isEmpty);
  await device.expectNoSession();
  expect(device.signOutReasons, [
    scope == SignOutScope.global
        ? SignOutReason.userInitiated
        : SignOutReason.sessionExpired,
  ]);
}

/// Sign-out without a stored session succeeds under [scope].
Future<void> signOutWithoutSession(SignOutScope scope) async {
  final device = SpecDevice.onStack();
  await device.startPkceSignIn();

  await device.auth.signOut(scope: scope);
  await pumpEventQueue();

  expect(device.network.requests, isEmpty);
  await device.expectNoPkceVerifier();
  expect(device.signOutReasons, hasLength(1));
}

/// Sign-out with [scope] clears all stored auth state.
Future<void> signOutClearsAuthState(SignOutScope scope) async {
  final device = await SpecDevice.signedIn();
  await device.startPkceSignIn();

  await device.auth.signOut(scope: scope);

  await device.expectNoSession();
  await device.expectNoPkceVerifier();
  // This SDK stores no copy of the user object next to the session, so
  // nothing of the user is left once the storage is empty.
  expect(device.storage.items, isEmpty);
}

/// A deleted user is already signed out under [scope].
Future<void> signOutOfDeletedUser(SignOutScope scope) async {
  final device = await SpecDevice.signedIn();
  await deleteUserOf(device);

  await device.auth.signOut(scope: scope);

  device.expectLogoutAnswer(403, 'user_not_found');
  await device.expectNoSession();
  expect(device.signOutReasons, hasLength(1));
}

/// Sign-out with [scope] fails when another device ended the session.
Future<void> signOutOfEndedSessionFails(SignOutScope scope) async {
  final device = await deviceWithEndedSession();
  final session = device.session;

  await expectLater(
    device.auth.signOut(scope: scope),
    throwsA(serverError(403, 'session_not_found')),
  );

  await device.expectSession(session);
  expect(device.signOutReasons, isEmpty);
}

/// Sign-out with [scope] of a banned user keeps the session.
Future<void> signOutOfBannedUserKeepsSession(SignOutScope scope) async {
  final device = await SpecDevice.signedIn();
  final session = device.session;
  await banUserOf(device);

  await expectLater(
    device.auth.signOut(scope: scope),
    throwsA(serverError(403, 'user_banned')),
  );

  await device.expectSession(session);
  expect(device.signOutReasons, isEmpty);
}

/// Local sign-out stays signed out when logout answers [statusCode], with
/// [errorCode] when the answer has one.
Future<void> localSignOutFailsOnLogoutAnswer(
  int statusCode, [
  String? errorCode,
]) async {
  final device = await SpecDevice.signedInMocked();
  device.answerLogout(statusCode, errorCode: errorCode);

  await expectLater(
    device.auth.signOut(scope: SignOutScope.local),
    throwsA(serverError(statusCode, errorCode)),
  );

  await device.expectNoSession();
}

/// Sign-out with [scope] keeps the session when logout answers [statusCode],
/// with [errorCode] when the answer has one.
Future<void> signOutKeepsSessionOnLogoutAnswer(
  SignOutScope scope,
  int statusCode, [
  String? errorCode,
]) async {
  final device = await SpecDevice.signedInMocked();
  final session = device.session;
  device.answerLogout(statusCode, errorCode: errorCode);

  await expectLater(
    device.auth.signOut(scope: scope),
    throwsA(serverError(statusCode, errorCode)),
  );

  await device.expectSession(session);
  expect(device.signOutReasons, isEmpty);
}

/// Sign-out with [scope] keeps the session on a network failure.
Future<void> signOutKeepsSessionOnNetworkFailure(SignOutScope scope) async {
  final device = await SpecDevice.signedInMocked();
  final session = device.session;
  device.failLogout();

  await expectLater(
    device.auth.signOut(scope: scope),
    throwsA(networkError),
  );

  await device.expectSession(session);
  expect(device.signOutReasons, isEmpty);
}

/// Local sign-out stays signed out when the refresh fails with [statusCode]
/// and [errorCode], or with a network failure.
Future<void> localSignOutFailsOnRefreshFailure(
  int? statusCode, [
  String? errorCode,
]) async {
  final device = await SpecDevice.signedInMocked();
  await device.expireAccessToken();
  final refreshError = failRefreshOf(device, statusCode, errorCode);

  await expectLater(
    device.auth.signOut(scope: SignOutScope.local),
    throwsA(refreshError),
  );

  expect(device.logoutRequests, isEmpty);
  await device.expectNoSession();
}

/// Sign-out with [scope] global or others removes the session on the refresh
/// answer [statusCode] [errorCode].
Future<void> signOutRemovesSessionOnRefreshAnswer(
  SignOutScope scope,
  int statusCode,
  String errorCode,
) async {
  final device = await SpecDevice.signedInMocked();
  await device.expireAccessToken();
  device.answerRefresh(statusCode, errorCode: errorCode);

  await expectSignOutRemovesSessionOnRejectedRefresh(
    device,
    scope,
    serverError(statusCode, errorCode),
  );
}

/// Sign-out with [scope] global or others keeps the session if the refresh
/// fails with [statusCode], or with a network failure.
Future<void> signOutKeepsSessionOnRefreshFailure(
  SignOutScope scope,
  int? statusCode,
) async {
  final device = await SpecDevice.signedInMocked();
  await device.expireAccessToken();
  final session = device.session;
  final refreshError = failRefreshOf(device, statusCode);

  await expectLater(
    device.auth.signOut(scope: scope),
    throwsA(refreshError),
  );

  expect(device.logoutRequests, isEmpty);
  await device.expectSession(session);
}

/// A token refresh in flight does not restore the session under [scope].
Future<void> refreshInFlightDoesNotRestoreSession(SignOutScope scope) async {
  final device = await SpecDevice.signedIn();
  final answer = device.holdRefreshAnswer();
  final refresh = settled(device.auth.refreshSession());
  await answer.reached;
  expect(device.refreshAnswers.single.statusCode, 200);

  final signOut = device.auth.signOut(scope: scope);
  answer.release();
  await signOut;
  await refresh;

  await device.expectNoSession();
}

/// Sign-out with [scope] on one of two devices. A token refresh on the second
/// device then fails when the sign-out [endsTheOther] session, and succeeds
/// when it does not.
Future<void> signOutOnOneOfTwoDevices(
  SignOutScope scope, {
  required bool endsTheOther,
}) async {
  final first = await SpecDevice.signedIn();
  final second = await first.signedInOnSecondDevice();

  await first.auth.signOut(scope: scope);

  if (endsTheOther) {
    await expectLater(
      second.auth.refreshSession(),
      throwsA(isA<AuthException>()),
    );
  } else {
    await second.auth.refreshSession();
  }
}
