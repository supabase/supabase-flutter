import 'dart:async';

import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'mocks/otp_mock_client.dart';
import 'utils.dart';

void main() {
  const testPhone = '+11234567890';
  const testEmail = 'test@example.com';
  const testUserId = 'mock-user-id-123';
  const testPassword = 'password123';

  group('Basic OTP and Phone Authentication', () {
    late AuthClient client;
    late OtpMockClient mockClient;
    late TestAsyncStorage asyncStorage;

    setUp(() {
      mockClient = OtpMockClient(
        phoneNumber: testPhone,
        email: testEmail,
        userId: testUserId,
      );

      asyncStorage = TestAsyncStorage();

      client = AuthClient(
        url: 'https://example.com',
        httpClient: mockClient,
        asyncStorage: asyncStorage,
      );
    });

    test('signInWithOtp() with phone number', () async {
      await client.signInWithOtp(phone: testPhone);
      // This test passes if no exceptions are thrown
      expect(
        client.currentSession,
        isNull,
      ); // No session should be set yet as OTP is not verified
    });

    test('signInWithOtp() returns the message id for a phone', () async {
      final response = await client.signInWithOtp(phone: testPhone);

      expect(response.messageId, 'mock-message-id-phone');
    });

    test('signInWithOtp() returns no message id for an email', () async {
      final response = await client.signInWithOtp(email: testEmail);

      expect(response.messageId, isNull);
    });

    test('signInWithOtp() with email', () async {
      await client.signInWithOtp(email: testEmail);
      // This test passes if no exceptions are thrown
      expect(
        client.currentSession,
        isNull,
      ); // No session should be set yet as OTP is not verified
    });

    test('signInWithOtp() with phone number and custom data', () async {
      await client.signInWithOtp(
        phone: testPhone,
        shouldCreateUser: true,
        data: {'name': 'Test User'},
      );
      // This test passes if no exceptions are thrown
      expect(
        client.currentSession,
        isNull,
      ); // No session should be set yet as OTP is not verified
    });

    test('signInWithOtp() without email or phone should throw', () async {
      await expectLater(
        client.signInWithOtp(),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('You must provide either an email, phone number'),
          ),
        ),
      );
    });

    test('verifyOTP() with phone number', () async {
      final response = await client.verifyOTP(
        phone: testPhone,
        token: '123456',
        type: OtpType.sms,
      );

      expect(response.session, isNotNull);
      expect(response.user, isNotNull);
      expect(response.user?.phone, testPhone);

      // Verify session was set
      expect(client.currentSession, isNotNull);
      expect(client.currentUser, isNotNull);
      expect(client.currentUser?.phone, testPhone);
    });

    test('verifyOTP() with email', () async {
      final response = await client.verifyOTP(
        email: testEmail,
        token: '123456',
        type: OtpType.email,
      );

      expect(response.session, isNotNull);
      expect(response.user, isNotNull);
      expect(response.user?.email, testEmail);

      // Verify session was set
      expect(client.currentSession, isNotNull);
      expect(client.currentUser, isNotNull);
      expect(client.currentUser?.email, testEmail);
    });

    test('verifyOTP() with recovery type', () async {
      final response = await client.verifyOTP(
        email: testEmail,
        token: '123456',
        type: OtpType.recovery,
      );

      expect(response.session, isNotNull);
      expect(response.user, isNotNull);

      // Verify session was set
      expect(client.currentSession, isNotNull);
      expect(client.currentUser, isNotNull);
    });

    test('verifyOTP() emits signedIn for a sign in type', () async {
      final emittedEvent = _nextEvent(client);

      await client.verifyOTP(
        email: testEmail,
        token: '123456',
        type: OtpType.email,
      );

      expect(await emittedEvent, AuthChangeEvent.signedIn);
    });

    test('verifyOTP() emits passwordRecovery for the recovery type', () async {
      final emittedEvent = _nextEvent(client);

      await client.verifyOTP(
        email: testEmail,
        token: '123456',
        type: OtpType.recovery,
      );

      expect(await emittedEvent, AuthChangeEvent.passwordRecovery);
    });

    test('verifyOTP() with tokenHash', () async {
      final response = await client.verifyOTP(
        tokenHash: 'mock-token-hash',
        token: '123456',
        type: OtpType.email,
      );

      expect(response.session, isNotNull);
      expect(response.user, isNotNull);

      // Verify session was set
      expect(client.currentSession, isNotNull);
      expect(client.currentUser, isNotNull);
    });

    test('verifyOTP() with recovery type and tokenHash', () async {
      // Recovery type with tokenHash should only include tokenHash and type
      final response = await client.verifyOTP(
        tokenHash: 'mock-token-hash',
        type: OtpType.recovery,
      );

      expect(response.session, isNotNull);
      expect(response.user, isNotNull);

      // Verify session was set
      expect(client.currentSession, isNotNull);
      expect(client.currentUser, isNotNull);
    });

    test(
      'verifyOTP() with recovery type and tokenHash should reject email/phone',
      () async {
        // Recovery type with tokenHash should not accept email/phone
        await expectLater(
          client.verifyOTP(
            email: testEmail,
            tokenHash: 'mock-token-hash',
            type: OtpType.recovery,
          ),
          throwsA(
            isA<AssertionError>().having(
              (e) => e.toString(),
              'toString()',
              contains(
                'For recovery type with tokenHash, only tokenHash and type '
                'should be provided',
              ),
            ),
          ),
        );
      },
    );

    test('verifyOTP() without token should throw', () async {
      await expectLater(
        client.verifyOTP(
          email: testEmail,
          type: OtpType.email,
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('signUp() with phone number', () async {
      final response = await client.signUp(
        phone: testPhone,
        password: testPassword,
        data: {'name': 'Test User'},
      );

      expect(response.session, isNotNull);
      expect(response.user, isNotNull);
      expect(response.user?.phone, testPhone);
      expect(response.user?.userMetadata['name'], 'Test User');

      // Verify session was set
      expect(client.currentSession, isNotNull);
      expect(client.currentUser, isNotNull);
      expect(client.currentUser?.phone, testPhone);
    });

    test('signUp() with phone number and specific channel', () async {
      final response = await client.signUp(
        phone: testPhone,
        password: testPassword,
        channel: OtpChannel.whatsapp,
      );

      expect(response.session, isNotNull);
      expect(response.user, isNotNull);
    });

    test('signInWithPassword() with phone number', () async {
      final session = await client.signInWithPassword(
        phone: testPhone,
        password: testPassword,
      );

      expect(session.user.phone, testPhone);

      // Verify session was set
      expect(client.currentSession, isNotNull);
      expect(client.currentUser, isNotNull);
      expect(client.currentUser?.phone, testPhone);
    });

    test('reauthenticate() completes successfully', () async {
      await client.signInWithPassword(
        phone: testPhone,
        password: testPassword,
      );

      expect(client.reauthenticate(), completes);
    });

    test('reauthenticate() throws when no session', () async {
      await expectLater(
        client.reauthenticate(),
        throwsA(isA<AuthSessionMissingException>()),
      );
    });

    test('resend() with phone type', () async {
      final response = await client.resend(
        phone: testPhone,
        type: OtpType.sms,
      );

      expect(response, isA<ResendResponse>());
    });

    test('resend() parses the message id from the response', () async {
      final response = await client.resend(
        phone: testPhone,
        type: OtpType.sms,
      );

      expect(response.messageId, 'mock-message-id-resend');
    });

    test('resend() with email type', () async {
      final response = await client.resend(
        email: testEmail,
        type: OtpType.signup,
      );

      expect(response, isA<ResendResponse>());
    });

    test('resend() with phone_change type', () async {
      final response = await client.resend(
        phone: testPhone,
        type: OtpType.phoneChange,
      );

      expect(response, isA<ResendResponse>());
    });

    test('resend() with email_change type', () async {
      final response = await client.resend(
        email: testEmail,
        type: OtpType.emailChange,
      );

      expect(response, isA<ResendResponse>());
    });

    test('resend() with email in PKCE flow includes code challenge', () async {
      await client.resend(
        email: testEmail,
        type: OtpType.signup,
      );

      expect(mockClient.lastResendBody?['code_challenge'], isNotNull);
      expect(mockClient.lastResendBody?['code_challenge_method'], 's256');
    });

    test('resend() with phone does not include code challenge', () async {
      await client.resend(
        phone: testPhone,
        type: OtpType.sms,
      );

      expect(mockClient.lastResendBody?.containsKey('code_challenge'), isFalse);
      expect(
        mockClient.lastResendBody?.containsKey('code_challenge_method'),
        isFalse,
      );
    });

    test('resend() with email in implicit flow omits code challenge', () async {
      final implicitClient = AuthClient(
        url: 'https://example.com',
        httpClient: mockClient,
        asyncStorage: asyncStorage,
        flowType: AuthFlowType.implicit,
      );

      await implicitClient.resend(
        email: testEmail,
        type: OtpType.signup,
      );

      expect(mockClient.lastResendBody?['code_challenge'], isNull);
      expect(mockClient.lastResendBody?['code_challenge_method'], isNull);
    });

    test(
      'updateUser() with email in PKCE flow includes code challenge',
      () async {
        await client.verifyOTP(
          phone: testPhone,
          token: '123456',
          type: OtpType.sms,
        );

        await client.updateUser(UserAttributes(email: testEmail));

        expect(mockClient.lastUpdateUserBody?['code_challenge'], isNotNull);
        expect(mockClient.lastUpdateUserBody?['code_challenge_method'], 's256');
      },
    );

    // Regression test for
    // https://github.com/supabase/supabase-flutter/issues/1398
    //
    // The event name is persisted alongside the code verifier so that
    // exchangeCodeForSession knows the code came from an email change and can
    // emit userUpdated instead of signedIn.
    test(
      'updateUser() with email stores the userUpdated event name',
      () async {
        await client.verifyOTP(
          phone: testPhone,
          token: '123456',
          type: OtpType.sms,
        );

        await client.updateUser(UserAttributes(email: testEmail));

        final storedVerifier = await asyncStorage.getItem(
          '${client.storageKey}-code-verifier',
        );
        expect(
          storedVerifier?.split('/').last,
          AuthChangeEvent.userUpdated.name,
        );
      },
    );

    test('updateUser() without email omits code challenge', () async {
      await client.verifyOTP(
        phone: testPhone,
        token: '123456',
        type: OtpType.sms,
      );

      await client.updateUser(UserAttributes(data: {'name': 'Test User'}));

      expect(
        mockClient.lastUpdateUserBody?.containsKey('code_challenge'),
        isFalse,
      );
      expect(
        mockClient.lastUpdateUserBody?.containsKey('code_challenge_method'),
        isFalse,
      );
    });

    test(
      'updateUser() with email in implicit flow omits code challenge',
      () async {
        final implicitClient = AuthClient(
          url: 'https://example.com',
          httpClient: mockClient,
          asyncStorage: asyncStorage,
          flowType: AuthFlowType.implicit,
        );

        await implicitClient.verifyOTP(
          phone: testPhone,
          token: '123456',
          type: OtpType.sms,
        );

        await implicitClient.updateUser(UserAttributes(email: testEmail));

        expect(mockClient.lastUpdateUserBody?['code_challenge'], isNull);
        expect(mockClient.lastUpdateUserBody?['code_challenge_method'], isNull);
      },
    );

    test('resend() with wrong type for phone throws', () async {
      await expectLater(
        client.resend(
          phone: testPhone,
          type: OtpType.signup, // This should be sms or phoneChange for phone
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('resend() with wrong type for email throws', () async {
      await expectLater(
        client.resend(
          email: testEmail,
          type: OtpType.sms, // This should be signup or emailChange for email
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('signInWithOtp() completes for different channel types', () async {
      expect(
        client.signInWithOtp(phone: testPhone, channel: OtpChannel.whatsapp),
        completes,
      );
      expect(
        client.signInWithOtp(phone: testPhone, channel: OtpChannel.sms),
        completes,
      );
    });
  });

  group('OTP Edge Cases and Error Conditions', () {
    test('verifyOTP() with invalid OTP throws AuthException', () async {
      final client = AuthClient(
        url: 'https://example.com',
        httpClient: ErrorMockClient(),
        asyncStorage: TestAsyncStorage(),
      );

      await expectLater(
        client.verifyOTP(
          phone: testPhone,
          token: '123456',
          type: OtpType.sms,
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'The OTP provided is invalid or has expired',
          ),
        ),
      );
    });

    test(
      'signInWithPassword() with phone and wrong password throws AuthException',
      () async {
        final client = AuthClient(
          url: 'https://example.com',
          httpClient: ConditionalErrorClient(),
          asyncStorage: TestAsyncStorage(),
        );

        await expectLater(
          client.signInWithPassword(
            phone: testPhone,
            password: 'wrong-password',
          ),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              'Invalid login credentials',
            ),
          ),
        );
      },
    );

    test('signUp() with existing phone number throws AuthException', () async {
      final client = AuthClient(
        url: 'https://example.com',
        httpClient: ConditionalErrorClient(),
        asyncStorage: TestAsyncStorage(),
      );

      await expectLater(
        client.signUp(
          phone: testPhone,
          password: testPassword,
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'Phone number is already registered',
          ),
        ),
      );
    });

    test(
      'signInWithOtp() with empty response completes successfully',
      () async {
        final client = AuthClient(
          url: 'https://example.com',
          httpClient: EmptyResponseClient(),
          asyncStorage: TestAsyncStorage(),
        );

        expect(client.signInWithOtp(phone: testPhone), completes);
      },
    );

    test(
      'verifyOTP() with neither email nor phone throws assertion error',
      () async {
        final client = AuthClient(
          url: 'https://example.com',
          httpClient: EmptyResponseClient(),
          asyncStorage: TestAsyncStorage(),
        );

        await expectLater(
          client.verifyOTP(
            token: '123456',
            type: OtpType.sms,
          ),
          throwsA(isA<AssertionError>()),
        );
      },
    );

    test('verifyOTP() with expired token throws AuthException', () async {
      final client = AuthClient(
        url: 'https://example.com',
        httpClient: ConditionalErrorClient(),
        asyncStorage: TestAsyncStorage(),
      );

      await expectLater(
        client.verifyOTP(
          phone: testPhone,
          token: '123456',
          type: OtpType.sms,
        ),
        throwsA(
          isA<AuthException>().having(
            (e) => e.message,
            'message',
            'The OTP has expired',
          ),
        ),
      );
    });

    test('resend() with both email and phone throws assertion error', () async {
      final client = AuthClient(
        url: 'https://example.com',
        httpClient: EmptyResponseClient(),
        asyncStorage: TestAsyncStorage(),
      );

      await expectLater(
        client.resend(
          email: testEmail,
          phone: testPhone,
          type: OtpType.sms,
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('signUp() without email or phone throws exception', () async {
      final client = AuthClient(
        url: 'https://example.com',
        httpClient: EmptyResponseClient(),
        asyncStorage: TestAsyncStorage(),
      );

      await expectLater(
        client.signUp(password: testPassword),
        throwsA(isA<AssertionError>()),
      );
    });

    test(
      'signInWithPassword() without email or phone throws exception',
      () async {
        final client = AuthClient(
          url: 'https://example.com',
          httpClient: EmptyResponseClient(),
          asyncStorage: TestAsyncStorage(),
        );

        await expectLater(
          client.signInWithPassword(password: testPassword),
          throwsA(
            isA<AuthException>().having(
              (e) => e.message,
              'message',
              contains('You must provide either an'),
            ),
          ),
        );
      },
    );

    test('empty response on server error', () async {
      final client = AuthClient(
        url: 'https://example.com',
        httpClient: CustomServerErrorClient(),
        asyncStorage: TestAsyncStorage(),
      );

      await expectLater(
        client.signInWithOtp(phone: testPhone),
        throwsA(
          isA<AuthRetryableApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            500,
          ),
        ),
      );
    });

    test(
      'response with null session returns the intermediate response',
      () async {
        final client = AuthClient(
          url: 'https://example.com',
          httpClient: NullSessionClient(),
          asyncStorage: TestAsyncStorage(),
        );

        // Verifying the first OTP of a secure email change returns a `{msg,
        // code}` payload with neither a user nor a session. This should not
        // throw, the intermediate response is returned so the second OTP can
        // subsequently be verified.
        final response = await client.verifyOTP(
          email: testEmail,
          token: '123456',
          type: OtpType.emailChange,
        );

        expect(response.session, isNull);
        expect(response.user, isNull);
      },
    );
  });

  group('Channel Types Tests', () {
    late AuthClient client;
    late ChannelMockClient mockClient;
    late TestAsyncStorage asyncStorage;

    setUp(() {
      mockClient = ChannelMockClient();
      asyncStorage = TestAsyncStorage();

      client = AuthClient(
        url: 'https://example.com',
        httpClient: mockClient,
        asyncStorage: asyncStorage,
      );
    });

    test('signInWithOtp() uses sms channel by default', () async {
      await client.signInWithOtp(phone: testPhone);
      expect(mockClient.lastChannelUsed, 'sms');
    });

    test('signInWithOtp() with whatsapp channel', () async {
      await client.signInWithOtp(
        phone: testPhone,
        channel: OtpChannel.whatsapp,
      );
      expect(mockClient.lastChannelUsed, 'whatsapp');
    });

    test('signUp() with whatsapp channel', () async {
      await client.signUp(
        phone: testPhone,
        password: testPassword,
        channel: OtpChannel.whatsapp,
      );
      expect(mockClient.lastChannelUsed, 'whatsapp');
    });

    test('signUp() uses sms channel by default', () async {
      await client.signUp(
        phone: testPhone,
        password: testPassword,
      );
      expect(mockClient.lastChannelUsed, 'sms');
    });

    test('resend() with sms type sets channel to sms', () async {
      await client.resend(
        phone: testPhone,
        type: OtpType.sms,
      );
      expect(mockClient.lastRequestBody?['type'], 'sms');
    });

    test('resend() with phone_change type sets correct type', () async {
      await client.resend(
        phone: testPhone,
        type: OtpType.phoneChange,
      );
      expect(mockClient.lastRequestBody?['type'], 'phone_change');
    });

    test('OtpChannel enum converts to correct string values', () async {
      // Test enum conversion to string
      expect(OtpChannel.sms.name, 'sms');
      expect(OtpChannel.whatsapp.name, 'whatsapp');

      // Test that the enum is used correctly in the request
      await client.signInWithOtp(
        phone: testPhone,
        channel: OtpChannel.whatsapp,
      );
      expect(mockClient.lastChannelUsed, 'whatsapp');

      await client.signInWithOtp(
        phone: testPhone,
        channel: OtpChannel.sms,
      );
      expect(mockClient.lastChannelUsed, 'sms');
    });

    test('OtpType enum is used correctly in requests', () async {
      // Test enum representation in API calls
      await client.verifyOTP(
        phone: testPhone,
        token: '123456',
        type: OtpType.sms,
      );
      expect(mockClient.lastRequestBody?['type'], 'sms');

      await client.verifyOTP(
        phone: testPhone,
        token: '123456',
        type: OtpType.recovery,
      );
      expect(mockClient.lastRequestBody?['type'], 'recovery');

      await client.verifyOTP(
        phone: testPhone,
        token: '123456',
        type: OtpType.signup,
      );
      expect(mockClient.lastRequestBody?['type'], 'signup');

      await client.verifyOTP(
        phone: testPhone,
        token: '123456',
        type: OtpType.invite,
      );
      expect(mockClient.lastRequestBody?['type'], 'invite');

      await client.verifyOTP(
        phone: testPhone,
        token: '123456',
        type: OtpType.phoneChange,
      );
      expect(mockClient.lastRequestBody?['type'], 'phone_change');

      await client.verifyOTP(
        phone: testPhone,
        token: '123456',
        type: OtpType.emailChange,
      );
      expect(mockClient.lastRequestBody?['type'], 'email_change');
    });

    test(
      'verifyOTP() sends the captcha token under the captcha_token key',
      () async {
        await client.verifyOTP(
          phone: testPhone,
          token: '123456',
          type: OtpType.sms,
          captchaToken: 'captcha-token-123',
        );

        final security =
            mockClient.lastRequestBody?['gotrue_meta_security']
                as Map<String, dynamic>?;
        expect(security?['captcha_token'], 'captcha-token-123');
      },
    );
  });
  // Regression test for
  // https://github.com/supabase/supabase-flutter/issues/1398
  //
  // Confirming an email or phone change is not a sign in, so it has to be
  // distinguishable from one, unless the client held no session of that user,
  // where it does sign the user in.
  group('verifyOTP() for a user change', () {
    late MockSupabaseHttpClient httpClient;
    late AuthClient client;

    setUp(() {
      httpClient = MockSupabaseHttpClient()..stubSignIn();
      client = AuthClient(
        url: 'https://example.com',
        httpClient: httpClient,
        asyncStorage: TestAsyncStorage(),
      );
      addTearDown(client.dispose);
    });

    for (final (type, email, phone) in [
      (OtpType.emailChange, testEmail, null),
      (OtpType.phoneChange, null, testPhone),
    ]) {
      for (final (held, expected) in [
        ('the same user', AuthChangeEvent.userUpdated),
        ('another user', AuthChangeEvent.signedIn),
        ('no user', AuthChangeEvent.signedIn),
      ]) {
        test('${type.name} emits ${expected.name} with a held session of '
            '$held', () async {
          switch (held) {
            case 'the same user':
              await signInTestUser(client);
            case 'another user':
              await signInTestUser(client, userId: 'another-user-id');
          }
          final events = <AuthChangeEvent>[];
          final subscription = client.onAuthStateChange.listen(
            (state) => events.add(state.event),
          );
          addTearDown(subscription.cancel);

          final response = await client.verifyOTP(
            email: email,
            phone: phone,
            token: '123456',
            type: type,
          );
          await pumpEventQueue();

          expect(client.currentUser?.id, response.user?.id);
          expect(events, [AuthChangeEvent.initialSession, expected]);
        });
      }
    }

    test('decides the event against the restored session', () async {
      final storage = _GatedStorage();
      final signedIn = AuthClient(
        url: 'https://example.com',
        httpClient: httpClient,
        asyncStorage: storage,
        persistSession: true,
      );
      addTearDown(signedIn.dispose);
      await signInTestUser(signedIn);
      await signedIn.dispose();
      storage.gate = Completer<void>();
      final restoring = AuthClient(
        url: 'https://example.com',
        httpClient: httpClient,
        asyncStorage: storage,
        persistSession: true,
        autoRefreshToken: false,
      );
      addTearDown(restoring.dispose);
      final events = <AuthChangeEvent>[];
      final subscription = restoring.onAuthStateChange.listen(
        (state) => events.add(state.event),
      );
      addTearDown(subscription.cancel);

      final response = restoring.verifyOTP(
        email: testEmail,
        token: '123456',
        type: OtpType.emailChange,
      );
      await pumpEventQueue();
      expect(httpClient.requestsTo('/verify'), isEmpty);
      storage.gate!.complete();
      await response;
      await pumpEventQueue();

      expect(events, [
        AuthChangeEvent.initialSession,
        AuthChangeEvent.userUpdated,
      ]);
    });
  });
}

/// The first auth event of [client] that isn't the initial session.
Future<AuthChangeEvent> _nextEvent(AuthClient client) => client
    .onAuthStateChange
    .firstWhere((state) => state.event != AuthChangeEvent.initialSession)
    .then((state) => state.event);

class _GatedStorage extends MemoryAuthAsyncStorage {
  Completer<void>? gate;

  @override
  Future<String?> getItem(String key) async {
    await gate?.future;
    return super.getItem(key);
  }
}
