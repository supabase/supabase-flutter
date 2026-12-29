/// `specTest` and `SpecSkip`, for the spec tests of the packages in this
/// repository: the tests of the scenarios in the capability specs of
/// supabase/sdk. See the README of this package.
library;

import 'dart:async';

import 'package:meta/meta.dart';
import 'package:test/test.dart';

/// A spec test might need to be skipped for different reasons. This class
/// enumerates the different use cases.
///
/// See [specTest].
sealed class SpecSkip {
  const SpecSkip();

  /// The scenario is not relevant for Flutter. [reason] should explain why.
  const factory SpecSkip.notApplicable(String reason) = _NotApplicable;

  /// Another behavior is currently implemented, meaning this scenario cannot
  /// be successfully tested. [issue] should track fixing it.
  const factory SpecSkip.pending(String issue) = _Pending;

  /// Nobody wrote the test yet. Every new stub has it.
  static const SpecSkip notImplemented = _NotImplemented();
}

final class _NotImplemented extends SpecSkip {
  const _NotImplemented();
}

final class _NotApplicable extends SpecSkip {
  const _NotApplicable(this.reason);

  final String reason;
}

final class _Pending extends SpecSkip {
  const _Pending(this.issue);

  final String issue;
}

/// The test of one scenario of a capability spec in supabase/sdk.
///
/// [id] is the qualified id of the scenario, such as
/// `auth.session.sign_out.local_no_session`. The reader in
/// `lib/src/reader.dart` finds a spec test by this call, so a change to its
/// parameters needs a change there.
///
/// A scenario tagged `@mock` in the spec has [mock] set: no local stack can
/// produce the server's answer, so the test answers the request itself. Every
/// other test runs against the local stack and gets the `integration` tag.
///
/// A test with no [skip] is implemented: it runs.
@isTest
void specTest(
  String id,
  FutureOr<void> Function() body, {
  bool mock = false,
  SpecSkip? skip,
}) {
  test(
    id,
    body,
    skip: switch (skip) {
      null => null,
      _NotImplemented() => 'Spec test not implemented',
      _NotApplicable(:final reason) => 'Spec test not applicable: $reason',
      _Pending(:final issue) => 'Spec test pending: $issue',
    },
    tags: mock ? const ['spec'] : const ['spec', 'integration'],
  );
}

/// The body of a stub. It fails, so a stub that loses its `skip` cannot pass
/// with no body.
Never specTestNotImplemented() => fail('Spec test not implemented');
