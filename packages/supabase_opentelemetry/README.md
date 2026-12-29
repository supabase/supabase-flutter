<br />
<p align="center">
  <a href="https://supabase.com">
    <img alt="Supabase Logo" width="300" src="https://raw.githubusercontent.com/supabase/supabase/master/packages/common/assets/images/logo-preview.jpg">
  </a>

  <h1 align="center">supabase_opentelemetry</h1>

  <p align="center">
    <a href="https://opentelemetry.io">OpenTelemetry</a> instrumentation for the Supabase Dart and
    Flutter clients.
  </p>

  <p align="center">
    <a href="https://supabase.com/docs/guides/observability/client-side-tracing">Guides</a>
  </p>
</p>

<div align="center">

[![pub package](https://img.shields.io/pub/v/supabase_opentelemetry.svg)](https://pub.dev/packages/supabase_opentelemetry)
[![pub test](https://github.com/supabase/supabase-flutter/workflows/Test/badge.svg)](https://github.com/supabase/supabase-flutter/actions?query=workflow%3ATest)

</div>

## Usage

Initialize an OpenTelemetry SDK, such as
[`dartastic_opentelemetry`](https://pub.dev/packages/dartastic_opentelemetry), and pass a
`SupabaseOpenTelemetry` interceptor to the client:

```dart file
import 'package:dartastic_opentelemetry/dartastic_opentelemetry.dart';
import 'package:supabase/supabase.dart';
import 'package:supabase_opentelemetry/supabase_opentelemetry.dart';

Future<SupabaseClient> createClient() async {
  await OTel.initialize(serviceName: 'my-app');
  return SupabaseClient(
    'https://xyzcompany.supabase.co',
    'publishable-key',
    interceptors: [SupabaseOpenTelemetry()],
  );
}
```

In Flutter, pass it to `Supabase.initialize` through `interceptors` instead.

## What is recorded

Each HTTP attempt of a request made through `client.table(...)` or the typed function calls of
`client.rpc` becomes a client span and one `http.client.request.duration` measurement, both
following the
[OpenTelemetry semantic conventions for HTTP clients](https://opentelemetry.io/docs/specs/semconv/http/http-spans/#http-client-span).
The span is named after the method and the path, `GET /rest/v1/books` for example, and is a child
of the span active when the request is made. The request carries the trace context of its span, so
the logs of your Supabase project link to it.

On top of the standard HTTP attributes, the span and the metric carry:

| Attribute                      | When           | Values                                                  |
| ------------------------------ | -------------- | ------------------------------------------------------- |
| `supabase.postgrest.operation` | Always         | `select`, `insert`, `update`, `upsert`, `delete`, `rpc` |
| `supabase.postgrest.table`     | Table requests | `books`                                                 |
| `supabase.postgrest.function`  | Function calls | `get_scores`                                            |

The span records the URL in `url.full` with the value of every query parameter replaced by
`REDACTED`, except `select`, `order`, `limit` and `offset`, so filter values never leave the app.
The metric records no URL.

The untyped `client.from(...)` and `client.rpc(...)` calls are not recorded.
