import 'dart:convert';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:gotrue/gotrue.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:test/test.dart';

import 'utils.dart';

const _keyId = 'es256-test-key';

const _privateKeyPem = '''
-----BEGIN PRIVATE KEY-----
MIGHAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBG0wawIBAQQgU5tTXVLtdEGz6Bh/
XWOSQLV3vZRowQ4Z9K7LsDd7qIOhRANCAASBy2x7Sh02aXcbrcd9TsEhnjM5jc+t
zCULvTTfUoafCpP7sRWi7dgHeYLniWRp8ygSInepsXyWKo17LMRNbzkQ
-----END PRIVATE KEY-----''';

const _publicJwk = {
  'kty': 'EC',
  'use': 'sig',
  'crv': 'P-256',
  'alg': 'ES256',
  'kid': _keyId,
  'x': 'gctse0odNml3G63HfU7BIZ4zOY3PrcwlC70031KGnwo',
  'y': 'k_uxFaLt2Ad5gueJZGnzKBIid6mxfJYqjXssxE1vORA',
};

const _es256kPrivateKeyPem = '''
-----BEGIN PRIVATE KEY-----
MIGEAgEAMBAGByqGSM49AgEGBSuBBAAKBG0wawIBAQQgBPjkKz91eLFUpWk9idv/
+oSVBi3V6l5EnRTsVMQNQhWhRANCAATuyK9dzLAARIuGt6uQ6NlVplrh4GZ+RvAS
ATgnMFsc5+UeXnNbVM8Bibo/5ByaGasZG+Z0oKwL2RanEdnqcOGT
-----END PRIVATE KEY-----''';

const _es256kPublicJwk = {
  'kty': 'EC',
  'use': 'sig',
  'crv': 'secp256k1',
  'alg': 'ES256K',
  'kid': 'es256k-test-key',
  'x': '7sivXcywAESLhrerkOjZVaZa4eBmfkbwEgE4JzBbHOc',
  'y': '5R5ec1tUzwGJuj_kHJoZqxkb5nSgrAvZFqcR2epw4ZM',
};

const _es384PrivateKeyPem = '''
-----BEGIN PRIVATE KEY-----
MIG2AgEAMBAGByqGSM49AgEGBSuBBAAiBIGeMIGbAgEBBDBYedW9NuzkQkuXRhE5
+CJb7CQDXpQfQZItf74h3UcRX5hxDISAqELbxoiZ5sORNOuhZANiAATCE4taUgzc
slNUPNmn+DnzZPkE1THrYi6U0XfnH5U07ouU84iL6ozPu+gaum9gbzyFloMDsr+t
1nRVhAWNMvDdxbBQ0Eiiy4/yj5m6zLa8nqS1GAQ7433aNFzJuEqIIq4=
-----END PRIVATE KEY-----''';

const _es384PublicJwk = {
  'kty': 'EC',
  'use': 'sig',
  'crv': 'P-384',
  'alg': 'ES384',
  'kid': 'es384-test-key',
  'x': 'whOLWlIM3LJTVDzZp_g582T5BNUx62IulNF35x-VNO6LlPOIi-qMz7voGrpvYG88',
  'y': 'hZaDA7K_rdZ0VYQFjTLw3cWwUNBIosuP8o-Zusy2vJ6ktRgEO-N92jRcybhKiCKu',
};

const _es512PrivateKeyPem = '''
-----BEGIN PRIVATE KEY-----
MIHuAgEAMBAGByqGSM49AgEGBSuBBAAjBIHWMIHTAgEBBEIBkwXPyFnZLyav/FCp
i0i2X/aKMe3UN9ZOZEjE4kuBuQPAC2Vv3TfEl11TsUpRkoUXqD9rqBVD9LfV9Dhg
03/QcF6hgYkDgYYABAETqJohBjb5Umh6IYM85jVzv4gMcvTAsvmsW5LPHXXbTIWe
97t1KYPdHNpvZFJwOAFvoTxYGSdkMtLEV41iI+tWKQD7+F1oR3iVeciYAhojSKuH
jdAxQpQ0JW7zOHBEJT+BpZt3PLBnewmwIv3ZGGXV9KC7gnzDxANC9VnFBkkFPPb3
LA==
-----END PRIVATE KEY-----''';

const _es512PublicJwk = {
  'kty': 'EC',
  'use': 'sig',
  'crv': 'P-521',
  'alg': 'ES512',
  'kid': 'es512-test-key',
  'x':
      'AROomiEGNvlSaHohgzzmNXO_iAxy9MCy-axbks8dddtMhZ73u3Upg90c2m9kUnA4AW-h'
      'PFgZJ2Qy0sRXjWIj61Yp',
  'y':
      'APv4XWhHeJV5yJgCGiNIq4eN0DFClDQlbvM4cEQlP4Glm3c8sGd7CbAi_dkYZdX0oLuC'
      'fMPEA0L1WcUGSQU89vcs',
};

