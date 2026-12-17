# Spec tests

What the spec tests of this repository need: `specTest`, and the generator and the reader that
the spec test sync runs. This package is in the workspace and is never published.

A capability spec in [supabase/sdk](https://github.com/supabase/sdk) can end with a `## Tests`
section: scenarios that every Supabase SDK tests. A spec test is the test of one of these
scenarios. It holds the id of its scenario, so the same string finds the test in every SDK.

One tool does the work: the npm package `@supabase/sdk-spec-test-sync` from supabase/sdk. Every
SDK runs the same one. It reads the specs it is told to read, decides which tests are missing,
and creates and edits the test files. It knows no language, so this package tells it what a
Dart test looks like:

| File                                                           | What it is                                             |
| -------------------------------------------------------------- | ------------------------------------------------------ |
| [`lib/spec_test.dart`](lib/spec_test.dart)                     | `specTest` and `SpecSkip`, which the test files import |
| [`spec_tests.yaml`](spec_tests.yaml)                           | The config of the tool                                 |
| [`lib/src/generator.dart`](lib/src/generator.dart)             | The generator: what a test file and a stub look like   |
| [`bin/generate_spec_tests.dart`](bin/generate_spec_tests.dart) | The generator as the program the tool runs             |
| [`lib/src/reader.dart`](lib/src/reader.dart)                   | The reader: which spec tests a file holds, their state |
| [`bin/read_spec_tests.dart`](bin/read_spec_tests.dart)         | The reader as the program the tool runs                |

This repository holds no JavaScript for it. The tool comes from npm with `npx`, and runs the
two Dart programs.

> **Prototype.** The tool is a dev version on npm, `0.0.x`, and the specs with tests are on the
> branch `feature/test-generator` of supabase/sdk until supabase/sdk#422 is merged. Then the
> specs are on `main`, and the first release of the tool is `0.1.0`.

## Setup

Needs git, Node 22.12 or later, and the Flutter SDK.

```bash
flutter pub get
```

The tool starts the two programs with `dart run`. So `dart` on your `PATH` has to be the one
of your Flutter SDK, the one that resolved the workspace. With another Dart SDK, `dart run`
resolves again and fails: a Dart SDK on its own cannot resolve the Flutter packages.

## Commands

From the root of this repository:

```bash
# sync: bring the test files in line with the specs
npx @supabase/sdk-spec-test-sync@0.0.2 sync \
  --specs feature/test-generator --config packages/spec_test/spec_tests.yaml
# check: compare them with the specs, write nothing
npx @supabase/sdk-spec-test-sync@0.0.2 check \
  --specs feature/test-generator --config packages/spec_test/spec_tests.yaml
# the tests of this package
(cd packages/spec_test && dart test)
```

Name the version. It is the `spec-tests-version` in
[`sync-compliance.yml`](../../.github/workflows/sync-compliance.yml), which CI runs. `check`
also takes `--json`.

For each capability that `sdk-compliance.yaml` lists as `implemented` or
`partially_implemented`, whose spec has scenarios, and whose area is in `spec_tests.yaml`:

- **No test file yet:** the sync writes the file, with one stub for each scenario.
- **A test file:** it changes only the lines it owns.
  - It adds a stub for each scenario the file does not have, above the line
    `// spec-tests-insert: new stubs go above this line`.
  - It moves the link of a test when the text of its scenario changed under the same id, and
    names the test in its output. Only a wording fix or a clarification keeps an id, so the
    body should still fit. Check it once against the new text.
  - It replaces the link of a test whose scenario was retired with a line that starts with
    `// spec-test-retired:`. Delete each such test.

The tool holds no specs: `--specs` tells each run which to read.

| `--specs`                                             | What a run reads                                |
| ----------------------------------------------------- | ----------------------------------------------- |
| A branch, such as `main`                              | supabase/sdk at the tip of that branch          |
| A tag, such as `capability-matrix/v2.6.0`             | supabase/sdk at that release                    |
| A commit, by all 40 characters                        | supabase/sdk at that commit                     |
| The folder of a checkout of supabase/sdk, as `../sdk` | That checkout, with what is not committed there |

The tool fetches a branch, a tag or a commit from GitHub. The sync prints the commit it read,
and the link above each new stub names that commit. So with a folder, push the commit before
you share the test file, or the links lead nowhere.

The check fails on what is broken in the files: an id the spec does not know, an id twice, a
test without its link, a link without its test, a pending test without an issue. A file that
is only behind the spec is reported and does not fail it.

To try a change to the tool before it is on npm, build it in a checkout of supabase/sdk and run
that build in place of `npx @supabase/sdk-spec-test-sync@<version>`:

```bash
node ../sdk/packages/spec-test-sync/dist/cli.js check \
  --specs ../sdk --config packages/spec_test/spec_tests.yaml
```

## The test file

One file for each capability, in the `test/spec/` folder of the package of its area.
`auth.session.sign_out` is `packages/supabase_auth/test/spec/session/sign_out_test.dart`.

```dart skip
// https://github.com/supabase/sdk/blob/<commit>/packages/capability-matrix/specs/auth/session/sign_out.md?plain=1#L388
specTest(
  'auth.session.sign_out.local_no_session',
  skip: SpecSkip.notImplemented,
  () async {
    specTestNotImplemented();
  },
);
```

| Part               | Whose                                                                         |
| ------------------ | ----------------------------------------------------------------------------- |
| The link           | The sync's. It leads to the scenario. Leave it alone on its line              |
| The id             | The sync writes it, as the first argument. Never change it                    |
| `mock: true`       | The sync writes it on a scenario tagged `@mock`. Leave it                     |
| The `skip`         | Yours, from the moment the stub is there. It holds the state of the test      |
| The body           | Yours. So are the imports, the helpers, the groups and the order of the tests |
| The insertion line | The sync's. New stubs go above it. Keep it as the last line of `main()`       |

The file repeats nothing from the spec. To read the scenario, follow the link.

## Writing a body

1. Follow the link above the stub and read the scenario.
2. Write the test. Remove the line `skip: SpecSkip.notImplemented,` and the call of
   `specTestNotImplemented()`.
3. Run it in the folder of its package, such as `packages/supabase_auth`:
   `dart test test/spec/session/sign_out_test.dart`. A test with no `mock: true` needs the
   local stack, see "Testing this repo" in the [README](../../README.md).

A spec test is in one of four states. Its `skip` argument says which:

| State           | `skip`                            | When                                                   |
| --------------- | --------------------------------- | ------------------------------------------------------ |
| Not implemented | `SpecSkip.notImplemented`         | Nobody wrote the body yet. Every new stub has it       |
| Implemented     | No `skip`                         | The test runs                                          |
| Not applicable  | `SpecSkip.notApplicable('<why>')` | Dart cannot express the scenario                       |
| Pending         | `SpecSkip.pending('<issue>')`     | The SDK fails the scenario today, and an issue says so |

- `SpecSkip` is a sealed class, and `skip` takes one value. So a test is in exactly one state.
- Each `skip` skips the test. A skipped test is never a failure.
- A stub fails when it runs. So a stub that loses its `skip` and gets no body is red.
- Write the reason and the issue as a string at the call. When a reason is too long for one
  line, split it into strings next to each other. The reader joins them.
- A pending test means the SDK does not meet the spec. Set the capability to
  `partially_implemented` in `sdk-compliance.yaml` in the same pull request. The check asks for
  it.

A scenario tagged `@mock` in the spec has a server answer that a local stack cannot produce.
Its stub has `mock: true`, and its test answers the request itself, with
`MockSupabaseHttpClient` from `supabase_test`. Every other scenario runs against the local
stack. A scenario never gains or loses the tag under its id.

`specTest` sets the tags of a test: `spec` on every spec test, and `integration` unless it has
`mock: true`. So a spec file has no `@Tags`, and these commands select what their names say:

| Command                    | Runs                                     |
| -------------------------- | ---------------------------------------- |
| `dart test -t spec`        | Every spec test of the package           |
| `dart test -x integration` | No spec test that needs the local stack  |
| `dart test -t integration` | The spec tests that need the local stack |

## A new area

Only the areas in `output` of `spec_tests.yaml` get spec tests. For a new one:

1. Add its folder to `output`, such as `storage: ../supabase_storage/test/spec`.
2. Add `spec_test` to the `dev_dependencies` of that package, as a path dependency:
   `path: ../spec_test`. With a version in its place, pana and pub.dev fail to resolve the
   package when they score it, and it loses points.
3. Add the tag `spec` to the `dart_test.yaml` of that package.

## In CI

The test files are Dart files under `packages/`, so the format, analyzer and test steps of
[`test.yml`](../../.github/workflows/test.yml) cover them like any other test. They cover this
package too: it is in the workspace and has tests.

[`sync-compliance.yml`](../../.github/workflows/sync-compliance.yml) runs the sync every week,
with the shared workflow of supabase/sdk. Its pull request holds the new capability ids of
`sdk-compliance.yaml` and the new stubs.

- `spec-tests-config` names `spec_tests.yaml`, and `spec-tests-version` the version of the tool
  on npm.
- The specs are those of the commit of supabase/sdk that the workflow is pinned at. So move the
  pin and the version together: specs that are newer than the tool can need a newer tool.
- The shared workflow has Node and nothing else. Before the sync it uses the action in
  [`.github/actions/spec-tests-setup`](../../.github/actions/spec-tests-setup/action.yml),
  which installs Flutter and resolves the workspace, for the two Dart programs.
- Every run replaces the branch of that pull request. Write the bodies in pull requests of
  your own.

## The generator and the reader

[`lib/src/generator.dart`](lib/src/generator.dart) decides the file name and the form of a
stub: a capability becomes a file, and a scenario or a row of a scenario template becomes a
stub. Nothing formats what it returns, so its text has to pass `dart format -l 80` and
`dart analyze --fatal-infos` as it is. After a change to it, run both on a file the sync
created.

[`lib/src/reader.dart`](lib/src/reader.dart) finds the spec tests in a Dart file by their
`specTest` calls. The sync sees the tests of this repository only through it. A change to the
parameters of `specTest` or to the members of `SpecSkip`, or a new way to write a call, needs a
change to the reader and a case in [`test/reader_test.dart`](test/reader_test.dart).

- **It parses, and does not resolve.** It reads the syntax tree of a file, so it knows what is
  a string, a comment or an argument. It never looks at where a file is: the sync reads its
  own result back before it writes it, from a copy in a temporary folder.
- **The state comes from the `skip` argument.** A `skip` that names no member of `SpecSkip`,
  such as a variable, counts as not implemented: that test does not run either. A reason or an
  issue that is no plain string is left out, and the check reports it as missing.
- **A file that does not parse fails the run.** A test the reader leaves out does not exist
  for the sync, which would then add a second stub for it.

The tool runs both as programs, in this folder, the folder of the config. `spec_tests.yaml`
holds the commands:

```bash
# The request of the sync on the standard input: the capabilities that need spec tests.
dart run spec_test:generate_spec_tests
# The paths of the test files as arguments.
dart run spec_test:read_spec_tests <path of a test file>...
```

Each prints one JSON document. The README of the package in supabase/sdk has the contract of
both. The sync checks them against each other on every run: each stub the generator wrote has
to read back through the reader, once, as not implemented.
[`test/generator_test.dart`](test/generator_test.dart) holds the same check.

### The version of the analyzer

The reader uses the syntax tree of the `analyzer` package, which changes between major
versions. It is written for analyzer 13 and 14, and needs 13.3 or later.

`pubspec.yaml` allows older versions all the same, down to 7. The packages of the workspace
share one version of every dependency, and the oldest Flutter that CI tests, 3.35 with Dart
3.9, cannot have an analyzer above 7. With a floor of 13, the whole workspace would not resolve
there. Nothing compiles the reader on that Flutter. The sync, and the analyzer and the tests of
this package, run on stable, with the version in the `pubspec.lock` of the repository.

To move to a new major version of the analyzer, raise the upper bound in `pubspec.yaml`, then
run `dart analyze` and `dart test` here.
