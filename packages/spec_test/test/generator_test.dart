import 'dart:convert';
import 'dart:io';

import 'package:spec_test/src/generator.dart';
import 'package:spec_test/src/reader.dart';
import 'package:test/test.dart';

const _marker = 'spec-tests-insert: new stubs go above this line';

String _link(int line) =>
    'https://github.com/supabase/sdk/blob/abc/packages/capability-matrix/'
    'specs/auth/session/sign_out.md?plain=1#L$line';

Map<String, Object?> _test(String slug, int line, {bool mock = false}) => {
  'id': 'auth.session.sign_out.$slug',
  'slug': slug,
  'link': _link(line),
  'backend': mock ? 'mock' : 'stack',
};

/// A request of the sync: one capability with a scenario, and a scenario
/// template of two rows that is tagged `@mock`.
final _request = <String, Object?>{
  'insertMarker': _marker,
  'capabilities': [
    {
      'id': 'auth.session.sign_out',
      'area': 'auth',
      'group': 'session',
      'method': 'sign_out',
      'entries': [
        {'kind': 'scenario', 'test': _test('local_no_session', 11)},
        {
          'kind': 'template',
          'examples': [
            _test('local_404', 25, mock: true),
            _test('local_500', 26, mock: true),
          ],
        },
      ],
    },
  ],
};

/// The one file the generator answers [_request] with.
Map<String, Object?> _file() {
  final files = generateSpecTests(_request)['files']! as List<Object?>;
  return files.single! as Map<String, Object?>;
}

void main() {
  test('a capability is one file, named after its group and its method', () {
    final answer = generateSpecTests(_request);

    expect(answer['separator'], '\n');
    expect(_file(), containsPair('capability', 'auth.session.sign_out'));
    expect(_file(), containsPair('path', 'session/sign_out_test.dart'));
  });

  test('a stub holds the link, the id and a body that fails', () {
    final stubs = _file()['stubs']! as Map<String, String>;

    expect(stubs.keys, [
      'auth.session.sign_out.local_no_session',
      'auth.session.sign_out.local_404',
      'auth.session.sign_out.local_500',
    ]);
    expect(stubs['auth.session.sign_out.local_no_session'], '''
  // ${_link(11)}
  specTest(
    'auth.session.sign_out.local_no_session',
    skip: SpecSkip.notImplemented,
    () async {
      specTestNotImplemented();
    },
  );
''');
    expect(stubs['auth.session.sign_out.local_404'], '''
  // ${_link(25)}
  specTest(
    'auth.session.sign_out.local_404',
    mock: true,
    skip: SpecSkip.notImplemented,
    () async {
      specTestNotImplemented();
    },
  );
''');
  });

  test('a new file holds every stub, and the marker below the last one', () {
    final file = _file();
    final text = file['text']! as String;
    final stubs = file['stubs']! as Map<String, String>;

    expect(
      text,
      startsWith('''
// Spec tests for auth.session.sign_out, scaffolded from supabase/sdk.
// The sync in `packages/spec_test` adds stubs and owns the link above each
// test. Everything else is yours.

import 'package:spec_test/spec_test.dart';

void main() {
  // ${_link(11)}
'''),
    );
    expect(text, contains(stubs.values.join('\n')));
    expect(text, endsWith('  );\n\n  // $_marker\n}\n'));
  });

  // The sync reads its own result back through the reader. A generator and a
  // reader that disagree fail every run, so they are held together here.
  test('every stub of a new file reads back as not implemented', () {
    final text = _file()['text']! as String;

    expect(
      [
        for (final test in readSpecTests(text))
          (test['id'], test['state'], test['backend']),
      ],
      [
        ('auth.session.sign_out.local_no_session', 'not_implemented', 'stack'),
        ('auth.session.sign_out.local_404', 'not_implemented', 'mock'),
        ('auth.session.sign_out.local_500', 'not_implemented', 'mock'),
      ],
    );
  });

  test('a stub that is added to a file reads back as not implemented', () {
    final stubs = _file()['stubs']! as Map<String, String>;
    final added = stubs['auth.session.sign_out.local_500']!;
    final text = 'void main() {\n$added\n  // $_marker\n}\n';

    expect(readSpecTests(text), [
      {
        'id': 'auth.session.sign_out.local_500',
        'state': 'not_implemented',
        'backend': 'mock',
        'line': 4,
      },
    ]);
  });

  test('no capability is no file', () {
    final answer = generateSpecTests({
      'insertMarker': _marker,
      'capabilities': <Object?>[],
    });

    expect(answer['files'], isEmpty);
  });

  group('a request that the contract does not allow is refused:', () {
    Map<String, Object?> withCapability(Object? capability) => {
      'insertMarker': _marker,
      'capabilities': [capability],
    };

    final requests = <String, Object?>{
      'no document': null,
      'no marker': {'capabilities': <Object?>[]},
      'no capabilities': {'insertMarker': _marker},
      'a capability with no entries': withCapability({
        'id': 'auth.session.sign_out',
        'group': 'session',
        'method': 'sign_out',
      }),
      'an entry of a kind that is not known': withCapability({
        'id': 'auth.session.sign_out',
        'group': 'session',
        'method': 'sign_out',
        'entries': [
          {'kind': 'background', 'test': _test('local_no_session', 11)},
        ],
      }),
      'a test with no link': withCapability({
        'id': 'auth.session.sign_out',
        'group': 'session',
        'method': 'sign_out',
        'entries': [
          {
            'kind': 'scenario',
            'test': {'id': 'auth.session.sign_out.local_no_session'},
          },
        ],
      }),
    };
    for (final MapEntry(key: name, value: request) in requests.entries) {
      test(name, () {
        expect(() => generateSpecTests(request), throwsFormatException);
      });
    }
  });

  group('the program', () {
    Future<ProcessResult> run(String input) async {
      final process = await Process.start(Platform.resolvedExecutable, [
        'bin/generate_spec_tests.dart',
      ]);
      process.stdin.write(input);
      await process.stdin.close();
      final output = await Future.wait([
        process.stdout.transform(utf8.decoder).join(),
        process.stderr.transform(utf8.decoder).join(),
      ]);
      return ProcessResult(
        process.pid,
        await process.exitCode,
        output.first,
        output.last,
      );
    }

    test('answers the request on its standard input, as JSON', () async {
      final result = await run(jsonEncode(_request));

      expect(result.stderr, isEmpty);
      expect(result.exitCode, 0);
      expect(
        jsonDecode(result.stdout as String),
        jsonDecode(jsonEncode(generateSpecTests(_request))),
      );
    });

    test('fails on a request it cannot read, and says why', () async {
      final result = await run('{"insertMarker": 1}');

      expect(result.exitCode, 1);
      expect(result.stdout, isEmpty);
      expect(
        result.stderr,
        'The request of the sync cannot be read: '
        'It needs an insertMarker and a list of capabilities\n',
      );
    });

    test('fails on a request that is no JSON', () async {
      final result = await run('insertMarker');

      expect(result.exitCode, 1);
      expect(
        result.stderr,
        startsWith('The request of the sync cannot be read: '),
      );
    });
  });
}
