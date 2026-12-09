@Tags(['integration'])
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:dotenv/dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_auth/supabase_auth.dart';
import 'package:test/test.dart';

import 'utils.dart';

/// The relying party `[auth.webauthn]` in `supabase/config.toml` configures.
const _relyingPartyId = 'localhost';
const _origin = 'http://localhost:3000';

void main() {
  final env = DotEnv()..load();
  final authUrl = getAuthUrl(env);
  final anonToken = getAnonToken(env);

  late AuthClient client;
  late _SoftwareAuthenticator authenticator;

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
    authenticator = await _SoftwareAuthenticator.create();
  });

  Future<Passkey> register() async {
    final started = await client.passkey.startRegistration();
    return client.passkey.verifyRegistration(
      challengeId: started.challengeId,
      credential: authenticator.createCredential(started.options),
    );
  }

  test('a registered passkey is listed, renamed and deleted', () async {
    await client.signInWithPassword(email: email1, password: password);

    final passkey = await register();
    expect(passkey.id, isNotEmpty);
    expect((await client.passkey.list()).map((listed) => listed.id), [
      passkey.id,
    ]);

    final renamed = await client.passkey.update(
      passkeyId: passkey.id,
      friendlyName: 'Test authenticator',
    );
    expect(renamed.friendlyName, 'Test authenticator');

    await client.passkey.delete(passkeyId: passkey.id);
    expect(await client.passkey.list(), isEmpty);
  });

  test('a registered passkey signs the user in', () async {
    await client.signInWithPassword(email: email1, password: password);
    await register();
    await client.signOut();

    final events = <AuthChangeEvent>[];
    final subscription = client.onAuthStateChange.listen(
      (state) => events.add(state.event),
    );
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    events.clear();

    final started = await client.passkey.startAuthentication();
    final session = await client.passkey.verifyAuthentication(
      challengeId: started.challengeId,
      credential: await authenticator.getAssertion(started.options),
    );

    expect(session.user.id, userId1);
    expect(client.currentUser?.id, userId1);
    await pumpEventQueue();
    expect(events, [AuthChangeEvent.signedIn]);
  });

  test('an assertion with a wrong signature is rejected', () async {
    await client.signInWithPassword(email: email1, password: password);
    await register();
    await client.signOut();

    final started = await client.passkey.startAuthentication();
    final credential = await authenticator.getAssertion(started.options);
    final response = credential['response'] as Map<String, dynamic>;
    response['signature'] = _base64Url(Uint8List(64));

    await expectLater(
      client.passkey.verifyAuthentication(
        challengeId: started.challengeId,
        credential: credential,
      ),
      throwsA(isA<AuthApiException>()),
    );
    expect(client.currentSession, isNull);
  });
}

/// A platform authenticator that keeps a single Ed25519 passkey in memory and
/// answers the WebAuthn ceremonies like a browser would, with the `none`
/// attestation.
class _SoftwareAuthenticator {
  _SoftwareAuthenticator._(this._keyPair, this._publicKey, this._credentialId);

  static Future<_SoftwareAuthenticator> create() async {
    final keyPair = await _ed25519.newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    return _SoftwareAuthenticator._(
      keyPair,
      Uint8List.fromList(publicKey.bytes),
      Uint8List.fromList(List.generate(16, (_) => _random.nextInt(256))),
    );
  }

  static final _ed25519 = Ed25519();
  static final _random = Random.secure();
  static const _coseAlgorithmEdDsa = -8;

  final SimpleKeyPair _keyPair;
  final Uint8List _publicKey;
  final Uint8List _credentialId;
  String? _userHandle;

