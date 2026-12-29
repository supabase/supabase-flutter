---
name: supabase-flutter-migrate-v3
description: >-
  Migrates a Dart or Flutter project from supabase_flutter v2 to v3, including the
  renamed gotrue, realtime_client, storage_client and functions_client
  packages. Generates a typed database schema with the Supabase CLI, applies
  every breaking change from the migration guide, and moves queries from the
  untyped from() API to the typed table() API. Use when the user asks to
  upgrade or migrate Supabase to v3, bumps supabase_flutter to ^3, or hits v3
  breaking changes.
---

# Migrate supabase_flutter from v2 to v3

The full migration guide is in
[references/migration-v2-v3.md](references/migration-v2-v3.md). Its section
headings name the symbol that changed, so search it for the symbol in a
compiler error or in the code you are changing. Every "Before" and "After"
snippet there is authoritative. This file is the order to apply it in and the
checks that make the migration complete.

## Rules

- Follow the steps in order. Do not skip the Supabase CLI check.
- Never write the table definitions by hand. They come from
  `supabase gen types --lang dart`, and the generated file is never edited.
- Every query ends up on the typed `table()` API unless it matches one of the
  exceptions in step 8. Report every exception to the user.
- Keep the behavior of the app. Where v3 changed a default, pin the v2
  behavior explicitly unless the user asks for the new one.
- Never pin a security default. The `https` requirement (`allowInsecureHttp`)
  and the rejected `access_token` links (`acceptImplicitTokens`) stay on.
  Report each affected site and ask the user, even when the app relied on the
  v2 behavior.
- Do not suppress analyzer errors or warnings to get a clean run. Fix them.
- Ask the user before a choice that changes runtime behavior and is not
  covered here.

## 1. Preflight

1. Read `pubspec.yaml`. Note which of these are dependencies and their
   versions: `supabase_flutter`, `supabase`, `gotrue`, `postgrest`,
   `realtime_client`, `storage_client`, `functions_client`.
2. Run `git status`. If the tree has changes other than the v3 upgrade of
   `pubspec.yaml` and `pubspec.lock` and the installed skills, ask the user
   to commit or stash them first so the migration is one reviewable diff.
3. Save the output of `flutter analyze` on v2. Issues that exist before the
   migration are the baseline, and step 9 is measured against it. If
   `git diff HEAD -- pubspec.yaml` shows an uncommitted upgrade to v3, take
   it with the committed `pubspec.yaml`:

   ```sh
   cp pubspec.yaml pubspec.yaml.v3
   cp pubspec.lock pubspec.lock.v3
   git restore --source=HEAD --worktree -- pubspec.yaml pubspec.lock
   flutter pub get
   flutter analyze
   mv pubspec.yaml.v3 pubspec.yaml
   mv pubspec.lock.v3 pubspec.lock
   flutter pub get
   ```

   Leave `pubspec.lock` out of `git restore` when it is not committed. If the
   first `flutter pub get` fails, skip `flutter analyze` and restore the v3 files.
   Then, as when the upgrade is already committed or there is no commit on
   v2, there is no baseline, and every issue in step 9 counts.
4. Check for a `supabase/` folder with `config.toml` and `migrations/`. It
   decides the source of the generated types in step 4.
5. Run `dart --version`, and `flutter --version` in a Flutter project. v3
   needs Dart 3.9 or newer, and `supabase_flutter` needs Flutter 3.35 or
   newer. If either is older, `flutter pub get` cannot resolve v3, so stop and
   ask the user to upgrade it first.

## 2. Supabase CLI 3.0.0 or newer

Dart generation requires Supabase CLI 3.0.0 or newer.

```sh
supabase --version
```

If the project runs the CLI through npm (a `supabase` entry in
`package.json`), check `npx supabase --version` instead.

If the command is missing or prints a version below `3.0.0`, stop and give
the user the command for their platform, then wait until the version check
passes:

| Install method          | Upgrade command                                                        |
| ----------------------- | ---------------------------------------------------------------------- |
| Homebrew (macOS, Linux) | `brew upgrade supabase/tap/supabase`                                   |
| npm                     | `npm install --save-dev supabase@latest`                               |
| Scoop (Windows)         | `scoop update supabase`                                                |
| Not installed           | https://supabase.com/docs/guides/local-development/cli/getting-started |

