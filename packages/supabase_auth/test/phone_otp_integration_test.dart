@Tags(['integration'])
library;

import 'package:dotenv/dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'utils.dart';

void main() {
  final env = DotEnv()..load();
  final authUrl = getAuthUrl(env);
  final anonToken = getAnonToken(env);

  /// The code `[auth.sms.test_otp]` in `supabase/config.toml` assigns to
  /// [phone1] and [unusedPhone], which the stack accepts without sending an
  /// SMS.
  const testOtp = '123456';

  /// A test number of the stack that no user of the fixtures has.
  const unusedPhone = '1234567890';

  late AuthClient client;

  setUp(() async {
    final response = await http.post(
      Uri.parse(resetAuthDataUrl),
      headers: {
        'apikey': getServiceRoleToken(env),
        'Authorization': 'Bearer ${getServiceRoleToken(env)}',
      },
    );
    if (response.body.isNotEmpty) throw response.body;

    client = AuthClient(
      url: authUrl,
      headers: {'Authorization': 'Bearer $anonToken', 'apikey': anonToken},
      asyncStorage: TestAsyncStorage(),
      autoRefreshToken: false,
    );
    addTearDown(client.dispose);
  });

  test('an SMS code signs an existing user in', () async {
    final events = <AuthChangeEvent>[];
    final subscription = client.onAuthStateChange.listen(
      (state) => events.add(state.event),
    );
    addTearDown(subscription.cancel);

    await client.signInWithOtp(phone: phone1, shouldCreateUser: false);
    final response = await client.verifyOTP(
      phone: phone1,
      token: testOtp,
      type: OtpType.sms,
    );

    expect(response.session?.user.id, userId1);
    expect(client.currentUser?.id, userId1);
    await pumpEventQueue();
    expect(events, [AuthChangeEvent.initialSession, AuthChangeEvent.signedIn]);
  });

  test('an SMS code signs up a new user', () async {
    await client.signInWithOtp(phone: unusedPhone);
    final response = await client.verifyOTP(
      phone: unusedPhone,
      token: testOtp,
      type: OtpType.sms,
    );

    expect(response.user?.phone, unusedPhone);
    expect(response.session, isNotNull);
  });

  test('a wrong SMS code is rejected', () async {
    await client.signInWithOtp(phone: phone1, shouldCreateUser: false);

    await expectLater(
      client.verifyOTP(phone: phone1, token: '000000', type: OtpType.sms),
      throwsA(
        isA<AuthApiException>().having(
          (exception) => exception.errorCode,
          'errorCode',
          ErrorCode.otpExpired.code,
        ),
      ),
    );
    expect(client.currentSession, isNull);
  });
}
