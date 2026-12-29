@Tags(['integration'])
library;

import 'dart:convert';

import 'package:dotenv/dotenv.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:supabase_auth/src/helper.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import 'utils.dart';

void main() {
  final env = DotEnv();
  env.load();

  final authUrl = getAuthUrl(env);
  final anonToken = getAnonToken(env);

  group('getClaims', () {
    late AuthClient client;
    late String newEmail;

    setUp(() async {
      final response = await http.post(
        Uri.parse(
          resetAuthDataUrl,
        ),
        headers: {
          'x-forwarded-for': '127.0.0.1',
          'apikey': getServiceRoleToken(env),
          'Authorization': 'Bearer ${getServiceRoleToken(env)}',
        },
      );
      if (response.body.isNotEmpty) throw response.body;

      newEmail = getNewEmail();

      final asyncStorage = TestAsyncStorage();

      client = AuthClient(
        url: authUrl,
        headers: {
          'Authorization': 'Bearer $anonToken',
          'apikey': anonToken,
        },
        asyncStorage: asyncStorage,
        flowType: AuthFlowType.implicit,
      );
    });

    test('getClaims() with valid JWT from current session', () async {
      final response = await client.signUp(
        email: newEmail,
        password: password,
      );

      expect(response.session, isNotNull);

      final claimsResponse = await client.getClaims();
      final claims = claimsResponse.claims;

      expect(claims.subject, isNotNull);
      expect(claims.claims['email'], newEmail);
      expect(claims.claims['role'], isNotNull);
      expect(claimsResponse.claims.audience, isNotNull);
      expect(claims.expiresAt, isNotNull);
      expect(claims.issuedAt, isNotNull);
    });

    test('getClaims() with explicit JWT parameter', () async {
      final response = await client.signUp(
        email: newEmail,
        password: password,
      );

      expect(response.session, isNotNull);
      final accessToken = response.session!.accessToken;

      final claimsResponse = await client.getClaims(accessToken);
      final claims = claimsResponse.claims;

      expect(claims.subject, isNotNull);
      expect(claims.claims['email'], newEmail);
    });

    test('getClaims() throws when no session exists', () async {
      if (client.currentSession != null) {
        await client.signOut();
      }

      expect(
        () => client.getClaims(),
        throwsA(isA<AuthSessionMissingException>()),
      );
    });

    test('getClaims() throws with invalid JWT', () async {
      const invalidJwt = 'invalid.jwt.token';

      expect(
        () => client.getClaims(invalidJwt),
        throwsA(isA<AuthInvalidJwtException>()),
      );
    });

    test('getClaims() throws with expired JWT', () async {
      const expiredJwt =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwiZXh'
          'wIjoxNTE2MjM5MDIyfQ.4Adcj0vVzr2Nzz_KKAKrVZsLZyTBGv9-Ey8SN0p7Kzs';

      expect(
        () => client.getClaims(expiredJwt),
        throwsA(isA<AuthException>()),
      );
    });

    test('getClaims() with allowExpired option allows expired JWT', () async {
      const expiredJwt =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwiZXh'
          'wIjoxNTE2MjM5MDIyfQ.4Adcj0vVzr2Nzz_KKAKrVZsLZyTBGv9-Ey8SN0p7Kzs';

      try {
        await client.getClaims(
          expiredJwt,
          GetClaimsOptions(allowExpired: true),
        );
      } on AuthException catch (error) {
        expect(error.message, isNot(contains('expired')));
      }
    });

    test('getClaims() with options parameter (allowExpired false)', () async {
      final response = await client.signUp(
        email: newEmail,
        password: password,
      );

      expect(response.session, isNotNull);

      final claimsResponse = await client.getClaims(
        null,
        GetClaimsOptions(allowExpired: false),
      );

      expect(claimsResponse.claims.claims['email'], newEmail);
    });

    test('getClaims() verifies JWT with server', () async {
      final response = await client.signUp(
        email: newEmail,
        password: password,
      );

      expect(response.session, isNotNull);
      final accessToken = response.session!.accessToken;

      final claimsResponse = await client.getClaims(accessToken);

      expect(claimsResponse.claims.claims['email'], newEmail);
    });

    test('getClaims() contains all standard JWT claims', () async {
      final response = await client.signUp(
        email: newEmail,
        password: password,
      );

      expect(response.session, isNotNull);

      final claimsResponse = await client.getClaims();
      final claims = claimsResponse.claims;

      expect(claims.subject, isNotNull);
      expect(claims.audience, isNotNull);
      expect(claims.expiresAt, isNotNull);
      expect(claims.issuedAt, isNotNull);
      expect(claims.claims['role'], isNotNull);

      expect(claims.claims['email'], isNotNull);
    });

    test('getClaims() with user metadata in claims', () async {
      final metadata = {'custom_field': 'custom_value', 'number': 42};

      final response = await client.signUp(
        email: newEmail,
        password: password,
        data: metadata,
      );

      expect(response.session, isNotNull);

      final claimsResponse = await client.getClaims();
      final claims = claimsResponse.claims;

      expect(claims.claims, isNotEmpty);
    });
  });

  group('getClaims with asymmetric JWTs', () {
    late AuthClient client;

    setUp(() {
      final asyncStorage = TestAsyncStorage();

      client = AuthClient(
        url: authUrl,
        headers: {
          'Authorization': 'Bearer $anonToken',
          'apikey': anonToken,
        },
        asyncStorage: asyncStorage,
        flowType: AuthFlowType.implicit,
      );
    });

    test(
      'getClaims() with RS256 JWT on first call should not crash (SDK-627)',
      () async {
        const rs256Jwt =
            'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCIsImtpZCI6InRlc3Qta2V5LWlkIn0.ey'
            'JzdWIiOiIxMjM0NTY3ODkwIiwiYXVkIjoiYXV0aGVudGljYXRlZCIsImV4cCI6OTk5'
            'OTk5OTk5OSwiaWF0IjoxNTE2MjM5MDIyLCJlbWFpbCI6InRlc3RAZXhhbXBsZS5jb2'
            '0iLCJyb2xlIjoiYXV0aGVudGljYXRlZCJ9.SW52YWxpZFNpZ25hdHVyZURhdGFIZXJ'
            'lVGhhdElzTm90UmVhbEJ1dFZhbGlkQmFzZTY0VXJs';

        try {
          await client.getClaims(rs256Jwt);
        } catch (error) {
          expect(error.toString(), isNot(contains('Unexpected null value')));
          expect(error.toString(), isNot(contains('Null check operator')));
        }
      },
    );
  });

  group('JWT helper functions', () {
    test('decodeJwt() successfully decodes valid JWT', () {
      final jwt =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCIsImtpZCI6InRlc3Qta2lkIn0.eyJzdWIi'
          'OiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyLCJl'
          'eHAiOjk5OTk5OTk5OTl9.XyI0rWcOYLpz3R8G8qHWmg7U-tWMHJqzN_e1oDQKzgc';

      final decoded = decodeJwt(jwt);

      expect(decoded.header.algorithm, 'HS256');
      expect(decoded.header.type, 'JWT');
      expect(decoded.header.keyId, 'test-kid');

      expect(decoded.payload.subject, '1234567890');
      expect(decoded.payload.claims['name'], 'John Doe');
      expect(decoded.payload.issuedAt, 1516239022);
      expect(decoded.payload.expiresAt, 9999999999);
    });

    test('decodeJwt() throws on invalid JWT structure', () {
      const invalidJwt = 'not.a.valid';

      expect(
        () => decodeJwt(invalidJwt),
        throwsA(isA<AuthInvalidJwtException>()),
      );
    });

    test('decodeJwt() throws on JWT with wrong number of parts', () {
      const invalidJwt = 'only.two.parts.extra';

      expect(
        () => decodeJwt(invalidJwt),
        throwsA(isA<AuthInvalidJwtException>()),
      );
    });

    test('decodeJwt() throws on malformed base64', () {
      const invalidJwt = 'invalid!!!.invalid!!!.invalid!!!';

      expect(
        () => decodeJwt(invalidJwt),
        throwsA(isA<AuthInvalidJwtException>()),
      );
    });

    test('decodeJwtPayload() successfully decodes valid JWT', () {
      final jwt =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCIsImtpZCI6InRlc3Qta2lkIn0.eyJzdWIi'
          'OiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyLCJl'
          'eHAiOjk5OTk5OTk5OTl9.XyI0rWcOYLpz3R8G8qHWmg7U-tWMHJqzN_e1oDQKzgc';

      final payload = decodeJwtPayload(jwt);

      expect(payload.subject, '1234567890');
      expect(payload.claims['name'], 'John Doe');
      expect(payload.issuedAt, 1516239022);
      expect(payload.expiresAt, 9999999999);
    });

    test('decodeJwtPayload() decodes payload despite a non-JSON header', () {
      final payloadPart = base64.encode(
        utf8.encode(json.encode({'exp': 9999999999, 'sub': '1234567890'})),
      );
      final jwt = 'any.$payloadPart.any';

      final payload = decodeJwtPayload(jwt);

      expect(payload.expiresAt, 9999999999);
      expect(payload.subject, '1234567890');
    });

    test('decodeJwtPayload() throws on wrong number of parts', () {
      expect(
        () => decodeJwtPayload('only.two'),
        throwsA(isA<AuthInvalidJwtException>()),
      );
    });

    test('validateExpiration() throws on expired token', () {
      final pastTime = DateTime.now().subtract(Duration(hours: 1));
      final expiresAt = pastTime.millisecondsSinceEpoch ~/ 1000;

      expect(
        () => validateExpiration(expiresAt),
        throwsA(isA<AuthException>()),
      );
    });

    test('validateExpiration() succeeds on valid token', () {
      final futureTime = DateTime.now().add(Duration(hours: 1));
      final expiresAt = futureTime.millisecondsSinceEpoch ~/ 1000;

      expect(() => validateExpiration(expiresAt), returnsNormally);
    });

    test('validateExpiration() throws on null exp', () {
      expect(
        () => validateExpiration(null),
        throwsA(isA<AuthException>()),
      );
    });
  });
}