const _user = {
  'id': 'user-id',
  'aud': 'authenticated',
  'role': 'authenticated',
  'app_metadata': <String, dynamic>{},
  'user_metadata': <String, dynamic>{},
  'created_at': '2023-04-01T09:38:59.784028Z',
};

String _sign(
  Map<String, dynamic> payload, {
  required JWTAlgorithm algorithm,
  required String privateKeyPem,
  required Object? keyId,
}) {
  return JWT(payload, header: {'kid': keyId}).sign(
    ECPrivateKey(privateKeyPem),
    algorithm: algorithm,
    expiresIn: const Duration(hours: 1),
  );
}

String _signEs256(Map<String, dynamic> payload) => _sign(
  payload,
  algorithm: JWTAlgorithm.ES256,
  privateKeyPem: _privateKeyPem,
  keyId: _keyId,
);

/// Pads both halves of the `r || s` signature of [token] with a zero byte,
/// which leaves the integers it encodes unchanged.
String _zeroPadSignature(String token) {
  final parts = token.split('.');
  final signature = base64Url.decode(base64Url.normalize(parts[2]));
  final half = signature.length ~/ 2;
  final padded = base64Url
      .encode([0, ...signature.sublist(0, half), 0, ...signature.sublist(half)])
      .replaceAll('=', '');
  return '${parts[0]}.${parts[1]}.$padded';
}

String _withPayloadOf(String token, String other) {
  final parts = token.split('.');
  return '${parts[0]}.${other.split('.')[1]}.${parts[2]}';
}

String _withHeaderAlgorithm(String token, String algorithm) {
  final parts = token.split('.');
  final header =
      jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[0]))))
          as Map<String, dynamic>;
  final forged = base64Url
      .encode(utf8.encode(jsonEncode({...header, 'alg': algorithm})))
      .replaceAll('=', '');
  return '$forged.${parts[1]}.${parts[2]}';
}

