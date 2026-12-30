import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

void main() {
  group('Factor', () {
    Map<String, dynamic> factorJson(String factorType) {
      return {
        'id': '93c0d839-680e-4d2c-9c25-f0c00f105b8a',
        'friendly_name': 'My factor',
        'factor_type': factorType,
        'status': 'verified',
        'created_at': '2025-01-01T00:00:00Z',
        'updated_at': '2025-01-01T00:00:00Z',
      };
    }

    test('fromJson parses webauthn factor type', () {
      final factor = Factor.fromJson(factorJson('webauthn'));

      expect(factor.factorType, FactorType.webauthn);
      expect(factor.status, FactorStatus.verified);
    });

    test('fromJson parses recovery_code factor type', () {
      final factor = Factor.fromJson(factorJson('recovery_code'));

      expect(factor.factorType, FactorType.recoveryCode);
      expect(factor.toJson()['factor_type'], 'recovery_code');
    });

    test('fromJson falls back to unknown for unrecognized factor types', () {
      final factor = Factor.fromJson(factorJson('something-new'));

      expect(factor.factorType, FactorType.unknown);
    });
  });

  group('AuthenticationMethodReferenceEntry', () {
    test('fromJson parses mfa/recovery_code method', () {
      final entry = AuthenticationMethodReferenceEntry.fromJson({
        'method': 'mfa/recovery_code',
        'timestamp': 1735689600,
      });

      expect(entry.method, AuthenticationMethodReference.mfaRecoveryCode);
    });

    test('fromJson parses passkey method', () {
      final entry = AuthenticationMethodReferenceEntry.fromJson({
        'method': 'passkey',
        'timestamp': 1735689600,
      });

      expect(entry.method, AuthenticationMethodReference.passkey);
      expect(
        entry.timestamp,
        DateTime.fromMillisecondsSinceEpoch(1735689600 * 1000, isUtc: true),
      );
    });

    test('fromJson parses mfa/webauthn method', () {
      final entry = AuthenticationMethodReferenceEntry.fromJson({
        'method': 'mfa/webauthn',
        'timestamp': 1735689600,
      });

      expect(entry.method, AuthenticationMethodReference.mfaWebauthn);
    });

    test('fromJson parses web3 method', () {
      final entry = AuthenticationMethodReferenceEntry.fromJson({
        'method': 'web3',
        'timestamp': 1735689600,
      });

      expect(entry.method, AuthenticationMethodReference.web3);
    });

    test('fromJson parses oauth_provider/authorization_code method', () {
      final entry = AuthenticationMethodReferenceEntry.fromJson({
        'method': 'oauth_provider/authorization_code',
        'timestamp': 1735689600,
      });

      expect(
        entry.method,
        AuthenticationMethodReference.oauthProviderAuthorizationCode,
      );
    });

    test('fromJson falls back to unknown for unrecognized methods', () {
      final entry = AuthenticationMethodReferenceEntry.fromJson({
        'method': 'something-new',
        'timestamp': 1735689600,
      });

      expect(entry.method, AuthenticationMethodReference.unknown);
    });
  });

  group('AuthMFAListFactorsResponse', () {
    test('webauthn defaults to an empty list', () {
      final response = AuthMFAListFactorsResponse(
        all: [],
        totp: [],
        phone: [],
      );

      expect(response.webauthn, isEmpty);
    });
  });
}
