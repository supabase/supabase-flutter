import 'package:meta/meta.dart';
import 'package:supabase_realtime/src/version.dart';
import 'package:supabase_common/supabase_common.dart';

/// Default values used by [RealtimeClient].
class RealtimeConstants {
  /// The default [RealtimeClient.timeout].
  static const Duration defaultTimeout = Duration(milliseconds: 10000);

  /// How long the server waits to confirm a Postgres changes subscription
  /// when [RealtimeChannelConfig.postgresChangesWaitTimeout] is not set.
  @internal
  static const Duration defaultPostgresChangesWaitTimeout = Duration(
    seconds: 15,
  );

  /// Added to the Postgres changes wait in the join timeout, covering the
  /// backoff the server takes before rejecting a join.
  @internal
  static const Duration postgresChangesWaitErrorGrace = Duration(seconds: 10);

  /// The default [RealtimeClient.connectionCloseTimeout].
  static const Duration defaultConnectionCloseTimeout = Duration(seconds: 6);

  /// The default [RealtimeClient.heartbeatInterval].
  static const Duration defaultHeartbeatInterval = Duration(seconds: 25);

  /// The WebSocket close code for a normal, expected closure.
  @internal
  static const int webSocketCloseNormal = 1000;

  /// The SDK name and version sent in the `version` field of a channel join.
  @internal
  static const joinVersion = 'realtime-dart/$version';

  /// The `X-Client-Info` header sent on every connection.
  @internal
  static final Map<String, String> defaultHeaders = {
    HttpHeader.clientInfo: buildClientInfoHeader('realtime-dart', version),
  };
}
