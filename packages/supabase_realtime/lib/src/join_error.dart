import 'package:meta/meta.dart';

/// Whether a join error [response] marks the error as permanent with
/// `retryable` set to `false`, which ends the subscription instead of
/// rejoining it.
@internal
bool endsSubscription(Object? response) =>
    response is Map && response['retryable'] == false;

/// Whether a join error [reason] carries one of the rate limit codes after
/// which the next rejoin waits the long rejoin delay.
@internal
bool isRateLimited(String reason) =>
    _rateLimitCodes.contains(joinErrorCode(reason));

const _rateLimitCodes = {
  'ChannelRateLimitReached',
  'ConnectionRateLimitReached',
  'ClientJoinRateLimitReached',
  'DatabaseConnectionRateLimitReached',
};

/// The code in front of the first `:` of a join error [reason], or `null` for
/// the reasons the server sends without one. A prefix with whitespace is
/// prose, not a code.
@internal
String? joinErrorCode(String reason) {
  final separator = reason.indexOf(':');
  if (separator <= 0) {
    return null;
  }
  final prefix = reason.substring(0, separator).trim();
  return prefix.isEmpty || prefix.contains(_whitespace) ? null : prefix;
}

final _whitespace = RegExp(r'\s');
