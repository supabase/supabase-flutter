import 'dart:io';

import 'package:spec_test/src/formatter.dart';
import 'package:spec_test/src/reader.dart';
import 'package:test/test.dart';

const _link =
    'https://github.com/supabase/sdk/blob/'
    '37fb43d87d60b35abad0395f6c16a0119dc2e0ee/packages/capability-matrix/'
    'specs/auth/session/sign_out.md?plain=1#L791';

// A test file as the sync leaves it when a test is retired, as in
// supabase/supabase-flutter#2428.
const _synced =
    '''
import 'package:spec_test/spec_test.dart';

void main() {
  // $_link
  specTest(
    'auth.session.sign_out.global_refresh_session_not_found',
    mock: true,
    skip: SpecSkip.notImplemented,
    () async {
      specTestNotImplemented();
    },
  );

  // spec-test-retired: auth.session.sign_out.global_refresh_429 was retired on 2026-12-21 and replaced by auth.session.sign_out.global_refresh_rate_limited. Delete this test.
  specTest(
    'auth.session.sign_out.global_refresh_429',
    mock: true,
    skip: SpecSkip.notImplemented,
    () async {
      specTestNotImplemented();
    },
  );

  // spec-tests-insert: new stubs go above this line
}
''';

const _wrappedNote = '''
  // spec-test-retired: auth.session.sign_out.global_refresh_429 was retired on
  // 2026-12-21 and replaced by
  // auth.session.sign_out.global_refresh_rate_limited. Delete this test.
''';

/// The lines of [text] that are longer than the lint allows.
List<String> _longLines(String text) =>
    text.split('\n').where((line) => line.length > lineLength).toList();

void main() {
  group('wrapLongComments', () {
    test('wraps the line that marks a retired test', () {
      final wrapped = wrapLongComments(_synced);

      expect(wrapped, contains(_wrappedNote));
      expect(_longLines(wrapped), ['  // $_link']);
    });

    test('keeps every test, its state and its link, for the sync', () {
      final tests = readSpecTests(_synced);
      final wrapped = wrapLongComments(_synced);

      expect(readSpecTests(wrapped).map((test) => test['id']), [
        for (final test in tests) test['id'],
      ]);
      expect(
        readSpecTests(wrapped).map((test) => test['state']),
        everyElement('not_implemented'),
      );
      expect(wrapped, contains('  // $_link\n'));
    });

    test('changes nothing in a file that has no long comment', () {
      final wrapped = wrapLongComments(_synced);

      expect(wrapLongComments(wrapped), wrapped);
    });

    test('wraps a doc comment as a doc comment', () {
      final text =
          '/// ${List.filled(20, 'word').join(' ')}\n'
          'void main() {}\n';

      expect(
        wrapLongComments(text),
        '/// ${List.filled(15, 'word').join(' ')}\n'
        '/// ${List.filled(5, 'word').join(' ')}\n'
        'void main() {}\n',
      );
    });

    test('leaves the code of an example as it is', () {
      final code = "print('${List.filled(20, 'word').join(' ')}');";
      final text =
          '/// An example:\n'
          '///\n'
          '/// ```dart\n'
          '/// $code\n'
          '/// ```\n'
          '///\n'
          '///     $code\n'
          'void main() {}\n';

      expect(wrapLongComments(text), text);
    });

    test('wraps the prose after an example', () {
      final example = '/// ```dart\n/// print(1);\n/// ```\n';

      expect(
        wrapLongComments(
          '$example/// ${List.filled(20, 'word').join(' ')}\n'
          'void main() {}\n',
        ),
        '$example/// ${List.filled(15, 'word').join(' ')}\n'
        '/// ${List.filled(5, 'word').join(' ')}\n'
        'void main() {}\n',
      );
    });

    test('puts a word longer than a line on a line of its own', () {
      final text = '// See $_link for the scenario.\nvoid main() {}\n';

      expect(
        wrapLongComments(text),
        '// See\n// $_link\n// for the scenario.\nvoid main() {}\n',
      );
    });

    final unchanged = {
      'a comment after code':
          'void main() {\n'
          '  print(1); // ${List.filled(20, 'word').join(' ')}\n'
          '}\n',
      'a string that holds a comment':
          "const text = '''\n"
          "// ${List.filled(20, 'word').join(' ')}\n"
          "''';\n",
      'an analyzer directive':
          '// ignore_for_file: ${List.filled(6, 'lines_longer_than_80_chars').join(', ')}\n'
          'void main() {}\n',
      'a block comment':
          '/* ${List.filled(20, 'word').join(' ')} */\n'
          'void main() {}\n',
    };
    for (final MapEntry(key: name, value: text) in unchanged.entries) {
      test('leaves $name as it is', () {
        expect(wrapLongComments(text), text);
      });
    }

    test('throws on a file that does not parse', () {
      expect(() => wrapLongComments('void main( {'), throwsFormatException);
    });
  });

  group('the program', () {
    late Directory folder;

    setUp(() async {
      folder = await Directory.systemTemp.createTemp('format_spec_tests_');
    });

    tearDown(() => folder.delete(recursive: true));

    Future<ProcessResult> run(List<String> paths) =>
        Process.run(Platform.resolvedExecutable, [
          'bin/format_spec_tests.dart',
          ...paths,
        ]);

    test('formats each file, then wraps its long comments', () async {
      final file = File('${folder.path}/sign_out_test.dart')
        ..writeAsStringSync(
          _synced.replaceFirst('void main() {', 'void main(  )  {'),
        );

      final result = await run([file.path]);

      expect(result.stderr, isEmpty);
      expect(result.exitCode, 0);
      expect(file.readAsStringSync(), wrapLongComments(_synced));
    });

    test('fails on a file that does not parse, and names it', () async {
      final file = File('${folder.path}/broken_test.dart')
        ..writeAsStringSync('void main( {');

      final result = await run([file.path]);

      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('broken_test.dart'));
    });
  });
}