Do not continue on an older CLI and do not fall back to hand-written types.

## 3. Pin the changed `order()` defaults

v3 changed two defaults of `order()` without a compile error. Both pins
below mean the same thing on v2 and v3, so add them whether or not the
dependencies are upgraded yet, but before step 8 moves the queries:

```sh
grep -rnE '\.order\(' lib test bin
```

- A call without `ascending:` sorted descending on v2 and sorts ascending on
  v3. Add `ascending: false`.
- A query that sorts descending (including the ones you just changed) put
  `NULL`s last on v2 and puts them first on v3. When the column is nullable,
  add `nullsFirst: false`. This does not apply to `stream().order()`, which
  takes no null placement.

The direction pin applies to `stream().order()` too. The result is that every
`order()` call states its direction and, on a descending query of a nullable
column, its null placement.

## 4. Dependencies and the typed schema

Once `supabase_typegen` is added and its skills are installed below,
its `supabase-typegen-generate` skill has the details of the generator, its
options and its errors.

1. Update the dependencies. Use the newest 3.x version of each package;
   `flutter pub outdated` lists it, prereleases included.
   - `supabase_flutter` to 3.x.
   - Replace any direct dependency on a renamed package, and its imports:

     | v2                 | v3                   |
     | ------------------ | -------------------- |
     | `gotrue`           | `supabase_auth`      |
     | `realtime_client`  | `supabase_realtime`  |
     | `storage_client`   | `supabase_storage`   |
     | `functions_client` | `supabase_functions` |

     A direct dependency that only duplicates what `supabase_flutter` already
     re-exports can be removed instead.
2. Add the generator: `flutter pub add dev:supabase_typegen`.
3. Run `flutter pub get`.
4. Run `dart run skills@ get --all` again, with the `--agent` used before
   if there was one, to install the skills of `supabase_typegen`.
5. Generate the schema. Run `supabase gen types` in the directory of
   `pubspec.yaml`. The CLI finds the `supabase/` folder there or in a parent
   directory. When it is elsewhere, such as in a sibling directory, pass the
   directory that contains it with `--workdir`. Pick the source:
   - A `supabase/` folder with migrations: run `supabase start` (needs Docker)
     with the same `--workdir`, if any, then `supabase gen types --lang dart`.
   - A project linked with `supabase link`: `--remote`.
   - Otherwise ask the user for the project ref and use
     `--remote=<ref>`.

   Ask which schemas the app queries. Without `--schema`, the CLI generates
   `public` plus the schemas listed in `api.schemas` of
   `supabase/config.toml`. If that misses a schema the app uses, pass
   `--schema` once per schema, `public` included, since only the listed
   schemas are generated. Write to `lib/supabase_schema.g.dart` unless the
   project already has a generated-code convention:

   ```sh
   supabase gen types --lang dart > lib/supabase_schema.g.dart
   ```
6. Run `flutter analyze lib/supabase_schema.g.dart`. It must be clean. If it is
   not, report the error to the user rather than editing the file.

## 5. Mechanical renames

Apply these across the project before reading compiler errors, since they
remove most of them. The tables are in the reference:

- "The client packages are renamed": imports and the `GoTrue*` type names,
  such as `GoTrueClient` to `AuthClient`.
- "Abbreviations in the public API are spelled out": for example
  `queryParams:` to `queryParameters:` and `opts:` to `options:`.
- "Plural enum names singularized" and "One shared `SortDirection` for every
  sort direction".
- "Every deprecated API is gone": for example `User.confirmedAt` to
  `User.emailConfirmedAt` and `AuthUser` to `User`.
- `Supabase.initialize(anonKey: …)` to `publishableKey: …`, and remove the
  `debug:` argument. If the app wants console logs, add the
  `Logger.root.onRecord` listener from "The SDK no longer prints logs".

## 6. Compiler-driven pass

1. Run `flutter analyze`.
2. For each new error, search the reference for the symbol it names and apply
   the "After" form of that section.
3. Repeat until the only issues left are the baseline from step 1.

