# AGENTS.md

This file provides guidance to the agents when working with code in this repository.

## Overview

This is a monorepo for the Supabase Flutter SDK, managed by
[Melos](https://melos.invertase.dev/). It contains multiple independently
versioned packages that provide Flutter and Dart clients for Supabase services.

## SDK Engineering Principles

This SDK follows the
[Supabase SDK engineering principles](https://github.com/supabase/sdk/blob/main/docs/principles.md):
thin clients, logic and validation in the service, service-owned defaults, and
decoding that accepts new values. Read them before you write or review code.
Cite a principle by a link to its heading. The conventions in this repository
win for local matters such as commands, layout, and style.

## Package Architecture

The repository follows a layered dependency structure:

- **supabase_flutter**: Flutter-specific wrapper with platform integrations
  (deep links, local storage, app lifecycle)
- **supabase**: Core Dart client that orchestrates all service clients
- **supabase_auth**: Authentication client (sessions, JWT, OAuth)
- **postgrest**: Database query client with ORM-style API
- **supabase_realtime**: WebSocket client for real-time subscriptions
- **supabase_storage**: File storage client that retries reads
- **iceberg**: Apache Iceberg REST Catalog client used by storage analytics buckets
- **supabase_functions**: Edge functions invocation client
- **yet_another_json_isolate**: JSON parsing in separate isolate for performance

Key architectural patterns:
- `SupabaseClient` is a facade that initializes and coordinates all sub-clients
- `AuthHttpClient` wraps HTTP requests to inject JWT tokens automatically
- Builder/fluent interface pattern for query construction (`from().select().eq()`)
- Stream-based reactive pattern using RxDart `BehaviorSubject`
- Platform-specific code via conditional imports (web vs native)

## Development Setup

```bash
# Install Melos globally (if not already installed)
dart pub global activate melos

# Bootstrap dependencies for all packages
melos bootstrap
# or shorthand:
melos bs
```

## Common Commands

### Linting and Formatting

```bash
# Run the analyzer across the whole workspace
melos analyze

# Format code (80 char line length, configured in the root pubspec.yaml)
melos format
```

### Testing

Most packages have unit tests. The `postgrest`, `supabase`, `supabase_auth`,
`supabase_realtime`, `supabase_storage`, and `supabase_typegen` packages run
against a local Supabase stack started with the Supabase CLI. This requires
Docker and the
[Supabase CLI](https://supabase.com/docs/guides/local-development/cli/getting-started)
installed.

**For packages requiring a backend (postgrest, supabase, supabase_auth,
supabase_realtime, supabase_storage, supabase_typegen):**

```bash
# 1. Start the local Supabase stack from the repository root
supabase start

# 2. Run tests (from the package directory)
cd packages/<package>
dart test -j 1

# 3. Stop the stack when done (from the repository root)
supabase stop
```

The single `supabase/` config at the repository root serves every package: its
migrations and `seed.sql` create the schemas, functions, and test data these
packages rely on. The stack binds ports 14420 to 14429 (gateway on
`http://127.0.0.1:14421`, database on `127.0.0.1:14422`), off the CLI defaults
so it can run alongside another local Supabase project and below Linux's default
ephemeral port range so an outgoing connection cannot claim a port the stack
still needs to bind.

The `-j 1` flag runs tests sequentially (not concurrently), which is required
since tests share the same backend.

**For the iceberg package:**

The local Supabase stack does not serve analytics buckets, so the `iceberg`
integration tests run against the Apache Iceberg reference REST catalog instead:

```bash
docker run -d --rm --name iceberg-catalog -p 14430:8181 \
  apache/iceberg-rest-fixture:1.10.1
until curl -sf -o /dev/null http://127.0.0.1:14430/v1/config; do sleep 1; done
cd packages/iceberg
dart test
docker stop iceberg-catalog
```

**For packages without a backend requirement:**

```bash
# Run tests from package directory
cd packages/<package>
dart test
```

**Run every package's tests at once:**

```bash
# Runs `dart test`/`flutter test` in each package that has a test/ directory.
# Start the local Supabase stack and the Iceberg catalog first (see above) so
# the integration tests pass.
melos test
```

**Run tests with coverage (from a package directory):**

```bash
dart pub global activate coverage
cd packages/<package>
dart pub global run coverage:test_with_coverage --scope-output <package>
```

Avoid `dart test --coverage`: it connects to the VM service once per test file and can hang
when one of those connections is dropped.

### Running a Single Test File

```bash
# From package directory
dart test test/specific_test.dart

# For a specific test case
dart test test/specific_test.dart -n "test name pattern"
```

### Writing Tests

Build tests on the `supabase_test` package instead of writing mocks by hand:

- Answer HTTP calls with `MockSupabaseHttpClient` and its `stub`, `stubHandler`,
  `stubError` and `stubTable`/`stubRpc`/`stubStorage*` helpers. Do not subclass
  `BaseClient` in a test. Match methods with `HttpMethod.post` and friends.
- Assert on what was sent with `requests` and `requestsTo(path, method:)`.
- Put a client into a signed-in state with `signInTestUser`, and build server
  payloads with `testUserJson`, `testSessionResponseJson` and `unsignedTestJwt`.
  Do not hand-assemble JWTs or session JSON.
- Construct clients with `testSupabaseClient` where a whole `SupabaseClient` is needed.
- Tag a test file that uses the local Supabase stack with `@Tags(['integration'])`. CI runs
  the tagged files one at a time and every other file concurrently, so an untagged file
  that uses the stack can collide with another test.
- The files under `packages/<package>/test/spec/` hold spec tests: the tests of the scenarios
  in the capability specs of supabase/sdk. The sync in `tool/spec-tests` creates them and adds
  the stub of each new scenario. A spec test is a call of `specTest` from
  `package:supabase_test/spec_test.dart`. Write the body, and leave the link, the id and
  `mock: true` as they are. The `skip` argument holds the state of the test, as one value of
  the sealed class `SpecSkip`: remove `skip: SpecSkip.notImplemented` with the body you write.
  `specTest` tags a test `integration` unless it is mocked, so a spec file has no `@Tags`. See
  `tool/spec-tests/README.md`.

Fakes for things `supabase_test` does not cover, such as a platform plugin
interface, are written in the test file itself.

### Package Management

```bash
# Upgrade dependencies across the whole workspace (run at the repository root)
dart pub upgrade

# Check for outdated dependencies
dart pub outdated
```

### Version Management

```bash
# Update version.dart files for all packages
melos run update-version

# Version packages and generate changelogs (handled by melos)
melos version
```

## Key Implementation Details

### Authentication Flow

- **AuthClient** manages sessions, tokens, and JWT validation
- Emits auth state changes via `Stream<AuthState>`
- **supabase_flutter** adds session persistence via `SharedPreferencesAsync`
  (mobile) or browser localStorage (web)
- Deep link handling for OAuth callbacks (detects `?code=` for PKCE or
  `#access_token=` for implicit flow)
- Auth tokens are automatically injected into all HTTP requests via `AuthHttpClient`
- Realtime client receives token updates when auth state changes

### Query Building

PostgREST queries use a chain of builder classes:
```
PostgrestQueryBuilder → PostgrestFilterBuilder → PostgrestTransformBuilder → PostgrestBuilder<T>
```

Example: `supabase.from('users').select('id, name').eq('id', 1).limit(10)`

`PostgrestBuilder<T>` is the executable base: `T` is what awaiting the request resolves to. Steps
that change the result (`select()`, `single()`, `count()`, `withConverter()`) each supply a decoder
for the response, and the decoders compose in call order, so the converter always receives whatever
the chain resolved to right before it.

The typed builders returned by `client.table(...)` (`PostgrestTypedQueryBuilder` →
`PostgrestTypedFilterBuilder` → `PostgrestTypedTransformBuilder` → `PostgrestTypedBuilder<T>`) do
not wrap untyped builders. Each method returns a copy holding an immutable `PostgrestTableRequest`
that describes the query as structured values (operation, columns, filter, orderings, payload, and
`PostgrestRequestOptions` for headers, retry, timeout and abort signal). Awaiting the builder hands
the request to a `PostgrestTableExecutor` and converts the `PostgrestTableResult` into the table's
`Row` type. The default `PostgrestHttpTableExecutor` renders the request through the untyped
builders at execution time, so both APIs send the same wire request; another executor (a
`SupabaseClientInterceptor` can wrap it) may cache, queue or answer from a local store instead.
The typed function calls on `client.rpc` (`rows`, `value` and the generated methods built on them)
collect a `PostgrestTableRequest` with `PostgrestTableOperation.rpc` and run through the same
executor.

### Realtime Architecture

- `SupabaseStreamBuilder` combines initial PostgREST data fetch with realtime updates
- Uses RxDart `BehaviorSubject` for reactive streams
- WebSocket maintains persistent connection with 30s heartbeat
- Auto-reconnect with exponential backoff on disconnect

### Error Handling

Each package has its own exception hierarchy:
- **supabase_auth**: `AuthException` (base), with specialized subclasses like `AuthApiException`, `AuthRetryableFetchException`
- **postgrest**: HTTP-based error responses
- **realtime**: `RealtimeSubscribeException` with status tracking
- **storage**: Reads retry with backoff, switched by `StorageClientOptions.autoRetry`

### Platform Differences

The codebase uses conditional imports for platform-specific implementations:
```dart skip
import './local_storage_stub.dart'
    if (dart.library.js_interop) './local_storage_web.dart'
```

This enables:
- Native mobile (iOS/Android): SharedPreferencesAsync for persistence
- Web: Browser localStorage
- Single codebase for all platforms

### Client Configuration

All clients accept options classes for customization:
- `PostgrestClientOptions`: Custom schema access
- `AuthClientOptions`: Auto-refresh tokens, PKCE vs implicit flow
- `StorageClientOptions`: Retry of reads, resumable uploads
- `FunctionsClientOptions`: Edge function region selection
- `RealtimeClientOptions`: WebSocket timeout configuration

### URL Structure

The `SupabaseClient` transforms a base URL into service-specific endpoints:
```
supabaseUrl: "https://project.supabase.co"
├─ REST: "https://project.supabase.co/rest/v1"
├─ Realtime: "ws://project.supabase.co/realtime/v1"
├─ Auth: "https://project.supabase.co/auth/v1"
├─ Storage: "https://project.supabase.co/storage/v1" (or dedicated host)
└─ Functions: "https://project.supabase.co/functions/v1"
```

## Testing Against Local Supabase

For integration testing, you may want to point to a local Supabase instance:

```dart
await Supabase.initialize(
  url: 'http://127.0.0.1:14421',
  publishableKey: 'your-local-supabase-key',
);
```

## Contributing Guidelines

- Fork the repo and create feature branches
- Run `melos analyze` and `melos format` before committing
- Ensure tests pass for modified packages
- Update package changelogs if making notable changes
- Any change that breaks the public API adds its own section to `MIGRATION.md`
  in the same pull request, under the major version it will ship in
- The `skills/` folders of the packages are generated from `skills_src/`. Run
  `melos run sync-skills` after editing it and commit the result, or the
  "Package skills" CI check fails. The script also pads every Markdown table.
  The skills symlink `MIGRATION.md`, so links in it must be absolute URLs or
  anchors
- A change to behavior or public API that a package skill describes updates
  the skill in `skills_src/` in the same pull request, so agents are not taught
  code that no longer works. A change that `MIGRATION.md` lists under "Changes
  the compiler will not catch" also gets a row in step 7 of
  `skills_src/migrate-v3`. When package code changes but no skill needs to,
  write `Skills: no change` on its own line in the pull request description,
  or the "Skill updates" CI check fails
- Every ```dart block in a Markdown file other than a changelog must compile:
  `melos run check-skill-snippets` analyzes them against the workspace and the
  supabase_typegen schema golden. A plain block is checked as a function body,
  with the library of its package, or of supabase_flutter outside of a
  package, in scope. ```dart file is checked as a whole library, ```dart test
  and ```dart test-file are also run as tests, and ```dart skip is not
  checked, for code such as v2 "before" examples, code that needs a package
  outside the workspace, or tables the golden does not have. A whole library
  gets no imports injected, so it imports everything it uses, the schema as
  `package:my_app/supabase_schema.g.dart`
- Line length limit is 80 characters
- Never suppress a lint with `// ignore:` or `// ignore_for_file:`, for the
  analyzer or DCM. Change the code so the lint no longer applies. One folder
  has a rule switched off, in an `analysis_options.yaml` of its own:
  `packages/supabase_test/lib/src/repo_only/`. It is not published, so its
  files may import a dev dependency such as `test`. Do not use that pattern
  anywhere else
- Never add code comments. Document public API with dartdocs only, kept as
  brief as possible: describe current behavior, not history or rationale,
  which belong in the pull request description
- The "Pana" CI check scores the published packages a pull request changes and
  their dependents, or every package in a release pull request, and fails when
  one loses pub.dev points. It runs
  [pana_workspace](https://pub.dev/packages/pana_workspace), which resolves
  the sibling packages from the checkout. To reproduce it, run
  `dart pub global activate pana_workspace` and then
  `pana_workspace check <package>` anywhere in the repository
- Markdown lines are at most 100 characters, outside code blocks and tables,
  and tables are padded so their columns line up. `melos run check-markdown`
  checks both and `--fix` pads the tables. Changelogs are not checked
- Use `dart format` for consistent formatting
- Update the "Supabase Service Compatibility" section of the READMEs if the
  supported version of a Supabase service changes. Any change that is not
  "Latest release" requires integration tests for the minimum supported version

### Adding a new public API

Every exported public symbol must be declared in `sdk-compliance.yaml` at the
repo root, or the "SDK Compliance" CI check fails. If the capability already
exists in the [SDK capability matrix](https://github.com/supabase/sdk)
(`capabilities/<area>.yaml` there), just register your symbols. If it doesn't
exist yet, open a PR on that repo first to declare it; once it's merged and
released, bump the pinned SHA in
[`.github/workflows/validate-capabilities.yml`](.github/workflows/validate-capabilities.yml)
to the new `capability-matrix/vX.Y.Z` tag, then register the symbols here,
entry points under `symbols`, everything else (params, response types, etc.)
under `supporting_symbols`:

```yaml
auth.mfa_recovery_codes.generate:
  status: implemented
  symbols:
    - AuthClient.generateMfaRecoveryCodes
  supporting_symbols:
    - MFARecoveryCodesGenerateResponse
```
