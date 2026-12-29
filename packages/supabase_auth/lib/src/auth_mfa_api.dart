part of 'auth_client.dart';

/// API namespace for managing the signed-in user's MFA factors, exposed on
/// `AuthClient.mfa`.
class AuthMFAApi {
  AuthMFAApi({required AuthClient client, required AuthFetch fetch})
    : _client = client,
      _fetch = fetch,
      recoveryCodes = AuthMFARecoveryCodesApi(client: client, fetch: fetch);
  final AuthClient _client;
  final AuthFetch _fetch;

  /// Namespace for the MFA recovery codes API methods.
  ///
  /// {@macro auth_mfa_recovery_codes_api}
  @experimental
  final AuthMFARecoveryCodesApi recoveryCodes;

  String _factorUrl(String factorId) =>
      '${_client._url}/factors/'
      '${encodePathSegment(factorId, name: 'factorId')}';

  /// Unenroll removes a MFA factor.
  ///
  /// A user has to have an `aal2` authenticator level in order to unenroll a
  /// `verified` factor.
  Future<AuthMFAUnenrollResponse> unenroll(String factorId) async {
    final accessToken = await _client._userAccessToken();

    final data = await _fetch.requestObject(
      _factorUrl(factorId),
      HttpMethod.delete,
      options: AuthRequestOptions(
        headers: _client._headers,
        jwt: accessToken,
      ),
    );

    return AuthMFAUnenrollResponse.fromJson(data);
  }

  /// Starts the enrollment process for a new Multi-Factor Authentication (MFA)
  /// factor. This method creates a new `unverified` factor.
  ///
  /// For TOTP: To verify a factor, present the QR code or secret to the user
  /// and ask them to add it to their authenticator app. For Phone: Enrolling
  /// does not send an SMS. Call [challenge] to send the verification code.
  ///
  /// The user has to enter the code from their authenticator app or SMS to
  /// verify it.
  ///
  /// Upon verifying a factor, all other sessions are logged out and the current
  /// session's authenticator level is promoted to `aal2`.
  ///
  /// [factorType] : Type of factor being enrolled.
  ///
  /// [issuer] : Domain which the user is enrolled with (TOTP only).
  ///
  /// [friendlyName] : Human readable name assigned to the factor.
  ///
  /// [phone] : Phone number to enroll for Phone factor type.
  Future<AuthMFAEnrollResponse> enroll({
    FactorType factorType = FactorType.totp,
    String? issuer,
    String? friendlyName,
    String? phone,
  }) async {
    if (factorType != FactorType.totp && factorType != FactorType.phone) {
      throw ArgumentError(
        'Invalid arguments, unsupported factor type for enroll: '
        '${factorType.name}.',
      );
    }
    final body = {
      'friendly_name': ?friendlyName,
      'factor_type': factorType.snakeCase,
      if (factorType == FactorType.totp) 'issuer': ?issuer,
      if (factorType == FactorType.phone) 'phone': ?phone,
    };

    final json = await _fetch.requestObject(
      '${_client._url}/factors',
      HttpMethod.post,
      options: AuthRequestOptions(
        headers: _client._headers,
        body: body,
        jwt: await _client._userAccessToken(),
      ),
    );

    final totp = factorType == FactorType.totp
        ? json.field<Map<String, dynamic>?>('totp')
        : null;
    if (totp != null) {
      totp['qr_code'] = 'data:image/svg+xml;utf-8,${totp['qr_code']}';
    }

    return AuthMFAEnrollResponse.fromJson(json);
  }

  /// Verifies a code against a [challengeId].
  ///
  /// The verification [code] is provided by the user by entering a code seen in
  /// their authenticator app.
  ///
  /// Returns the upgraded `aal2` session, which also becomes the current one.
  ///
  /// Throws an [AuthSessionMissingException] and stores nothing when the user
  /// signed out, or another session replaced theirs, before the response
  /// arrived. The server has still applied the request, so do not retry it.
  Future<Session> verify({
    required String factorId,
    required String challengeId,
    required String code,
  }) async {
    final sentFor = await _client._userSession();

    final response = await _fetch.requestWithResponse(
      '${_factorUrl(factorId)}/verify',
      HttpMethod.post,
      options: AuthRequestOptions(
        headers: _client._headers,
        body: {
          'challenge_id': challengeId,
          'code': code,
        },
        jwt: sentFor.accessToken,
      ),
    );

    return _client._saveSessionIssuedFor(
      sentFor,
      _client._sessionFromResponse(response),
      AuthChangeEvent.mfaChallengeVerified,
    );
  }

