/// The generator of supabase-flutter: what a spec test file and a stub look
/// like in Dart. It only returns text. The sync of supabase/sdk decides what
/// is missing and writes the files.
///
/// Nothing formats what it returns, so the text has to pass
/// `dart format -l 80` and `dart analyze --fatal-infos` as it is.
/// `trailing_commas: preserve` in supabase_lints keeps the argument list of a
/// stub split, so one layout fits an id of any length.
library;

/// A test of a capability spec: a scenario, or a row of a scenario template.
typedef _Test = ({String id, String link, bool mock});

/// A capability whose spec has tests, with the tests in the order of the
/// spec.
typedef _Capability = ({
  String id,
  String group,
  String method,
  List<_Test> tests,
});

/// What the generator answers to [request]: the test file and the stubs of
/// each capability.
///
/// [request] is the JSON document that the sync writes to the standard input
/// of the generator: the text of the insertion marker, and the capabilities
/// that need spec tests. The answer is the JSON document the generator
/// prints. The README of `@supabase/sdk-spec-test-sync` has both, under "The
/// generator".
///
/// Throws a [FormatException] when [request] is not such a document.
Map<String, Object?> generateSpecTests(Object? request) {
  if (request case {
    'insertMarker': final String insertMarker,
    'capabilities': final List<Object?> capabilities,
  }) {
    return {
      // What goes below a stub that is added to a file that exists: one
      // empty line.
      'separator': '\n',
      'files': [
        for (final capability in capabilities)
          _file(_capability(capability), insertMarker),
      ],
    };
  }
  throw const FormatException(
    'It needs an insertMarker and a list of capabilities',
  );
}

_Capability _capability(Object? json) => switch (json) {
  {
    'id': final String id,
    'group': final String group,
    'method': final String method,
    'entries': final List<Object?> entries,
  } =>
    (
      id: id,
      group: group,
      method: method,
      tests: [for (final entry in entries) ..._tests(entry)],
    ),
  _ => throw FormatException('This is not a capability: $json'),
};

/// The tests of an entry of a spec: the one of a scenario, or one for each
/// row of a scenario template.
List<_Test> _tests(Object? entry) => switch (entry) {
  {'kind': 'scenario', 'test': final Object? test} => [_test(test)],
  {'kind': 'template', 'examples': final List<Object?> examples} => [
    for (final example in examples) _test(example),
  ],
  _ => throw FormatException(
    'This is not a scenario or a scenario template: $entry',
  ),
};

_Test _test(Object? json) => switch (json) {
  {
    'id': final String id,
    'link': final String link,
    'backend': final String backend,
  } =>
    (id: id, link: link, mock: backend == 'mock'),
  _ => throw FormatException('This is not a test: $json'),
};

/// The entry of [capability] in the answer.
Map<String, Object?> _file(_Capability capability, String insertMarker) {
  final stubs = {for (final test in capability.tests) test.id: _stub(test)};
  return {
    'capability': capability.id,
    // `auth.session.sign_out` is `session/sign_out_test.dart`, in the folder
    // of its area.
    'path': '${capability.group}/${capability.method}_test.dart',
    'text':
        '''
// Spec tests for ${capability.id}, scaffolded from supabase/sdk.
// The sync in `packages/spec_test` adds stubs and owns the link above each
// test. Everything else is yours.

import 'package:spec_test/spec_test.dart';

void main() {
${stubs.values.join('\n')}
  // $insertMarker
}
''',
    'stubs': stubs,
  };
}

/// The stub of [test]: its link, its id, its marks and a body that fails. A
/// scenario and a row of a scenario template get the same one.
String _stub(_Test test) =>
    '''
  // ${test.link}
  specTest(
    '${test.id}',
${test.mock ? '    mock: true,\n' : ''}    skip: SpecSkip.notImplemented,
    () async {
      specTestNotImplemented();
    },
  );
''';