  /// Creates the credential for the `PublicKeyCredentialCreationOptions` in
  /// [options] and returns it as `RegistrationResponseJSON`.
  Map<String, dynamic> createCredential(Map<String, dynamic> options) {
    final algorithms = (options['pubKeyCredParams'] as List).map(
      (parameter) => (parameter as Map)['alg'],
    );
    expect(algorithms, contains(_coseAlgorithmEdDsa));
    _userHandle = (options['user'] as Map)['id'] as String;

    final clientData = _clientData('webauthn.create', options['challenge']);
    final coseKey = _Cbor.encode({
      1: 1, // kty: OKP
      3: _coseAlgorithmEdDsa, // alg
      -1: 6, // crv: Ed25519
      -2: _publicKey, // x
    });
    final aaguid = Uint8List(16);
    final authenticatorData = _authenticatorData(
      attestedCredential: [
        ...aaguid,
        _credentialId.length >> 8,
        _credentialId.length & 0xff,
        ..._credentialId,
        ...coseKey,
      ],
    );
    final attestationObject = _Cbor.encode({
      'fmt': 'none',
      'attStmt': <Object, Object>{},
      'authData': authenticatorData,
    });

    return {
      'id': _base64Url(_credentialId),
      'rawId': _base64Url(_credentialId),
      'type': 'public-key',
      'authenticatorAttachment': 'platform',
      'clientExtensionResults': <String, dynamic>{},
      'response': {
        'clientDataJSON': _base64Url(clientData),
        'attestationObject': _base64Url(attestationObject),
        'transports': ['internal'],
      },
    };
  }

  /// Signs the challenge of the `PublicKeyCredentialRequestOptions` in
  /// [options] and returns the assertion as `AuthenticationResponseJSON`.
  Future<Map<String, dynamic>> getAssertion(
    Map<String, dynamic> options,
  ) async {
    final clientData = _clientData('webauthn.get', options['challenge']);
    final authenticatorData = _authenticatorData();
    final signature = await _ed25519.sign([
      ...authenticatorData,
      ...sha256.convert(clientData).bytes,
    ], keyPair: _keyPair);

    return {
      'id': _base64Url(_credentialId),
      'rawId': _base64Url(_credentialId),
      'type': 'public-key',
      'authenticatorAttachment': 'platform',
      'clientExtensionResults': <String, dynamic>{},
      'response': {
        'clientDataJSON': _base64Url(clientData),
        'authenticatorData': _base64Url(authenticatorData),
        'signature': _base64Url(signature.bytes),
        'userHandle': _userHandle,
      },
    };
  }

  Uint8List _clientData(String type, Object? challenge) => utf8.encode(
    jsonEncode({
      'type': type,
      'challenge': challenge,
      'origin': _origin,
      'crossOrigin': false,
    }),
  );

  /// The authenticator data, with the user present and verified flags set and
  /// the attested credential flag set when [attestedCredential] is given.
  Uint8List _authenticatorData({List<int>? attestedCredential}) {
    const userPresent = 0x01;
    const userVerified = 0x04;
    const attestedCredentialIncluded = 0x40;
    final signatureCounter = Uint8List(4);
    return Uint8List.fromList([
      ...sha256.convert(utf8.encode(_relyingPartyId)).bytes,
      userPresent |
          userVerified |
          (attestedCredential == null ? 0 : attestedCredentialIncluded),
      ...signatureCounter,
      ...?attestedCredential,
    ]);
  }
}

String _base64Url(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

/// Encodes the integers, byte strings, text strings and maps the WebAuthn
/// structures are made of as CBOR.
abstract final class _Cbor {
  static Uint8List encode(Object value) {
    final builder = BytesBuilder();
    _write(builder, value);
    return builder.toBytes();
  }

  static void _write(BytesBuilder builder, Object value) {
    switch (value) {
      case final int number when number >= 0:
        _writeHead(builder, 0, number);
      case final int number:
        _writeHead(builder, 1, -1 - number);
      case final Uint8List bytes:
        _writeHead(builder, 2, bytes.length);
        builder.add(bytes);
      case final String text:
        final bytes = utf8.encode(text);
        _writeHead(builder, 3, bytes.length);
        builder.add(bytes);
      case final Map<Object, Object> map:
        _writeHead(builder, 5, map.length);
        for (final MapEntry(:key, value: item) in map.entries) {
          _write(builder, key);
          _write(builder, item);
        }
      default:
        throw ArgumentError.value(value, 'value', 'Not supported');
    }
  }

  static void _writeHead(BytesBuilder builder, int majorType, int argument) {
    final type = majorType << 5;
    if (argument < 24) {
      builder.addByte(type | argument);
    } else if (argument < 0x100) {
      builder
        ..addByte(type | 24)
        ..addByte(argument);
    } else if (argument < 0x10000) {
      builder
        ..addByte(type | 25)
        ..addByte(argument >> 8)
        ..addByte(argument & 0xff);
    } else {
      throw ArgumentError.value(argument, 'argument', 'Too large');
    }
  }
}
