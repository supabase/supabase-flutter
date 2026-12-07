import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:supabase_common/supabase_common.dart';

/// JWT Header structure
class JwtHeader {
  const JwtHeader({
    this.algorithm,
    this.keyId,
    this.type,
  });

  factory JwtHeader.fromJson(Map<String, dynamic> json) {
    return JwtHeader(
      algorithm: json.field('alg'),
      keyId: json.field('kid'),
      type: json.field('typ'),
    );
  }

  /// Algorithm used to sign the JWT (e.g., 'RS256', 'ES256', 'HS256'), or null
  /// when the header does not declare one.
  final String? algorithm;

  /// Key ID - identifies which key was used to sign the JWT
  final String? keyId;

  /// Token type - typically 'JWT'
  final String? type;

  Map<String, dynamic> toJson() {
    return {
      'alg': ?algorithm,
      'kid': ?keyId,
      'typ': ?type,
    };
  }
}

/// JWT Payload structure with standard claims
class JwtPayload {
  JwtPayload({
    this.issuer,
    this.subject,
    this.audience,
    this.expiresAt,
    this.notBefore,
    this.issuedAt,
    this.jwtId,
    Map<String, dynamic>? claims,
  }) : claims = claims ?? {};

  /// Every field of [json] is kept in [claims], including the standard ones
  /// already exposed as typed fields.
  factory JwtPayload.fromJson(Map<String, dynamic> json) {
    return JwtPayload(
      issuer: json.field('iss'),
      subject: json.field('sub'),
      audience: json['aud'],
      expiresAt: json.field<num?>('exp')?.toInt(),
      notBefore: json.field<num?>('nbf')?.toInt(),
      issuedAt: json.field<num?>('iat')?.toInt(),
      jwtId: json.field('jti'),
      claims: Map<String, dynamic>.of(json),
    );
  }

  /// Issuer - identifies principal that issued the JWT
  final String? issuer;

  /// Subject - identifies the subject of the JWT
  final String? subject;

  /// Audience - identifies recipients that the JWT is intended for
  final dynamic audience;

  /// Expiration time - timestamp after which the JWT must not be accepted
  final int? expiresAt;

  /// Not Before - timestamp before which the JWT must not be accepted
  final int? notBefore;

  /// Issued At - timestamp when the JWT was issued
  final int? issuedAt;

  /// JWT ID - unique identifier for the JWT
  final String? jwtId;

  /// Additional claims stored in the payload
  final Map<String, dynamic> claims;

  /// Converts this to a JSON-encodable map, equivalent to [claims].
  Map<String, dynamic> toJson() {
    return Map.of(claims);
  }
}

/// Decoded JWT structure
class DecodedJwt {
  const DecodedJwt({
    required this.header,
    required this.payload,
    required this.signature,
    required this.raw,
  });

  /// JWT header
  final JwtHeader header;

  /// JWT payload
  final JwtPayload payload;

  /// JWT signature as raw bytes
  final List<int> signature;

  /// Raw encoded parts of the JWT
  final JwtRawParts raw;
}

/// Raw encoded parts of a JWT
class JwtRawParts {
  const JwtRawParts({
    required this.header,
    required this.payload,
    required this.signature,
  });

  /// Raw base64url encoded header
  final String header;

  /// Raw base64url encoded payload
  final String payload;

  /// Raw base64url encoded signature
  final String signature;
}

/// Response from getClaims method
class GetClaimsResponse {
  const GetClaimsResponse({
    required this.claims,
    required this.header,
    required this.signature,
  });

  /// JWT claims from the payload
  final JwtPayload claims;

  /// JWT header
  final JwtHeader header;

  /// JWT signature
  final List<int> signature;
}

/// Options for getClaims method
class GetClaimsOptions {
  const GetClaimsOptions({
    this.allowExpired = false,
  });

  /// If set to `true`, the `exp` claim will not be validated against the
  /// current time. This allows you to extract claims from expired JWTs without
  /// getting an error. The signature and the `nbf` claim are still checked.
  /// When no JWT is given, an expired session is refreshed first.
  final bool allowExpired;
}

/// A JSON Web Key Set (JWKS), as published by Supabase Auth's
/// `/.well-known/jwks.json` endpoint.
class JWKSet {
  const JWKSet({required this.keys});

  /// Throws a [FormatException] when [json] has no `keys` array, which a JWK
  /// Set requires.
  factory JWKSet.fromJson(Map<String, dynamic> json) {
    final keys = json
        .requiredListOf<Map<String, dynamic>>('keys')
        .map(JWK.fromJson)
        .toList();
    return JWKSet(keys: keys);
  }

  /// The keys in this set.
  final List<JWK> keys;

  Map<String, dynamic> toJson() {
    return {
      'keys': keys.map((e) => e.toJson()).toList(),
    };
  }
}

/// JSON Web Key (JWK) representation.
class JWK {
  JWK({
    required this.keyType,
    required this.keyOperations,
    this.algorithm,
    this.keyId,
    Map<String, dynamic>? additionalProperties,
  }) : _additionalProperties = additionalProperties ?? {};

  factory JWK.fromJson(Map<String, dynamic> json) {
    final keyType = json.field<String>('kty');
    final keyOperations = json.listOf<String>('key_ops') ?? [];
    final algorithm = json.field<String?>('alg');
    final keyId = json.field<String?>('kid');

    final Map<String, dynamic> additionalProperties = Map.of(json);
    additionalProperties.remove('kty');
    additionalProperties.remove('key_ops');
    additionalProperties.remove('alg');
    additionalProperties.remove('kid');

    return JWK(
      keyType: keyType,
      keyOperations: keyOperations,
      algorithm: algorithm,
      keyId: keyId,
      additionalProperties: additionalProperties,
    );
  }

  /// The "kty" (key type) parameter identifies the cryptographic algorithm
  /// family used with the key, such as "RSA" or "EC".
  final String keyType;

  /// The "key_ops" (key operations) parameter identifies the cryptographic
  /// operations for which the key is intended to be used.
  final List<String> keyOperations;

  /// The "alg" (algorithm) parameter identifies the algorithm intended for
  /// use with the key.
  final String? algorithm;

  /// The "kid" (key ID) parameter is used to match a specific key.
  final String? keyId;

  /// Additional arbitrary properties of the JWK.
  final Map<String, dynamic> _additionalProperties;

  /// Allows accessing additional properties using operator[].
  dynamic operator [](String key) => switch (key) {
    'kty' => keyType,
    'key_ops' => keyOperations,
    'alg' => algorithm,
    'kid' => keyId,
    _ => _additionalProperties[key],
  };

  /// Converts this [JWK] to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'kty': keyType,
      'key_ops': keyOperations,
      'alg': ?algorithm,
      'kid': ?keyId,
      ..._additionalProperties,
    };
  }

  /// The public key for verifying JWTs signed with this JWK, an
  /// [RSAPublicKey] for `RSA` keys and an [ECPublicKey] for `EC` keys.
  JWTKey get publicKey => JWTKey.fromJWK(
    Map.of(toJson())..removeWhere((key, _) => _privateParameters.contains(key)),
  );

  static const _privateParameters = {'d', 'p', 'q', 'dp', 'dq', 'qi', 'oth'};
}
