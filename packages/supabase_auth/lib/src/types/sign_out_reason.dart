/// The reason why an [AuthChangeEvent.signedOut] event was emitted.
///
/// Available on [AuthSignedOut.reason] and lets listeners distinguish an
/// explicit sign out from an involuntary one, such as an expired session,
/// without inspecting error messages.
enum SignOutReason {
  /// The user explicitly signed out by calling [AuthClient.signOut].
  userInitiated,

  /// The session could no longer be refreshed because its refresh token was
  /// rejected (invalid or expired), so the session was removed.
  ///
  /// Matches the [ErrorCode.sessionExpired] thrown on the stream, except when
  /// [AuthClient.signOut] with [SignOutScope.others] removed the session,
  /// which throws an [AuthSessionsNotRevokedException] instead.
  sessionExpired,

  /// A stored session could not be recovered because it could not be parsed
  /// or was missing required data, so the session was removed. Emitted after
  /// [AuthChangeEvent.initialSession] when the session persisted by an earlier
  /// run cannot be restored.
  sessionMissing,
}
