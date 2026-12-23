import 'package:meta/meta.dart';
import 'package:supabase_common/supabase_common.dart';

/// Observes one HTTP attempt of a request that a
/// [PostgrestHttpTableExecutor] sends, for example to record it as a client
/// span.
///
/// The observer calls [send] exactly once, before its first `await`, to send
/// the attempt, and may pass headers to add to it, a `traceparent` for
/// example. [send] completes with the status code of the response, or with
/// the error the attempt failed with, so the observer awaits it.
///
/// The request goes on with what [send] produced as soon as the attempt
/// settles, without waiting for the observer to complete. An error the
/// observer throws is logged rather than failing the request, and an
/// observer that has not called [send] by the time it returns its future
/// has the attempt sent without it.
///
/// A request that is retried calls the observer once for each attempt.
@experimental
typedef PostgrestAttemptObserver =
    Future<void> Function(PostgrestAttempt attempt, PostgrestAttemptSend send);

/// Sends the attempt of a [PostgrestAttemptObserver] with [headers] added
/// and completes with the status code of the response.
///
/// A header the request already carries is not replaced.
@experimental
typedef PostgrestAttemptSend =
    Future<int> Function({Map<String, String> headers});

/// One HTTP attempt of a request, as a [PostgrestAttemptObserver] sees it.
@experimental
final class PostgrestAttempt {
  const PostgrestAttempt({
    required this.method,
    required this.url,
    required this.resendCount,
  });

  /// The HTTP method of the attempt.
  final HttpMethod method;

  /// The URL of the attempt, with the value of every query parameter
  /// replaced by `REDACTED` except `select`, `order`, `limit` and `offset`,
  /// so that it carries no filter values.
  final Uri url;

  /// The number of attempts sent before this one, `0` for the first.
  final int resendCount;
}

/// The query parameters whose values [redactPostgrestUrl] keeps, which
/// shape the response but carry no values of the rows.
const _safeQueryParameters = {'select', 'order', 'limit', 'offset'};

/// [url] with the value of every query parameter replaced by `REDACTED`
/// except the ones in [_safeQueryParameters].
@internal
Uri redactPostgrestUrl(Uri url) {
  if (!url.hasQuery) return url;
  final parameters = [
    for (final parameter in url.query.split('&'))
      if (parameter.isNotEmpty) _redactParameter(parameter),
  ];
  return url.replace(query: parameters.join('&'));
}

String _redactParameter(String parameter) {
  final separator = parameter.indexOf('=');
  final key = separator == -1 ? parameter : parameter.substring(0, separator);
  if (_safeQueryParameters.contains(Uri.decodeQueryComponent(key))) {
    return parameter;
  }
  return '$key=REDACTED';
}
