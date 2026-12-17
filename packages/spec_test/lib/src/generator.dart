typedef _Test = ({String id, String link, bool mock});

typedef _Capability = ({
  String id,
  String group,
  String method,
  List<_Test> tests,
});

/// The test file and the stubs of each capability in [request], the JSON
/// document of the spec test sync, as the JSON document it expects back.
///
/// Throws a [FormatException] when [request] is not such a document.
Map<String, Object?> generateSpecTests(Object? request) {
  if (request case {
    'insertMarker': final String insertMarker,
    'capabilities': final List<Object?> capabilities,
  }) {
    return {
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

Map<String, Object?> _file(_Capability capability, String insertMarker) {
  final stubs = {for (final test in capability.tests) test.id: _stub(test)};
  return {
    'capability': capability.id,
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
