import 'package:supabase_auth/src/types/user_attributes.dart';
import 'package:test/test.dart';

void main() {
  late String email;
  late String phone;
  late String password;
  late String nonce;
  late Map<String, dynamic> data;

  setUp(() {
    email = 'john@supabase.com';
    phone = '+1234567890';
    password = 'password';
    nonce = 'nonce';
    data = {'first_name': 'John', 'last_name': 'Doe'};
  });

  group('User attributes', () {
    late UserAttributes userAttributesOne;
    late UserAttributes userAttributesTwo;

    setUp(() {
      userAttributesOne = UserAttributes(
        email: email,
        phone: phone,
        password: password,
        nonce: nonce,
        data: data,
      );

      userAttributesTwo = UserAttributes(
        email: email,
        phone: phone,
        password: password,
        nonce: nonce,
        data: data,
      );
    });

    test('Attributes are equals', () {
      // assert
      expect(userAttributesOne, equals(userAttributesTwo));
    });

    test('Attributes are not equals', () {
      // arrange
      final userAttributesThree = UserAttributes(
        email: 'email',
        phone: phone,
        password: password,
        nonce: nonce,
        data: {'first_name': 'Jane', 'last_name': 'Doe'},
      );

      // assert
      expect(userAttributesOne, isNot(equals(userAttributesThree)));
    });

    test('currentPassword is serialized as current_password', () {
      final userAttributes = UserAttributes(
        password: 'new-password',
        currentPassword: 'old-password',
      );

      expect(userAttributes.toJson(), {
        'password': 'new-password',
        'current_password': 'old-password',
      });
    });

    test('currentPassword is omitted from JSON when null', () {
      final userAttributes = UserAttributes(password: 'new-password');

      expect(userAttributes.toJson().containsKey('current_password'), isFalse);
    });

    test('Attributes with different currentPassword are not equal', () {
      final withCurrentPassword = UserAttributes(
        password: password,
        currentPassword: 'old-password',
      );
      final withoutCurrentPassword = UserAttributes(password: password);

      expect(withCurrentPassword, isNot(equals(withoutCurrentPassword)));
    });

    test('Equal attributes with distinct data instances share a hashCode', () {
      final first = UserAttributes(
        email: email,
        data: {
          'tags': ['a', 'b'],
        },
      );
      final second = UserAttributes(
        email: email,
        data: {
          'tags': ['a', 'b'],
        },
      );

      expect(first, equals(second));
      expect(first.hashCode, second.hashCode);
    });

    test('Attributes with list data compare by content', () {
      final first = UserAttributes(data: ['a', 'b']);
      final second = UserAttributes(data: ['a', 'b']);

      expect(first, equals(second));
      expect(first.hashCode, second.hashCode);
    });
  });

  group('Admin user attributes', () {
    late AdminUserAttributes adminUserAttributesOne;
    late AdminUserAttributes adminUserAttributesTwo;

    late Map<String, dynamic> userMetadata;
    late Map<String, dynamic> appMetadata;
    late bool emailConfirm;
    late bool phoneConfirm;
    late String banDuration;

    setUp(() {
      userMetadata = {'first_name': 'John', 'last_name': 'Doe'};
      appMetadata = {
        'roles': ['admin'],
      };
      emailConfirm = true;
      phoneConfirm = true;
      banDuration = '1d';

      adminUserAttributesOne = AdminUserAttributes(
        email: email,
        phone: phone,
        password: password,
        data: data,
        userMetadata: userMetadata,
        appMetadata: appMetadata,
        emailConfirm: emailConfirm,
        phoneConfirm: phoneConfirm,
        banDuration: banDuration,
      );

      adminUserAttributesTwo = AdminUserAttributes(
        email: email,
        phone: phone,
        password: password,
        data: data,
        userMetadata: userMetadata,
        appMetadata: appMetadata,
        emailConfirm: emailConfirm,
        phoneConfirm: phoneConfirm,
        banDuration: banDuration,
      );
    });

    test('Attributes are equals', () {
      // assert
      expect(adminUserAttributesOne, equals(adminUserAttributesTwo));
    });

    test('Attributes are not equals', () {
      // arrange
      final adminUserAttributesThree = AdminUserAttributes(
        email: email,
        phone: phone,
        password: password,
        data: data,
        userMetadata: {'first_name': 'Jane', 'last_name': 'Doe'},
        appMetadata: appMetadata,
        emailConfirm: false,
        phoneConfirm: false,
        banDuration: 'banDuration',
      );

      // assert
      expect(adminUserAttributesOne, isNot(equals(adminUserAttributesThree)));
    });

    test('Attributes with different email are not equal', () {
      final otherEmail = AdminUserAttributes(email: 'other@supabase.com');

      expect(AdminUserAttributes(email: email), isNot(equals(otherEmail)));
    });

    test('Attributes with different password are not equal', () {
      final otherPassword = AdminUserAttributes(password: 'other');

      expect(
        AdminUserAttributes(password: password),
        isNot(equals(otherPassword)),
      );
    });

    test('Equal attributes with distinct map instances share a hashCode', () {
      final first = AdminUserAttributes(
        data: {'first_name': 'John'},
        userMetadata: {'first_name': 'John'},
        appMetadata: {
          'roles': ['admin'],
        },
      );
      final second = AdminUserAttributes(
        data: {'first_name': 'John'},
        userMetadata: {'first_name': 'John'},
        appMetadata: {
          'roles': ['admin'],
        },
      );

      expect(first, equals(second));
      expect(first.hashCode, second.hashCode);
    });

    test('Is never equal to a UserAttributes with the same fields', () {
      final userAttributes = UserAttributes(email: email);
      final adminUserAttributes = AdminUserAttributes(email: email);

      expect(userAttributes, isNot(equals(adminUserAttributes)));
      expect(adminUserAttributes, isNot(equals(userAttributes)));
    });
  });
}