void main() {
  late GoTrueClient client;
  late List<Map<String, dynamic>> keys;
  late List<String> requestedPaths;

  Iterable<String> requestsTo(String path) =>
      requestedPaths.where((requestedPath) => requestedPath == path);

  setUp(() {
    keys = [_publicJwk];
    requestedPaths = [];
    client = GoTrueClient(
      url: 'https://example.com',
      httpClient: MockClient((request) async {
        requestedPaths.add(request.url.path);
        return switch (request.url.path) {
          '/.well-known/jwks.json' => Response(jsonEncode({'keys': keys}), 200),
          '/user' => Response(jsonEncode(_user), 200),
          _ => Response('', 404),
        };
      }),
      asyncStorage: TestAsyncStorage(),
    );
  });

  test('getClaims() verifies an ES256 token against the JWKS', () async {
    final response = await client.getClaims(_signEs256({'sub': 'user-id'}));

    expect(response.claims.sub, 'user-id');
    expect(response.header.alg, 'ES256');
    expect(requestsTo('/user'), isEmpty);
  });

  test('getClaims() rejects an ES256 token with a tampered payload', () async {
    final token = _withPayloadOf(
      _signEs256({'sub': 'user-id'}),
      _signEs256({'sub': 'other-user'}),
    );

    await expectLater(
      () => client.getClaims(token),
      throwsA(isA<AuthInvalidJwtException>()),
    );
  });

  test(
    'getClaims() rejects an ES256 token with a zero-padded signature',
    () async {
      await expectLater(
        () =>
            client.getClaims(_zeroPadSignature(_signEs256({'sub': 'user-id'}))),
        throwsA(isA<AuthInvalidJwtException>()),
      );
      expect(requestsTo('/user'), isEmpty);
    },
  );

  test(
    'getClaims() verifies an ES256K token through the Auth server',
    () async {
      final token = _sign(
        {'sub': 'user-id'},
        algorithm: JWTAlgorithm.ES256K,
        privateKeyPem: _es256kPrivateKeyPem,
        keyId: _es256kPublicJwk['kid'],
      );
      keys = [_es256kPublicJwk];

      final response = await client.getClaims(token);

      expect(response.claims.sub, 'user-id');
      expect(requestsTo('/user'), hasLength(1));
      expect(requestsTo('/.well-known/jwks.json'), isEmpty);
    },
  );

  for (final (algorithm, privateKeyPem, publicJwk, signatureLength) in [
    (JWTAlgorithm.ES384, _es384PrivateKeyPem, _es384PublicJwk, 96),
    (JWTAlgorithm.ES512, _es512PrivateKeyPem, _es512PublicJwk, 132),
  ]) {
    group('an ${algorithm.name} token', () {
      String sign(Map<String, dynamic> payload) => _sign(
        payload,
        algorithm: algorithm,
        privateKeyPem: privateKeyPem,
        keyId: publicJwk['kid'],
      );

      setUp(() => keys = [publicJwk]);

      test('is verified against the JWKS', () async {
        final response = await client.getClaims(sign({'sub': 'user-id'}));

        expect(response.claims.sub, 'user-id');
        expect(response.header.alg, algorithm.name);
        expect(response.signature, hasLength(signatureLength));
        expect(requestsTo('/user'), isEmpty);
      });

      test('is verified when the key declares only its curve', () async {
        keys = [
          {...publicJwk}..remove('alg'),
        ];

        final response = await client.getClaims(sign({'sub': 'user-id'}));

        expect(response.claims.sub, 'user-id');
        expect(requestsTo('/user'), isEmpty);
      });

      test('is rejected with a tampered payload', () async {
        final token = _withPayloadOf(
          sign({'sub': 'user-id'}),
          sign({'sub': 'other-user'}),
        );

        await expectLater(
          () => client.getClaims(token),
          throwsA(isA<AuthInvalidJwtException>()),
        );
        expect(requestsTo('/user'), isEmpty);
      });

      test('is rejected with a zero-padded signature', () async {
        await expectLater(
          () => client.getClaims(_zeroPadSignature(sign({'sub': 'user-id'}))),
          throwsA(isA<AuthInvalidJwtException>()),
        );
        expect(requestsTo('/user'), isEmpty);
      });

      group('is verified through the Auth server', () {
        test('when the key alg names another curve', () async {
          keys = [
            {...publicJwk, 'alg': 'ES256'},
          ];

          final response = await client.getClaims(sign({'sub': 'user-id'}));

          expect(response.claims.sub, 'user-id');
          expect(requestsTo('/user'), hasLength(1));
        });

        test('when the key curve names another algorithm', () async {
          keys = [
            {...publicJwk, 'crv': 'P-256'},
          ];

          final response = await client.getClaims(sign({'sub': 'user-id'}));

          expect(response.claims.sub, 'user-id');
          expect(requestsTo('/user'), hasLength(1));
        });
      });
    });
  }

  group('a token whose header algorithm does not match the matched key', () {
    void stubKeyWithoutAlgorithm() {
      keys = [
        {..._publicJwk}..remove('alg'),
      ];
    }

    test('is rejected when the key declares another algorithm', () async {
      final token = _withHeaderAlgorithm(
        _signEs256({'sub': 'user-id'}),
        'ES384',
      );

      await expectLater(
        () => client.getClaims(token),
        throwsA(isA<AuthInvalidJwtException>()),
      );
      expect(requestsTo('/user'), isEmpty);
    });

    test('is rejected when the key type cannot produce it', () async {
      stubKeyWithoutAlgorithm();
      final token = _withHeaderAlgorithm(
        _signEs256({'sub': 'user-id'}),
        'RS256',
      );

      await expectLater(
        () => client.getClaims(token),
        throwsA(isA<AuthInvalidJwtException>()),
      );
      expect(requestsTo('/user'), isEmpty);
    });

    test('is rejected when the curve does not fit the algorithm', () async {
      stubKeyWithoutAlgorithm();
      final token = _withHeaderAlgorithm(
        _signEs256({'sub': 'user-id'}),
        'ES384',
      );

      await expectLater(
        () => client.getClaims(token),
        throwsA(isA<AuthInvalidJwtException>()),
      );
    });

    for (final curve in ['X25519', 'Ed448']) {
      test(
        'is verified through the Auth server for an OKP key on $curve',
        () async {
          keys = [
            {'kty': 'OKP', 'crv': curve, 'kid': _keyId, 'x': 'AAAA'},
          ];
          final token = _withHeaderAlgorithm(
            _signEs256({'sub': 'user-id'}),
            'EdDSA',
          );

          final response = await client.getClaims(token);

          expect(response.claims.sub, 'user-id');
          expect(requestsTo('/user'), hasLength(1));
        },
      );
    }

    test('is accepted when only the key type and curve are declared', () async {
      stubKeyWithoutAlgorithm();

      final response = await client.getClaims(_signEs256({'sub': 'user-id'}));

      expect(response.claims.sub, 'user-id');
      expect(requestsTo('/user'), isEmpty);
    });
  });
}
