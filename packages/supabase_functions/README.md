<br />
<p align="center">
  <a href="https://supabase.com">
    <img alt="Supabase Logo" width="300" src="https://raw.githubusercontent.com/supabase/supabase/master/packages/common/assets/images/logo-preview.jpg">
  </a>

  <h1 align="center">supabase_functions</h1>

  <p align="center">
    Dart client library to interact with
    <a href="https://supabase.com/docs/guides/functions">Supabase Edge Functions</a>.
  </p>

  <p align="center">
    <a href="https://supabase.com/docs/guides/functions">Guides</a>
    ·
    <a href="https://supabase.com/docs/reference/dart/functions-invoke">Reference Docs</a>
  </p>
</p>

<div align="center">

[![pub package](https://img.shields.io/pub/v/supabase_functions.svg)](https://pub.dev/packages/supabase_functions)
[![pub test](https://github.com/supabase/supabase-flutter/workflows/Test/badge.svg)](https://github.com/supabase/supabase-flutter/actions?query=workflow%3ATest)

</div>

> **Note**
>
> This package was published as `functions_client` up to and including v2. That package is
> discontinued in favour of `supabase_functions`.

## Usage

In an app that uses `supabase` or `supabase_flutter`, invoke functions
through `supabase.functions`, which sends the API key and the access token of
the signed-in user for you:

```dart
final response = await supabase.functions.invoke(
  'hello-world',
  body: {'name': 'Ada'},
);
print('${response.statusCode}: ${response.data}');
print(response.headers['content-type']);
```

`data` depends on the `Content-Type` of the response: `application/json` and
every `+json` type are decoded, with an empty body as `null`,
`text/event-stream` is a `ByteStream` to listen to, every other `text/` type,
`application/xml`, a `+xml` type, `application/javascript`, a type other than
`application/octet-stream` with a `charset`, or no `Content-Type` at all is a
`String`, and every other type, such as `application/octet-stream`, an image or
a PDF, is a `Uint8List`. The `details` of an error response follow the
same rule, except that a `text/event-stream` body and JSON that does not parse
are a `String`. The response headers are in `headers`.

Standalone, create a `FunctionsClient` with the functions URL of your project
and the `apikey` header. Pass `accessToken` to send the token of a signed-in
user as `Authorization: Bearer <token>`. With a legacy JWT anon key, a
function that verifies the JWT also needs the key as
`Authorization: Bearer <key>` when no user is signed in:

```dart file
import 'package:supabase_functions/supabase_functions.dart';

Future<void> main() async {
  final functions = FunctionsClient(
    'https://your-project.supabase.co/functions/v1',
    {'apikey': 'your-publishable-key'},
  );

  try {
    final response = await functions.invoke(
      'hello-world',
      method: HttpMethod.get,
      queryParameters: {'name': 'Ada'},
      region: FunctionsRegion.euWest1,
    );
    print(response.data);
  } on FunctionsApiException catch (error) {
    print('The function failed: ${error.statusCode} ${error.details}');
  } on FunctionsException catch (error) {
    print('The invocation failed: ${error.message}');
  } finally {
    await functions.dispose();
  }
}
```

A non-2xx response throws a `FunctionsApiException` with the status code and
the response body as `details`. A request that gets no response throws a
`FunctionsFetchException`, and an error of the Supabase relay a
`FunctionsRelayException`. All three extend `FunctionsException`. When the
error body is a JSON object, its `message` and `code` become the `message` and
`errorCode` of the exception.

## Supabase Service Compatibility

`supabase_functions` only guarantees compatibility with the [latest Supabase
Edge Runtime release](https://github.com/supabase/edge-runtime/releases). Older
Supabase Edge Runtime releases are supported on a best-effort basis, but
compatibility is not guaranteed.

If you self-host the Supabase Edge Runtime, we recommend upgrading to the latest
release when upgrading this SDK.

## Docs

The docs can be found on the official Supabase website.

- [Dart reference](https://supabase.com/docs/reference/dart/functions-invoke)
- [Edge Functions guide](https://supabase.com/docs/guides/functions)

## License

This repo is licensed under MIT.

## Credits

- https://github.com/supabase/functions-js - ported from supabase/functions-js fork