The sections that most often apply:

- "Sign-in methods that always issue a session return the `Session`":
  `signInWithPassword()` and others return the `Session` directly.
- "`AuthState` is a sealed class" and
  "`User.appMetadata` is an `AppMetadata` and `userMetadata` is never null".
- "Realtime listener callbacks are now streams": `onPostgresChanges`,
  `onBroadcast` and the connection callbacks.
- "The auth client persists the session itself": `localStorage:` and
  `LocalStorage` subclasses become an `AuthAsyncStorage`.
- "Service exceptions share one base" and "`FunctionsException` is sealed".
- "Automatic retry is a switch with a fixed rule".
- "Timestamps are `DateTime` instead of `String` or `int`".
- "`list()` is the cursor-based listing": `ListedFile.name` is the path within
  the bucket, and the listing is flat. Pass `withDelimiter: true` with a
  `prefix` ending in `/` to list one level, with the subfolders in `folders`,
  where the code browsed a folder. A page holds the server's default number
  of entries. Set `limit` and page with `nextCursor` where the code read
  every entry of a folder.
- "`rpc` is a getter", "`insert()` and `upsert()` no longer take filters" and
  "The rest client and its builders are stateless".
- "`supabasePersistSessionKey` is gone": drop the constant. A session a custom
  storage kept under it is moved to the new key on the first start, as long as
  the `AuthAsyncStorage` that replaces it reads the same store.

## 7. Changes the compiler will not catch

The reference lists these under "Changes the compiler will not catch", and each row links to its
section. Go through every row. Search with the given pattern, read every match, and fix or
confirm it. Keep a list of the sites you could not decide for the summary in step 9.

