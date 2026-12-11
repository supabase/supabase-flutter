import 'package:supabase_test/spec_test.dart';
import 'package:test/test.dart';

void main() {
  // Each `skip` skips the test. The body fails, so a `skip` that stops
  // skipping fails this file.
  specTest(
    'probe.spec_test.not_implemented',
    mock: true,
    skip: SpecSkip.notImplemented,
    specTestNotImplemented,
  );
  specTest(
    'probe.spec_test.not_applicable',
    mock: true,
    skip: SpecSkip.notApplicable('a reason'),
    specTestNotImplemented,
  );
  specTest(
    'probe.spec_test.pending',
    mock: true,
    skip: SpecSkip.pending('SDK-0'),
    specTestNotImplemented,
  );

  // The check below has the tag of the test above it, so a tag filter selects
  // both or neither.
  var ran = false;
  specTest('probe.spec_test.no_skip', mock: true, () => ran = true);
  test('a spec test with no skip runs', tags: 'spec', () {
    expect(ran, isTrue);
  });

  test('specTestNotImplemented fails', () {
    expect(specTestNotImplemented, throwsA(isA<TestFailure>()));
  });
}
