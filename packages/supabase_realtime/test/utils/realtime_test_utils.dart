import 'dart:async';
import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:supabase_realtime/supabase_realtime.dart';
import 'package:supabase_common/testing.dart';
import 'package:supabase_test/supabase_test.dart';

export 'package:supabase_common/testing.dart';
export 'package:supabase_test/supabase_test.dart';

const _postgresEndpoint = (
  host: localStackHost,
  port: localStackDatabasePort,
  database: localStackDatabaseName,
  username: localStackDatabaseUsername,
  password: localStackDatabasePassword,
);

/// Generates an HS256 JWT signed with [localStackJwtSecret] that the Realtime
/// server accepts as the connection apikey.
///
/// A negative [expiresIn] generates a token that has already expired.
String generateRealtimeToken({
  String role = 'anon',
  Duration expiresIn = const Duration(hours: 1),
}) {
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  return signedTestJwt({
    'role': role,
    'iat': now,
    'exp': now + expiresIn.inSeconds,
  }, secret: localStackJwtSecret);
}

/// Creates a [RealtimeClient] connected to the local Supabase CLI Realtime
/// service.
///
/// [endpoint] defaults to [localStackRealtimeUrl].
RealtimeClient createRealtimeClient({String? token, String? endpoint}) {
  final apikey = token ?? generateRealtimeToken();
  return RealtimeClient(
    endpoint ?? localStackRealtimeUrl,
    parameters: {'apikey': apikey},
    heartbeatInterval: const Duration(seconds: 5),
  );
}

/// Opens a direct Postgres connection to the test database. Used to mutate rows
/// so that postgres_changes events can be observed by the Realtime client.
///
/// [username] defaults to `postgres`. `supabase_admin` owns the `_realtime`
/// schema that holds the feature flags of the Realtime server.
Future<Connection> openPostgresConnection({String? username}) {
  return Connection.open(
    Endpoint(
      host: _postgresEndpoint.host,
      port: _postgresEndpoint.port,
      database: _postgresEndpoint.database,
      username: username ?? _postgresEndpoint.username,
      password: _postgresEndpoint.password,
    ),
    settings: const ConnectionSettings(sslMode: SslMode.disable),
  );
}

/// Returns true if the Realtime server answers an HTTP request, regardless of
/// the status code. Used to tell "server not up yet" apart from "server up but
/// rejecting the subscription".
Future<bool> _isRealtimeHttpReachable() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
  try {
    final request = await client
        .get(localStackHost, localStackPort, '/')
        .timeout(const Duration(seconds: 3));
    final response = await request.close().timeout(const Duration(seconds: 3));
    await response.drain<void>();
    return true;
  } catch (_) {
    return false;
  } finally {
    client.close(force: true);
  }
}

/// Primes the tenant's replication pipeline so that postgres_changes events are
/// delivered reliably.
///
/// On first use the Realtime server creates a replication slot asynchronously,
/// and any change made before the slot exists is missed. This repeatedly
/// inserts a sentinel row until a change event is observed, which proves the
/// pipeline is live, then cleans up the inserted rows.
Future<void> primePostgresChanges({
  Duration timeout = const Duration(seconds: 90),
}) async {
  final deadline = DateTime.now().add(timeout);
  final client = createRealtimeClient();
  final database = await openPostgresConnection();
  final received = Completer<void>();

  final channel = client.channel('postgres-changes-warmup');
  channel
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'todos',
      )
      .listen((_) {
        if (!received.isCompleted) received.complete();
      });

  final subscribed = Completer<void>();
  channel.onStatusChange.listen((change) {
    if (subscribed.isCompleted) return;
    if (change.status == RealtimeSubscribeStatus.subscribed) {
      subscribed.complete();
    } else if (change.status == RealtimeSubscribeStatus.channelError ||
        change.status == RealtimeSubscribeStatus.timedOut ||
        change.status == RealtimeSubscribeStatus.closed) {
      subscribed.completeError(
        StateError('warmup subscribe failed: ${change.status.name}'),
        StackTrace.current,
      );
    }
  });
  channel.subscribe();

  try {
    await subscribed.future.timeout(const Duration(seconds: 15));
    while (!received.isCompleted && DateTime.now().isBefore(deadline)) {
      await database.execute(
        "INSERT INTO public.todos (task) VALUES ('warmup')",
      );
      await Future.any([
        received.future,
        Future<void>.delayed(const Duration(seconds: 2)),
      ]);
    }
    if (!received.isCompleted) {
      throw StateError('postgres_changes did not become ready within $timeout');
    }
  } finally {
    await database.execute('TRUNCATE public.todos RESTART IDENTITY');
    await database.close();
    await client.removeAllChannels();
    await client.disconnect();
  }
}

