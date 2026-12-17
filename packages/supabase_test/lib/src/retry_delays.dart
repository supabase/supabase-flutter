import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';

/// Awaits [body] with every retry the Supabase clients make in it sent at
/// once, instead of after its backoff or `Retry-After` delay.
///
/// Which requests are retried and how often stays the same, so a test of
/// retry handling runs without waiting for the real delays. Pair it with
/// `testSupabaseClient(autoRetry: true)`, which otherwise retries nothing:
///
/// ```dart
/// final httpClient = MockSupabaseHttpClient()
///   ..stubStatuses([503, 503, 200], body: []);
/// final supabase = testSupabaseClient(
///   httpClient: httpClient,
///   autoRetry: true,
/// );
/// addTearDown(supabase.dispose);
///
/// final rows = await withoutRetryDelays(
///   () => supabase.from('todos').select(),
/// );
/// ```
@visibleForTesting
Future<T> withoutRetryDelays<T>(Future<T> Function() body) =>
    runWithoutRetryDelays(body);