| Change                                                                                                                                                                                 | Search                                                                                         | Action                                                                                                                                                                                                                                                              |
| -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`order()` now sorts ascending by default](references/migration-v2-v3.md#order-now-sorts-ascending-by-default)                                                                         | `\.order\(`                                                                                    | Confirm step 3 covered every call.                                                                                                                                                                                                                                  |
| [`order()` no longer sends a null placement by default](references/migration-v2-v3.md#order-no-longer-sends-a-null-placement-by-default)                                               | `\.order\(`                                                                                    | Confirm step 3 covered every descending call.                                                                                                                                                                                                                       |
| [`RealtimeClient.connectionState` is now typed](references/migration-v2-v3.md#realtimeclientconnectionstate-is-now-typed)                                                              | `connectionState`                                                                              | Compare against `SocketState.open` and friends, not strings. Prefer `isConnected`.                                                                                                                                                                                  |
| [Channel results are typed](references/migration-v2-v3.md#channel-results-are-typed)                                                                                                   | `removeChannel\|unsubscribe\(\|removeAllChannels`                                              | Compare the `ChannelResponse`, not a string such as `'ok'`.                                                                                                                                                                                                         |
| [`HttpMethod` is one shared enum](references/migration-v2-v3.md#httpmethod-is-one-shared-enum)                                                                                         | `HttpMethod\.[a-z]+\.index`                                                                    | Persist `name` instead of `index`.                                                                                                                                                                                                                                  |
| [Confirming an email or phone change emits `userUpdated`](references/migration-v2-v3.md#confirming-an-email-or-phone-change-emits-userupdated)                                         | `AuthChangeEvent\.signedIn`                                                                    | Handle `userUpdated` where an email or phone change confirmation should be seen.                                                                                                                                                                                    |
| [Switching to another user's session emits `signedIn`](references/migration-v2-v3.md#switching-to-another-users-session-emits-signedin)                                                | `tokenRefreshed`                                                                               | A listener that noticed a new user on `tokenRefreshed` handles `signedIn` as well.                                                                                                                                                                                  |
| [`signOut()` only throws when the sessions could not be revoked](references/migration-v2-v3.md#signout-only-throws-when-the-sessions-could-not-be-revoked)                             | `signOut\(`                                                                                    | Read the reference and check what each `catch` around `signOut()` assumes about the device still being signed in.                                                                                                                                                   |
| [Enrolling a phone factor without a phone throws `AuthApiException`](references/migration-v2-v3.md#enrolling-a-phone-factor-without-a-phone-throws-authapiexception)                   | `FactorType\.phone`                                                                            | Catch `AuthApiException` with `errorCode` `validation_failed` instead of `ArgumentError`.                                                                                                                                                                           |
| [`signOut()` with `SignOutScope.others` throws without a session](references/migration-v2-v3.md#signout-with-signoutscopeothers-throws-without-a-session)                              | `SignOutScope\.others`                                                                         | Check for a session first, or catch `AuthSessionMissingException`.                                                                                                                                                                                                  |
| [An expired session is kept when `autoRefreshToken` is off](references/migration-v2-v3.md#an-expired-session-is-kept-when-autorefreshtoken-is-off)                                     | `autoRefreshToken: false`                                                                      | Check `Session.isExpired` or await `getSession()` instead of trusting a non-null `currentSession`.                                                                                                                                                                  |
| [Session expiry follows the time the device received the session](references/migration-v2-v3.md#session-expiry-follows-the-time-the-device-received-the-session)                       | `expiresAt`                                                                                    | Use `Session.isExpired` instead of comparing `expiresAt` with the device's clock.                                                                                                                                                                                   |
| [A client without an `asyncStorage` keeps pkce verifiers in memory](references/migration-v2-v3.md#a-client-without-an-asyncstorage-keeps-pkce-verifiers-in-memory)                     | `SupabaseClient\(`                                                                             | A directly constructed client whose pkce flow completes in another process, such as from an email link, passes a persistent `AuthClientOptions(asyncStorage: …)`.                                                                                                   |
| [`AuthChangeEvent.initialSession` is emitted to every subscriber](references/migration-v2-v3.md#authchangeeventinitialsession-is-emitted-to-every-subscriber)                          | `onAuthStateChange`                                                                            | Listeners that act on `signedIn` at subscription time must also act on `initialSession`.                                                                                                                                                                            |
| [The Supabase URL must use `https`](references/migration-v2-v3.md#the-supabase-url-must-use-https)                                                                                     | `SupabaseClient\(\|Supabase\.initialize`                                                       | Trace the URL of each call, including one from `String.fromEnvironment`. Use `https` unless the host is loopback. A security default: never add `allowInsecureHttp` on your own, ask the user (see the rules).                                                      |
| [Links with an `access_token` need `acceptImplicitTokens`](references/migration-v2-v3.md#links-with-an-access_token-need-acceptimplicittokens)                                         | `AuthFlowType\.implicit\|inviteUserByEmail\|generateLink\|getSessionFromUrl`                   | A security default: never turn on `acceptImplicitTokens` on your own. Report the implicit flow and invite links you find and ask the user (see the rules). Ask even when nothing matches: invites sent from the dashboard reach the app without any of these names. |
| [Storage retries reads by default and never retries uploads](references/migration-v2-v3.md#storage-retries-reads-by-default-and-never-retries-uploads)                                 | `\.(upload\|uploadBinary\|update\|updateBinary\|uploadToSignedUrl\|uploadBinaryToSignedUrl)\(` | An upload is sent once, even where v2 had `retryAttempts`. Ask whether a failed upload must be retried; if so, retry it in the app where a duplicate is acceptable, for example with `upsert`.                                                                      |
| [`DateTime` filter values carry their offset from UTC](references/migration-v2-v3.md#datetime-filter-values-carry-their-offset-from-utc)                                               | `DateTime` passed to a filter, `stream()` or `PostgresChangeFilter`                            | Check that a `timestamptz` filter with a local `DateTime` still compares the intended instant.                                                                                                                                                                      |
| [The rest client and its builders are stateless](references/migration-v2-v3.md#the-rest-client-and-its-builders-are-stateless)                                                         | `=\s*await .*\.(insert\|upsert\|update\|delete)\(`                                             | A write without `select()` resolves to `void`. Drop the assignment or add `.select()`.                                                                                                                                                                              |
| [`User.userMetadata` is never null](references/migration-v2-v3.md#userappmetadata-is-an-appmetadata-and-usermetadata-is-never-null)                                                    | `userMetadata\s*(\?\|==\|!=)`                                                                  | Remove the dead null checks.                                                                                                                                                                                                                                        |
| [`User.fromJson` and `Session.fromJson` throw on incomplete JSON](references/migration-v2-v3.md#userfromjson-and-sessionfromjson-throw-on-incomplete-json)                             | `User\.fromJson\|Session\.fromJson`                                                            | Check the `id` or `access_token` before parsing instead of null checking the result.                                                                                                                                                                                |
| [`SupabaseClient` builds its own default HTTP client](references/migration-v2-v3.md#supabaseclient-builds-its-own-default-http-client)                                                 | `runWithClient`                                                                                | Pass the client as `httpClient:` instead.                                                                                                                                                                                                                           |
| [A request that gets no response throws a transport exception](references/migration-v2-v3.md#a-request-that-gets-no-response-throws-a-transport-exception)                             | `on ClientException\|on TimeoutException`                                                      | Catch `SupabaseTransportException` around Supabase calls.                                                                                                                                                                                                           |
| [A failing `accessToken` callback throws `AccessTokenException`](references/migration-v2-v3.md#a-failing-accesstoken-callback-throws-accesstokenexception)                             | `accessToken:` and transport exception catches                                                 | Catch `AccessTokenException` where token failures were handled.                                                                                                                                                                                                     |
| [The request timeout bounds idle time, not the whole request](references/migration-v2-v3.md#the-request-timeout-bounds-idle-time-not-the-whole-request)                                | `requestTimeout`                                                                               | Add `.timeout(…)` on the builder where a total deadline was intended.                                                                                                                                                                                               |
| [Names and ids in a request path are encoded](references/migration-v2-v3.md#names-and-ids-in-a-request-path-are-encoded)                                                               | `encodeComponent\|encodeFull`                                                                  | Pass table, function and bucket names and ids as they are, not encoded.                                                                                                                                                                                             |
| [Iceberg catalog options are named and take an `abortSignal`](references/migration-v2-v3.md#iceberg-catalog-options-are-named-and-take-an-abortsignal)                                 | `analyticsCatalog\|IcebergRestCatalog`                                                         | A failing catalog configuration request now fails the operation. Handle the error where the catalog is used.                                                                                                                                                        |
| [Transforms that sent a different request now throw or narrow](references/migration-v2-v3.md#transforms-that-sent-a-different-request-now-throw-or-narrow)                             | `\.head\(\|\.range\(\|maybeSingle\(`                                                           | Remove `head()` after a write, fix a reversed `range()`, and check `maybeSingle()` after a write.                                                                                                                                                                   |
| [`supabase_test` fails fast and signs in with `signedIn`](references/migration-v2-v3.md#supabase_test-fails-fast-and-signs-in-with-signedin)                                           | `MockSupabaseHttpClient\|signInTestUser`                                                       | Stub every request the test makes, and wait for `signedIn` instead of `tokenRefreshed`.                                                                                                                                                                             |
| [Edge Function responses decode every JSON type](references/migration-v2-v3.md#edge-function-responses-decode-every-json-type)                                                         | `functions\.invoke`                                                                            | An empty JSON body is `null`, so replace checks for `""`.                                                                                                                                                                                                           |
| [Requests carry a `traceparent` by default](references/migration-v2-v3.md#requests-carry-a-traceparent-by-default)                                                                     | `TracePropagationOptions\|SupabaseClient\(\|Supabase\.initialize`                              | Drop `enabled: true`. Ask the user whether requests to Supabase pass a proxy or gateway that filters headers.                                                                                                                                                       |
| [Realtime throws exceptions instead of strings](references/migration-v2-v3.md#realtime-throws-exceptions-instead-of-strings)                                                           | `on String\|toString\(\)\.contains` near `subscribe`, `httpSend`, `track`, `send`              | Catch `StateError`, `RealtimeApiException` or `RealtimeTransportException`.                                                                                                                                                                                         |
| [Broadcasts no longer fall back to the REST API](references/migration-v2-v3.md#broadcasts-no-longer-fall-back-to-the-rest-api)                                                         | `sendBroadcastMessage`                                                                         | Subscribe the channel first, or send with `httpSend()`.                                                                                                                                                                                                             |
| [Storage uploads return an `UploadResponse`](references/migration-v2-v3.md#storage-uploads-return-an-uploadresponse)                                                                   | `(upload\|uploadBinary\|update\|updateBinary)(ToSignedUrl)?\(`                                 | Read `fullPath`, or `path` for a signed URL upload, where the result was used as a string.                                                                                                                                                                          |
| [`exists()` only returns `false` for a missing object](references/migration-v2-v3.md#exists-only-returns-false-for-a-missing-object)                                                   | `\.exists\(`                                                                                   | Catch `StorageApiException` where a missing bucket or an invalid token counted as missing.                                                                                                                                                                          |
| [An `Authorization` header passed to `SupabaseClient` reaches the auth client](references/migration-v2-v3.md#an-authorization-header-passed-to-supabaseclient-reaches-the-auth-client) | `'Authorization'\|'apikey'`                                                                    | To keep the API key on auth requests, set the header on the individual calls instead.                                                                                                                                                                               |
| [Redirects to another origin are returned instead of followed](references/migration-v2-v3.md#redirects-to-another-origin-are-returned-instead-of-followed)                             | `SupabaseClient\(\|Supabase\.initialize`                                                       | Ask whether the Supabase URL or a storage host redirects to another origin, and if so, use the final URL.                                                                                                                                                           |
| [Broadcast data arrives under `payload`](references/migration-v2-v3.md#broadcast-data-arrives-under-payload)                                                                           | `sendBroadcastMessage\|onBroadcast`                                                            | Remove a `payload` wrapper you added yourself. While v2 apps still listen, set `v2BroadcastCompatibility`.                                                                                                                                                          |
| [`PostgresChangePayload.errors` is a `List<String>`](references/migration-v2-v3.md#postgreschangepayloaderrors-is-a-liststring)                                                        | `errors\s*[!=]=\s*null`                                                                        | Replace `!= null` with `errors.isNotEmpty` and `== null` with `errors.isEmpty`.                                                                                                                                                                                     |
| [Postgres change records keep the values the server sent](references/migration-v2-v3.md#postgres-change-records-keep-the-values-the-server-sent)                                       | `newRecord\|oldRecord`                                                                         | Read a `numeric` value with `(value as num).toDouble()`. A `json` or `jsonb` string value is no longer decoded a second time.                                                                                                                                       |
| [A channel name in use returns its channel](references/migration-v2-v3.md#a-channel-name-in-use-returns-its-channel)                                                                   | `\.channel\(`                                                                                  | Remove a channel with `removeChannel()` before reusing its name with other options.                                                                                                                                                                                 |
| [`stream()` keeps running through reconnects](references/migration-v2-v3.md#stream-keeps-running-through-reconnects)                                                                   | `\.stream\(`                                                                                   | Remove code that rebuilds a stream after a failed fetch or a dropped connection. Keep it for an error that a retry cannot fix, such as a missing table or a 403, which still closes the stream.                                                                     |
| [`stream().order()` takes one column and stacks](references/migration-v2-v3.md#streamorder-takes-one-column-and-stacks)                                                                | `\.order\(` after `\.stream\(`                                                                 | Split a comma-separated column list into one `order()` call per column, remove quotes added around a column name, and remove an earlier `order()` that a later call was meant to replace.                                                                           |
| [A listened stream cannot change its query](references/migration-v2-v3.md#a-listened-stream-cannot-change-its-query)                                                                   | `\.(order\|limit\|eq)\(` on a stored stream                                                    | Create a new stream instead of calling `order()`, `limit()` or a filter on one that is listened to.                                                                                                                                                                 |
| [Realtime reconnects with full jitter up to 30 seconds](references/migration-v2-v3.md#realtime-reconnects-with-full-jitter-up-to-30-seconds)                                           | `reconnectAfter`                                                                               | It only sets the socket reconnect delay now. Drop it where it was meant for channel rejoins.                                                                                                                                                                        |
| [A join error marked not retryable is not retried](references/migration-v2-v3.md#a-join-error-marked-not-retryable-is-not-retried)                                                     | `channelError`                                                                                 | Call `subscribe()` again once the cause of a permanent join error is fixed.                                                                                                                                                                                         |
| [Signing out removes every channel](references/migration-v2-v3.md#signing-out-removes-every-channel)                                                                                   | `\.subscribe\(`                                                                                | Create a channel that must outlive a sign-out, such as a public one, again with `channel()` after an `AuthSignedOut` that ended a session, and listen to it before subscribing it.                                                                                  |
| [`Supabase.initialize` rejects another url or key](references/migration-v2-v3.md#supabaseinitialize-rejects-another-url-or-key)                                                        | `Supabase\.initialize\|initializeTestSupabase`                                                 | Initialize once per configuration, dispose before switching projects, and dispose in every test that initializes.                                                                                                                                                   |
| [`Supabase.initialize` rejects a secret key](references/migration-v2-v3.md#supabaseinitialize-rejects-a-secret-key)                                                                    | `service_role\|sb_secret_`                                                                     | Use the publishable or anon key. A secret key never belongs in an app.                                                                                                                                                                                              |
| [A web callback URL is exchanged after `Supabase.initialize` completes](references/migration-v2-v3.md#a-web-callback-url-is-exchanged-after-supabaseinitialize-completes)              | `currentSession`                                                                               | On web, wait for `signedIn` or `passwordRecovery` instead of reading the session of the callback right after `initialize`.                                                                                                                                          |
| [Deep links with a `message` or the `sb` marker are auth redirects](references/migration-v2-v3.md#deep-links-with-a-message-or-the-sb-marker-are-auth-redirects)                       | `[?&](code\|message\|error\|access_token\|sb)=`                                                | Links of the app's own that use these parameters need a `detectSessionInUriPredicate`.                                                                                                                                                                              |
| [The realtime socket stays open when the app is paused](references/migration-v2-v3.md#the-realtime-socket-stays-open-when-the-app-is-paused)                                           | `RealtimeLifecycleOptions\|AppLifecycleState`                                                  | To keep the v2 behavior, pass `disconnectAfterPause: Duration.zero`. Ask the user if users should stay present in the background instead.                                                                                                                           |
| [The session is persisted with `SharedPreferencesAsync`](references/migration-v2-v3.md#the-session-is-persisted-with-sharedpreferencesasync)                                           | `SharedPreferences\.getInstance`                                                               | Migrate the app's own preferences to `SharedPreferencesAsync`, or use the legacy storage from the reference. Widget tests that call `Supabase.initialize` need the `InMemorySharedPreferencesAsync` setup.                                                          |

Search `lib`, `test`, `bin` and any other source folders with
`grep -rnE '<pattern>'`. A `\|` in a pattern is the table's escape for `|`,
so write it as `|` in the command.

## 8. Move every query to the typed `table()` API

Follow the reference section "Moving from `from()` to the typed table API".
Convert one table at a time and re-run `flutter analyze` after each.

Naming in the generated file: table `books` in `public` is `Books`,
`BooksRow`, `BooksInsert` and `BooksUpdate`. A table in another schema
carries the schema as a prefix, `inventory.books` is `InventoryBooks`, and
`supabase.schema('inventory').from('books')` becomes
`supabase.table(InventoryBooks.table)`. Columns are camelCase constants on the
table class, `Books.authorId`.

| Untyped                                                | Typed                                                                      |
| ------------------------------------------------------ | -------------------------------------------------------------------------- |
| `.from('books').select()`                              | `.table(Books.table).select()`                                             |
| `.select('id, title')`                                 | `.selectOnly([Books.id, Books.title])`, read with `row.title`              |
| `.select('title, authors(name)')`                      | `.selectOnly([Books.title, Books.authors(Authors.name)])`                  |
| `.eq('author_id', 2)`                                  | `.where(Books.authorId.eq(2))`                                             |
| `.or('price.lt.10,in_print.eq.false')`                 | `.where(Books.price.lt(10) \| Books.inPrint.isFalse())`                    |
| `.order('created_at', ascending: false)`               | `.order(Books.createdAt.desc())`                                           |
| `.order('price', ascending: false, nullsFirst: false)` | `.order(Books.price.desc().nullsLast())`                                   |
| `.limit(3, referencedTable: 'books')`                  | `.embedded(Authors.books, (books) => books.limit(3))`                      |
| `.eq('books.title', 'Dune')`                           | `.embedded(Authors.books, (books) => books.where(Books.title.eq('Dune')))` |
| `.select('name, books!inner(title)')`                  | `.selectOnly([...]).requiring(Authors.books)`                              |
| `.isFilter('books', null)`                             | `.where(Authors.books.isNull())`                                           |
| `.insert({...})`                                       | `.insert(BooksInsert(...))`                                                |
| `.insert([{...}, {...}])`                              | `.insertAll([BooksInsert(...), ...])`                                      |
| `.update({...}).eq('id', 1)`                           | `.update(BooksUpdate(...)).where(Books.id.eq(1))`                          |
| `.update({'price': null})`                             | `.update(BooksUpdate(price: null))`                                        |
| `.delete().eq('id', 1)`                                | `.delete().where(Books.id.eq(1))`                                          |
| `.delete()` with no filter                             | `.delete().all()`                                                          |
| `.upsert({...}, onConflict: 'name')`                   | `.upsert(AuthorsInsert(...), onConflict: [Authors.name])`                  |
| `.stream(primaryKey: ['id']).eq('author_id', 2)`       | `.stream(primaryKey: [Books.id]).filter(Books.authorId.eq(2))`             |
| `.rpc('search_books', params: {'query': q})`           | `.rpc.searchBooks(query: q)`                                               |

Rules for the conversion:

- Carry the direction pinned in step 3 over: `ascending: false` becomes
  `.desc()`, and `nullsFirst: false` becomes `.nullsLast()`. An `order()` with
  neither stays a plain column, which is ascending. A typed `stream()` takes
  `.asc()` and `.desc()`, but not `.nullsFirst()` or `.nullsLast()`, which do
  not compile there, since it always places `NULL`s last ascending and first
  descending.
- A typed `update()` or `delete()` sends nothing until it has `.where(…)` or
  `.all()`. A bare `await` of one compiles and silently does nothing, and the
  analyzer reports it as an `unused_result` warning. Fix every one of them.
- A parameter of an `Insert` or `Update` type that is left out leaves the
  column out, and passing `null` writes SQL `NULL`, the same as a key that is
  missing from the map or set to `null`. Passing a nullable variable to the
  parameter of a `NOT NULL` column does not compile, and to the parameter of a
  nullable column writes `NULL` where the value should stay. Leave such an
  argument out, or set it with `copyWith()` behind a null check. A required
  `Insert` parameter, such as a `NOT NULL` column without a default, takes a
  value that is not `null`.
- `insertAll()` and `upsertAll()` give a column left out of only some rows its
  database default, where the untyped list `insert()` wrote `NULL`, and take
  no `defaultToNull`. Where the code relied on `NULL`, pass `null` for the
  column in those rows.
- Replace `row['title'] as String` with `row.title` wherever the rows are
  consumed. A model class that only mirrors a table is replaced by the
  generated row type. A model that adds behavior is built from the row
  getters, not from `toJson()`.
- An operator with no typed method uses `Books.title.raw('eq.Dune')`. A filter
  on a JSON path uses `Books.metadata.jsonText('edition').eq('first')`.

`from()` and the untyped `rpc('fn', params: …)` remain only for:

- a table, view or function missing from the generated file because its
  schema was not generated or is not exposed through the Data API,
- a table name computed at runtime,
- a function the generator gives no method, which it explains in a comment in
  the generated file.

## 9. Verify and report

1. `flutter analyze` shows nothing beyond the baseline from step 1.
2. Run `dart format` on every file you changed. Do not format
   `lib/supabase_schema.g.dart`, which is already formatted.
3. Run `flutter test`. Fix failures the migration caused and report the rest.
4. Give the user a short summary:
   - the dependency changes and the generated schema file and command,
   - every site from step 7 that needs a human decision,
   - every security default the app needs to opt out of, such as
     `allowInsecureHttp` or `acceptImplicitTokens`, and that it was left on,
   - every remaining `from()` or untyped `rpc()` call and its reason,
   - that the schema must be regenerated with the same command after every
     change to the database schema, whether from a migration or the
     dashboard, and after upgrading `supabase_typegen` or the Supabase CLI.