  /// Prepares a challenge used to verify that a user has access to a MFA
  /// factor.
  ///
  /// [factorId] System assigned identifier for authenticator device as returned
  /// by enroll
  ///
  /// [channel] Messaging channel to use for phone factors (e.g. whatsapp or
  /// sms). Defaults to the server's behavior (sms) when omitted.
  Future<AuthMFAChallengeResponse> challenge({
    required String factorId,
    OtpChannel? channel,
  }) async {
    final accessToken = await _client._userAccessToken();

    final data = await _fetch.requestObject(
      '${_factorUrl(factorId)}/challenge',
      HttpMethod.post,
      options: AuthRequestOptions(
        headers: _client._headers,
        body: channel == null ? null : {'channel': channel.name},
        jwt: accessToken,
      ),
    );

    return AuthMFAChallengeResponse.fromJson(data);
  }

  /// Helper method which creates a challenge and immediately uses the given
  /// code to verify against it thereafter.
  ///
  /// The verification code is provided by the user by entering a code seen in
  /// their authenticator app.
  Future<Session> challengeAndVerify({
    required String factorId,
    required String code,
  }) async {
    final challengeResponse = await challenge(factorId: factorId);
    return verify(
      factorId: factorId,
      challengeId: challengeResponse.id,
      code: code,
    );
  }

  /// Returns the list of MFA factors enabled for this user.
  ///
  /// Fetches the user from the server to get the latest list of factors, and
  /// stores it on the current session so [getAuthenticatorAssuranceLevel]
  /// sees them too.
  Future<AuthMFAListFactorsResponse> listFactors() async {
    final user = (await _client.getUser()).user;
    final session = _client.currentSession;
    if (user != null && session != null && session.user.id == user.id) {
      _client._saveSession(session.copyWith(user: user));
    }
    final factors = user?.factors ?? [];
    final totp = factors
        .where(
          (factor) =>
              factor.factorType == FactorType.totp &&
              factor.status == FactorStatus.verified,
        )
        .toList();
    final phone = factors
        .where(
          (factor) =>
              factor.factorType == FactorType.phone &&
              factor.status == FactorStatus.verified,
        )
        .toList();
    final webauthn = factors
        .where(
          (factor) =>
              factor.factorType == FactorType.webauthn &&
              factor.status == FactorStatus.verified,
        )
        .toList();
    final recoveryCode = factors
        .where(
          (factor) =>
              factor.factorType == FactorType.recoveryCode &&
              factor.status == FactorStatus.verified,
        )
        .toList();

    return AuthMFAListFactorsResponse(
      all: factors,
      totp: totp,
      phone: phone,
      webauthn: webauthn,
      recoveryCode: recoveryCode,
    );
  }

  /// Returns the Authenticator Assurance Level (AAL) for the active session.
  ///
  /// You can use this to check whether the current user needs to be shown a
  /// screen to verify their MFA factors.
  AuthMFAGetAuthenticatorAssuranceLevelResponse
  getAuthenticatorAssuranceLevel() {
    final session = _client.currentSession;
    if (session == null) {
      return AuthMFAGetAuthenticatorAssuranceLevelResponse(
        currentLevel: null,
        nextLevel: null,
        currentAuthenticationMethods: [],
      );
    }
    final payload = decodeJwtPayload(session.accessToken).claims;

    final currentLevel = AuthenticatorAssuranceLevel.values.firstWhereOrNull(
      (level) => level.name == payload['aal'],
    );

    var nextLevel = currentLevel;

    if (session.user.factors?.any(
          (factor) => factor.status == FactorStatus.verified,
        ) ??
        false) {
      nextLevel = AuthenticatorAssuranceLevel.aal2;
    }

    final amr = (payload.listOf<Map<String, dynamic>>('amr') ?? [])
        .map(AuthenticationMethodReferenceEntry.fromJson)
        .toList();
    return AuthMFAGetAuthenticatorAssuranceLevelResponse(
      currentLevel: currentLevel,
      nextLevel: nextLevel,
      currentAuthenticationMethods: amr,
    );
  }
}
