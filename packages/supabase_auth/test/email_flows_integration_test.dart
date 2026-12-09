@Tags(['integration'])
library;

import 'package:dotenv/dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'local_mail.dart';
import 'utils.dart';

void main() {
  final env = DotEnv()..load();
  final authUrl = getAuthUrl(env);
  final anonToken = getAnonToken(env);
  const redirectTo = 'http://localhost:9999/welcome';

  AuthClient createClient(AuthFlowType flowType) {
    final client = AuthClient(
      url: authUrl,
      headers: {'Authorization': 'Bearer $anonToken', 'apikey': anonToken},
      asyncStorage: TestAsyncStorage(),
      flowType: flowType,
      acceptImplicitTokens: flowType == AuthFlowType.implicit,
      autoRefreshToken: false,
    );
    addTearDown(client.dispose);
    return client;
  }

  /// Collects the events [client] emits from now on, without the initial
  /// session.
  Future<List<AuthChangeEvent>> eventsOf(AuthClient client) async {
    final events = <AuthChangeEvent>[];
    final subscription = client.onAuthStateChange.listen(
      (state) => events.add(state.event),
    );
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    events.clear();
    return events;
  }

  setUp(() async {
    final response = await http.post(
      Uri.parse(resetAuthDataUrl),
      headers: {
        'apikey': getServiceRoleToken(env),
        'Authorization': 'Bearer ${getServiceRoleToken(env)}',
      },
    );
    if (response.body.isNotEmpty) throw response.body;
    await deleteAllMail();
  });

  for (final flowType in AuthFlowType.values) {
    group('with the ${flowType.name} flow', () {
      test('a magic link signs the user in', () async {
        final client = createClient(flowType);
        final events = await eventsOf(client);

        await client.signInWithOtp(
          email: email1,
          emailRedirectTo: redirectTo,
          shouldCreateUser: false,
        );
        final redirect = await openMailedAuthLink(authUrl, email1);
        expect(redirect.toString(), startsWith(redirectTo));

        final result = await client.getSessionFromUrl(redirect);

        expect(
          result,
          isA<AuthSessionUrlResponse>()
              .having(
                (response) => response.redirectType,
                'redirectType',
                AuthRedirectType.signIn,
              )
              .having(
                (response) => response.session.user.id,
                'user id',
                userId1,
              ),
        );
        expect(client.currentUser?.id, userId1);
        await pumpEventQueue();
        expect(events, [AuthChangeEvent.signedIn]);
      });

      test('a magic link signs up a new user', () async {
        final client = createClient(flowType);
        final email = getNewEmail();

        await client.signInWithOtp(email: email, emailRedirectTo: redirectTo);
        final redirect = await openMailedAuthLink(authUrl, email);
        final result = await client.getSessionFromUrl(redirect);

        expect(
          result,
          isA<AuthSessionUrlResponse>().having(
            (response) => response.session.user.email,
            'email',
            email,
          ),
        );
      });

      test(
        'a password recovery link lets the user set a new password',
        () async {
          final client = createClient(flowType);
          final events = await eventsOf(client);

          await client.resetPasswordForEmail(email1, redirectTo: redirectTo);
          final redirect = await openMailedAuthLink(authUrl, email1);
          final result = await client.getSessionFromUrl(redirect);

          expect(
            result,
            isA<AuthSessionUrlResponse>()
                .having(
                  (response) => response.redirectType,
                  'redirectType',
                  AuthRedirectType.passwordRecovery,
                )
                .having(
                  (response) => response.session.user.id,
                  'user id',
                  userId1,
                ),
          );
          await pumpEventQueue();
          expect(events, [AuthChangeEvent.passwordRecovery]);

          const newPassword = 'new-secret';
          await client.updateUser(UserAttributes(password: newPassword));
          await client.signOut();

          final session = await client.signInWithPassword(
            email: email1,
            password: newPassword,
          );
          expect(session.user.id, userId1);
        },
      );

      test('an email change link confirms the new address', () async {
        final client = createClient(flowType);
        await client.signInWithPassword(email: email1, password: password);
        final events = await eventsOf(client);
        final newEmail = getNewEmail();

        final updated = await client.updateUser(
          UserAttributes(email: newEmail),
          emailRedirectTo: redirectTo,
        );
        expect(updated.user?.newEmail, newEmail);

        final result = await client.getSessionFromUrl(
          await openMailedAuthLink(authUrl, newEmail),
        );
        expect(
          result,
          isA<AuthSessionUrlResponse>()
              .having(
                (response) => response.redirectType,
                'redirectType',
                AuthRedirectType.emailChange,
              )
              .having(
                (response) => response.session.user.email,
                'email',
                newEmail,
              ),
        );
        expect((await client.getUser()).user?.email, newEmail);
        await pumpEventQueue();
        expect(events, [
          AuthChangeEvent.userUpdated,
          AuthChangeEvent.userUpdated,
        ]);
      });
    });
  }

  test('a used magic link is rejected', () async {
    final client = createClient(AuthFlowType.implicit);

    await client.signInWithOtp(
      email: email1,
      emailRedirectTo: redirectTo,
      shouldCreateUser: false,
    );
    final link = await waitForAuthLink(authUrl, email1);
    await client.getSessionFromUrl(await followAuthLink(link));
    await client.signOut();

    await expectLater(
      client.getSessionFromUrl(await followAuthLink(link)),
      throwsA(
        isA<AuthException>().having(
          (exception) => exception.errorCode,
          'errorCode',
          ErrorCode.otpExpired.code,
        ),
      ),
    );
  });
}
