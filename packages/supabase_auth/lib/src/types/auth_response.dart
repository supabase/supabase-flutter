import 'package:clock/clock.dart';
import 'package:supabase_auth/supabase_auth.dart';
import 'package:supabase_common/supabase_common.dart';

/// Response of `AuthClient.signUp` and `AuthClient.verifyOTP`, the two calls
/// that can complete without issuing a session.
class AuthResponse {
  AuthResponse({
    this.session,
    User? user,
  }) : user = user ?? session?.user;

  /// Instantiates an `AuthResponse` object from json response.
  ///
  /// [receivedAt] is the [Session.receivedAt] of the session, and defaults to
  /// now.
  AuthResponse.fromJson(Map<String, dynamic> json, {DateTime? receivedAt})
    : this(
        session: json['access_token'] == null
            ? null
            : Session.fromJson(json, receivedAt: receivedAt ?? clock.now()),
        user: json['id'] == null ? null : User.fromJson(json),
      );

  /// The new session, `null` when the call did not create one, for example
  /// a sign-up that requires email confirmation first.
  final Session? session;

  /// The user, taken from [session] when not overridden.
  final User? user;
}

/// Response of OAuth signin
class OAuthResponse {
  const OAuthResponse({
    required this.provider,
    required this.url,
    this.flowId,
  });

  /// The provider the user was sent to.
  final OAuthProvider provider;

  /// The provider's authorization URL to send the user to.
  final Uri url;

  /// Identifier of the PKCE flow this call started.
  ///
  /// Pass it as the `flowId` of [AuthClient.exchangeCodeForSession] to
  /// exchange the auth code with this flow's code verifier when several flows
  /// are pending at the same time. `null` when the client is not using the PKCE
  /// flow.
  ///
  /// The id only selects a verifier held in storage, it never contains the
  /// verifier itself.
  final String? flowId;
}

/// Response of `AuthClient.getSSOSignInUrl`.
class SSOResponse {
  /// Creates an [SSOResponse].
  const SSOResponse({required this.url, this.flowId});

  /// The identity provider's authorization URL to send the user to.
  final Uri url;

  /// Identifier of the PKCE flow this call started.
  ///
  /// Pass it as the `flowId` of [AuthClient.exchangeCodeForSession] to
  /// exchange the auth code with this flow's code verifier when several flows
  /// are pending at the same time. `null` when the client is not using the PKCE
  /// flow.
  ///
  /// The id only selects a verifier held in storage, it never contains the
  /// verifier itself.
  final String? flowId;
}

/// Response that contains a user
class UserResponse {
  UserResponse.fromJson(Map<String, dynamic> json)
    : user = json['id'] == null ? null : User.fromJson(json);

  /// The user.
  final User? user;
}

/// Response of [AuthAdminApi.listUsers], a page of users together with the
/// pagination metadata the server reports for it.
class ListUsersResponse {
  const ListUsersResponse({
    required this.users,
    this.total,
    this.nextPage,
    this.lastPage,
    this.audience,
  });

  /// The users on the requested page.
  final List<User> users;

  /// Total number of users across all pages, from the `X-Total-Count`
  /// response header.
  final int? total;

  /// The page to request next, or `null` when the requested page was the last
  /// one. Read from the `next` link of the `Link` response header.
  final int? nextPage;

  /// The number of the last page. Read from the `last` link of the `Link`
  /// response header.
  final int? lastPage;

  /// The audience the users belong to, from the `aud` field of the response
  /// body.
  final String? audience;
}

/// The response of `AuthClient.signInWithOtp`.
class SignInWithOtpResponse {
  const SignInWithOtpResponse({
    this.messageId,
  });

  /// Only set for phone sign-ins
  final String? messageId;
}

/// The response of `AuthClient.resend`.
class ResendResponse {
  const ResendResponse({
    this.messageId,
  });

  /// Only set for phone resend
  final String? messageId;
}

/// What `AuthClient.getSessionFromUrl` found in a URL.
sealed class AuthSessionUrlResult {
  const AuthSessionUrlResult();
}

/// A session from a URL, or from a code passed to
/// `AuthClient.exchangeCodeForSession`.
class AuthSessionUrlResponse extends AuthSessionUrlResult {
  const AuthSessionUrlResponse({
    required this.session,
    required this.redirectType,
  });

  /// The session obtained from the URL.
  final Session session;

  /// What the URL completed, the same for PKCE codes and implicit links.
  final AuthRedirectType redirectType;
}

/// A URL from the first of the two confirmation links of an email change.
///
/// The server accepted that link and waits for the other one, so no session
/// changed and no event was emitted.
class AuthSessionUrlEmailChangePending extends AuthSessionUrlResult {
  const AuthSessionUrlEmailChangePending({required this.message});

  /// The message of the server, which asks the user to open the link sent to
  /// the other address.
  final String message;
}

/// A URL that is not an auth redirect, which is left to the app.
class AuthSessionUrlNotAuthRedirect extends AuthSessionUrlResult {
  const AuthSessionUrlNotAuthRedirect();
}

/// What a callback URL handed to `AuthClient.getSessionFromUrl` or a code
/// handed to `AuthClient.exchangeCodeForSession` completed.
enum AuthRedirectType {
  /// A sign-in, sign-up, magic link, invite or OAuth sign-in, which emits
  /// [AuthChangeEvent.signedIn].
  signIn,

  /// A password reset started by `AuthClient.resetPasswordForEmail`, which
  /// emits [AuthChangeEvent.passwordRecovery].
  passwordRecovery,

  /// An email change started by `AuthClient.updateUser`, which emits
  /// [AuthChangeEvent.userUpdated] when the client held a session of the same
  /// user, and [AuthChangeEvent.signedIn] otherwise.
  emailChange,

  /// An identity link started by `AuthClient.getLinkIdentityUrl` with the
  /// PKCE flow, which emits [AuthChangeEvent.userUpdated] when the client held
  /// a session of the same user, and [AuthChangeEvent.signedIn] otherwise.
  linkIdentity,
}

/// The response of `AuthAdminApi.generateLink`.
class GenerateLinkResponse {
  GenerateLinkResponse.fromJson(Map<String, dynamic> json)
    : properties = GenerateLinkProperties.fromJson(json),
      user = User.fromJson(json);

  /// The generated link and its associated metadata.
  final GenerateLinkProperties properties;

  /// The user the link was generated for.
  final User user;
}

/// The generated link and its associated metadata, part of a
/// [GenerateLinkResponse].
class GenerateLinkProperties {
  GenerateLinkProperties.fromJson(Map<String, dynamic> json)
    : actionLink = json.field('action_link') ?? '',
      emailOtp = json.field('email_otp') ?? '',
      hashedToken = json.field('hashed_token') ?? '',
      redirectTo = json.field('redirect_to') ?? '',
      verificationType = GenerateLinkType.fromValue(
        json.field('verification_type'),
      );

  /// The email link to send to the user. The action_link follows the following
  /// format:
  /// auth/v1/verify?type={verification_type}&token={hashed_token}&redirect_to={redirect_to}
  final String actionLink;

  /// The raw email OTP. You should send this in the email if you want your
  /// users to verify using an OTP instead of the action link.
  final String emailOtp;

  /// The hashed token appended to the action link.
  final String hashedToken;

  /// The URL appended to the action link.
  final String redirectTo;

  /// The verification type that the email link is associated to.
  final GenerateLinkType verificationType;
}
