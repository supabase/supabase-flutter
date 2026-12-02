# Contributing

Thank you for helping improve the Supabase Flutter SDK!

## Issues and pull requests

For a small change that you intend to fix yourself, you don't need to open an issue first. Open
the pull request directly and we can discuss the change there.

For a larger change, such as a new feature or a change to the public API, open an issue first so
we can agree on the approach before you spend time on it.

## Workflow

- Fork the repository on [GitHub](https://github.com/supabase/supabase-flutter).
- Clone your fork to your own machine.
- Run `melos bootstrap` at the root of the clone to install the dependencies.
- Commit your changes to a branch of your own.
- Push the branch to your fork.
- Open a pull request so that we can review your changes and merge them.

## Before you open a pull request

- Run `melos analyze` and `melos format`.
- Make sure the tests pass for the packages you changed. See
  [Testing this repo](README.md#testing-this-repo) for how to run the tests that need a local
  Supabase stack.
- Use a [Conventional Commits](https://www.conventionalcommits.org/) title for the pull request,
  for example `fix(auth): refresh the session after a network error`.

[AGENTS.md](AGENTS.md) describes the architecture and conventions of the repository in more detail.
