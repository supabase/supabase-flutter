/// How the realtime socket follows the app lifecycle.
///
/// By default `Supabase` keeps the realtime socket open when the app is
/// paused. The operating system may close it while the app is suspended, so
/// when the app returns to the foreground the socket is probed with
/// `RealtimeClient.probeConnection`, which replaces it if the server does not
/// answer within a few seconds. A socket that closed in the meantime is
/// reconnected, and every channel that was joined is rejoined, unless the app
/// closed it itself with `RealtimeClient.disconnect`. The app being detached
/// disconnects the socket.
///
/// Set [disconnectAfterPause] to disconnect the socket once the app has been
/// paused for that long. Use [RealtimeLifecycleOptions.manual] to keep the
/// socket out of the app lifecycle altogether.
class RealtimeLifecycleOptions {
  const RealtimeLifecycleOptions({this.disconnectAfterPause}) : managed = true;

  /// Leaves the realtime socket alone when the app is paused or resumed.
  ///
  /// The socket stays open in the background until the operating system
  /// closes it, after which the realtime client reconnects and rejoins its
  /// channels by itself once the app runs again. No probe runs when the app
  /// returns to the foreground.
  const RealtimeLifecycleOptions.manual()
    : managed = false,
      disconnectAfterPause = null;

  /// Whether the realtime socket is disconnected, reconnected and probed as
  /// the app is paused and resumed.
  final bool managed;

  /// How long the app has to stay paused before the socket is disconnected,
  /// or null to keep the socket open however long the app is paused.
  ///
  /// [Duration.zero] disconnects the socket as soon as the app is paused. When
  /// the app is resumed before this has passed the socket stays open and is
  /// probed. The pause is measured in wall-clock time, so a pause that
  /// outlasted this while the operating system had the app suspended still
  /// disconnects and reconnects the socket when the app is next resumed.
  final Duration? disconnectAfterPause;
}