/// Waits until the Realtime server is up and accepting subscriptions.
///
/// The server boots, runs migrations and seeds the tenant before it is ready,
/// which can take longer than the fixed wait in the CI workflow. This polls by
/// repeatedly trying to subscribe to a throwaway channel until it succeeds.
Future<void> waitForRealtimeServer({
  Duration timeout = const Duration(seconds: 180),
}) async {
  final deadline = DateTime.now().add(timeout);
  var attempts = 0;
  var httpReachable = false;
  var lastStatus = 'no subscribe callback received';
  Object? lastError;

  while (DateTime.now().isBefore(deadline)) {
    attempts++;
    httpReachable = await _isRealtimeHttpReachable();

    final client = createRealtimeClient();
    client.onStatusChange.listen(
      (_) {},
      onError: (Object error) => lastError = error,
    );

    final completer = Completer<bool>();
    final channel = client.channel('readiness-check');
    channel.onStatusChange.listen((change) {
      if (completer.isCompleted) return;
      lastStatus = change.status.name;
      if (change.error != null) lastError = change.error;
      if (change.status == RealtimeSubscribeStatus.subscribed) {
        completer.complete(true);
      } else if (change.status == RealtimeSubscribeStatus.channelError ||
          change.status == RealtimeSubscribeStatus.timedOut ||
          change.status == RealtimeSubscribeStatus.closed) {
        completer.complete(false);
      }
    });
    channel.subscribe();

    var ready = false;
    try {
      ready = await completer.future.timeout(const Duration(seconds: 12));
    } on TimeoutException catch (error) {
      lastError ??= error;
      lastStatus = 'subscribe timed out without a callback';
    } catch (error) {
      lastError = error;
    }

    await client.removeAllChannels();
    await client.disconnect();

    if (ready) {
      return;
    }
    await Future<void>.delayed(const Duration(seconds: 2));
  }
  throw StateError(
    'Realtime server did not become ready within $timeout after $attempts '
    'attempts. HTTP reachable: $httpReachable. Last subscribe status: '
    '$lastStatus. Last error: $lastError',
  );
}

/// Subscribes to [channel] and resolves with the terminal subscribe status.
Future<RealtimeSubscribeStatus> subscribeChannel(
  RealtimeChannel channel, {
  Duration timeout = const Duration(seconds: 15),
}) {
  final completer = Completer<RealtimeSubscribeStatus>();
  channel.onStatusChange.listen((change) {
    if (completer.isCompleted) return;
    if (change.status == RealtimeSubscribeStatus.subscribed) {
      completer.complete(change.status);
    } else if (change.status == RealtimeSubscribeStatus.channelError ||
        change.status == RealtimeSubscribeStatus.timedOut ||
        change.status == RealtimeSubscribeStatus.closed) {
      completer.completeError(
        StateError(
          'Failed to subscribe: ${change.status.name} (${change.error})',
        ),
        StackTrace.current,
      );
    }
  });
  channel.subscribe();
  return completer.future.timeout(timeout);
}

/// Polls [condition] until it returns true or the timeout elapses.
Future<void> waitUntil(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  throw TimeoutException('Condition not met within $timeout');
}
