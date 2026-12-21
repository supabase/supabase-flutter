import 'package:spec_test/spec_test.dart';
import 'package:test/test.dart';

void main() {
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

  group('a spec test with no skip runs:', () {
    var ran = false;
    specTest('probe.spec_test.no_skip', mock: true, () => ran = true);
    tearDownAll(() => expect(ran, isTrue));
  });

  test('specTestNotImplemented fails', () {
    expect(specTestNotImplemented, throwsA(isA<TestFailure>()));
  });
}
