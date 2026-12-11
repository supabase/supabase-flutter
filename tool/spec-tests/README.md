# Spec tests

The Dart generator and reader for the spec tests of this repository, and how to use them.

A capability spec in [supabase/sdk](https://github.com/supabase/sdk) can end with a `## Tests`
section: scenarios that every Supabase SDK tests. A spec test is the test of one of these
scenarios. It holds the id of its scenario, so the same string finds the test in every SDK.

One tool does the work: `spec-tests`, from the package `@supabase/spec-test-sync` in
supabase/sdk. Every SDK runs the same one. It reads the specs, decides which tests are
missing, and creates and edits the test files. It knows no language, so this folder tells it
what a Dart test looks like:

- [`generator.mjs`](generator.mjs): what a test file and a stub look like in Dart. It extends
  the `SpecTestGenerator` class of the package and only returns text.
- [`reader.mjs`](reader.mjs): which spec tests a Dart test file holds, and in which state.
- [`spec-tests.config.mjs`](spec-tests.config.mjs): where the test files go, and which
  capability areas have spec tests.

> **Prototype.** The package is not on npm yet. `package.json` links it from a checkout of
> supabase/sdk next to this repository, on its `feature/test-generator` branch.

## Setup

Needs git, Node, npm and bun. Run the commands from the root of this repository.

```bash
# 1. Check out supabase/sdk next to this repository, as ../sdk, on the branch with the package:
git clone --branch feature/test-generator https://github.com/supabase/sdk.git ../sdk

# 2. Build the package there, once and after every change there:
(cd ../sdk/packages/capability-matrix && bun install)
(cd ../sdk/packages/spec-test-sync && bun install && bun run build)

# 3. Link it into this folder, once:
npm install --prefix tool/spec-tests
```

`npm install` fails until steps 1 and 2 are done.

With a checkout of supabase/sdk that you already have, skip the clone:

- **At `../sdk`:** switch it to the branch with `git -C ../sdk switch feature/test-generator`.
- **Somewhere else:** link it with `ln -s <absolute path of your checkout> ../sdk`.

## Commands

From the root of this repository:

```bash
npm run sync --prefix tool/spec-tests    # sync: bring the test files in line with the specs
npm run check --prefix tool/spec-tests   # check: compare them with the specs, write nothing
npm test --prefix tool/spec-tests        # the tests of the reader
```

Options of the check go after `--`, such as `npm run check --prefix tool/spec-tests -- --json`.

The sync and the check need Node, and no Dart toolchain. For each capability that
`sdk-compliance.yaml` lists as `implemented` or `partially_implemented`, whose spec has
scenarios, and whose area is in `spec-tests.config.mjs`:

- **No test file yet:** the sync writes the file, with one stub for each scenario.
- **A test file:** it changes only the lines it owns.
  - It adds a stub for each scenario the file does not have, above the line
    `// spec-tests-insert: new stubs go above this line`.
  - It moves the link of a test when the text of its scenario changed under the same id, and
    names the test in its output. Only a wording fix or a clarification keeps an id, so the
    body should still fit. Check it once against the new text.
  - It replaces the link of a test whose scenario was retired with a line that starts with
    `// spec-test-retired:`. Delete each such test.

The specs come from the checkout at `../sdk`, as it is checked out. The sync prints the commit
it read. The link above each new stub names that commit, so push the commit before you share
the test file, or the links lead nowhere.

The check fails on what is broken in the files: an id the spec does not know, an id twice, a
test without its link, a link without its test, a pending test without an issue. A file that
is only behind the spec is reported and does not fail it.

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

## Where `specTest` lives

In [`packages/supabase_test`](../../packages/supabase_test), as
`package:supabase_test/spec_test.dart`. Every package has `supabase_test` as a dev dependency,
so a spec file imports it with no change to a `pubspec.yaml`.

The library is for this repository only and is not published:

- `.pubignore` of `supabase_test` leaves out the library, its folder `lib/src/repo_only/` and
  its test. It has to: the function imports `package:test`, which is a dev dependency of
  `supabase_test`, and `dart pub publish` refuses such an import in a published file.
- `lib/src/repo_only/analysis_options.yaml` switches off the lint
  `depend_on_referenced_packages` for that folder, for the same import. It is the one place in
  this repository with a lint switched off. Do not copy it.

## A new area

Only the areas in `output` of `spec-tests.config.mjs` get spec tests. For a new one:

1. Add its folder to `output`, such as `storage: "../../packages/supabase_storage/test/spec"`.
2. Add the tag `spec` to the `dart_test.yaml` of that package.

## In CI

The test files are Dart files under `packages/`, so the format, analyzer and test steps of
`.github/workflows/test.yml` cover them like any other test.

Nothing in CI runs the sync yet. The workflow `sync-compliance.yml` can do it every week, in
the pull request that adds new capability ids to `sdk-compliance.yaml`. That needs the input
`spec-tests-project: tool/spec-tests` and a commit of supabase/sdk that has the package, which
`main` there does not have yet.

## The generator and the reader

[`generator.mjs`](generator.mjs) decides the file name and the form of a stub. It is a visitor
over the entries of a spec: a capability becomes a file, and a scenario or a row of a scenario
template becomes a stub. Nothing formats what it returns, so its text has to pass
`dart format -l 80` and `dart analyze --fatal-infos` as it is. After a change to it, run both
on a file the sync created.

[`reader.mjs`](reader.mjs) finds the spec tests in a Dart file by their `specTest` calls. The
sync sees the tests of this repository only through it. A change to the parameters of
`specTest` or to the members of `SpecSkip`, or a new way to write a call, needs a change to
the reader and a case in [`test/reader.test.mjs`](test/reader.test.mjs).

The reader takes the state from the member of `SpecSkip` that the call names. A `skip` it
cannot read, such as one from a variable, counts as not implemented: that test does not run
either. A reason or an issue it cannot read is reported by the check as missing.

The sync checks the two against each other on every run: each stub the generator wrote has to
read back through the reader, once, as not implemented.
