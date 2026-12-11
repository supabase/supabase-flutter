import 'package:spec_test_reader/spec_test_reader.dart';
import 'package:test/test.dart';

/// The tests in [text], without their lines.
List<Map<String, Object?>> read(String text) => [
  for (final test in readSpecTests(text)) {...test}..remove('line'),
];

void main() {
  test('a stub is not implemented, on the stack unless it says mock', () {
    const text = r'''
void main() {
  // https://github.com/supabase/sdk/blob/abc/specs/auth/session/sign_out.md?plain=1#L1
  specTest(
    'auth.session.sign_out.local_no_session',
    skip: SpecSkip.notImplemented,
    () async {
      specTestNotImplemented();
    },
  );

  specTest(
    'auth.session.sign_out.local_429',
    mock: true,
    skip: SpecSkip.notImplemented,
    () async {
      specTestNotImplemented();
    },
  );
}
''';

    expect(readSpecTests(text), [
      {
        'id': 'auth.session.sign_out.local_no_session',
        'state': 'not_implemented',
        'backend': 'stack',
        'line': 4,
      },
      {
        'id': 'auth.session.sign_out.local_429',
        'state': 'not_implemented',
        'backend': 'mock',
        'line': 12,
      },
    ]);
  });

  test('a test with no skip is implemented, on one line or on several', () {
    const text = r'''
void main() {
  specTest('a.b.c.one', () async {
    expect(1, 1);
  });
  specTest(
    "a.b.c.two",
    mock: true,
    () {},
  );
}
''';

    expect(read(text), [
      {'id': 'a.b.c.one', 'state': 'implemented', 'backend': 'stack'},
      {'id': 'a.b.c.two', 'state': 'implemented', 'backend': 'mock'},
    ]);
  });

  test('not applicable and pending carry their detail', () {
    const text = r'''
void main() {
  specTest(
    'a.b.c.one',
    skip: SpecSkip.notApplicable('SignOutScope is an enum (so, never invalid)'),
    () async {},
  );
  specTest('a.b.c.two', mock: true, skip: SpecSkip.pending("SDK-123"), () {});
}
''';

    expect(read(text), [
      {
        'id': 'a.b.c.one',
        'state': 'not_applicable',
        'detail': 'SignOutScope is an enum (so, never invalid)',
        'backend': 'stack',
      },
      {
        'id': 'a.b.c.two',
        'state': 'pending',
        'detail': 'SDK-123',
        'backend': 'mock',
      },
    ]);
  });

  test('a detail is the value of its string, however it is written', () {
    const text = r'''
void main() {
  specTest(
    'a.b.c.one',
    skip: SpecSkip.notApplicable(
      'SignOutScope is an enum, '
      "so the SDK cannot send a scope the server does not know",
    ),
    () async {},
  );
  specTest(
    'a.b.c.two',
    skip: const SpecSkip.pending(
      'SDK-123',
    ),
    () async {},
  );
  specTest('a.b.c.three', skip: SpecSkip.notApplicable('It\'s an enum'), () {});
  specTest('a.b.c.four', skip: SpecSkip.pending(r'SDK-\d'), () {});
}
''';

    expect(read(text), [
      {
        'id': 'a.b.c.one',
        'state': 'not_applicable',
        'detail':
            'SignOutScope is an enum, so the SDK cannot send a scope the '
            'server does not know',
        'backend': 'stack',
      },
      {
        'id': 'a.b.c.two',
        'state': 'pending',
        'detail': 'SDK-123',
        'backend': 'stack',
      },
      {
        'id': 'a.b.c.three',
        'state': 'not_applicable',
        'detail': "It's an enum",
        'backend': 'stack',
      },
      {
        'id': 'a.b.c.four',
        'state': 'pending',
        'detail': r'SDK-\d',
        'backend': 'stack',
      },
    ]);
  });

  test('a skip that cannot be read does not count as implemented', () {
    const text = r'''
void main() {
  specTest('a.b.c.one', skip: later, () {});
  specTest('a.b.c.two', skip: SpecSkip.pending(issue), () {});
  specTest('a.b.c.three', skip: SpecSkip.notApplicable('No $scope'), () {});
}
''';

    expect(read(text), [
      {'id': 'a.b.c.one', 'state': 'not_implemented', 'backend': 'stack'},
      {'id': 'a.b.c.two', 'state': 'pending', 'backend': 'stack'},
      {'id': 'a.b.c.three', 'state': 'not_applicable', 'backend': 'stack'},
    ]);
  });

  test('nothing in the body of a test is a skip or a mock', () {
    const text = r"""
void main() {
  specTest(
    'a.b.c.one',
    () async {
      final words = {'skip: SpecSkip.notImplemented', "mock: true", '''it's'''};
      helper(skip: SpecSkip.pending('x'), mock: true); // don't (
      /* skip: SpecSkip.notApplicable('x') ) */
      expect(words, hasLength(3));
    },
  );
}
""";

    expect(read(text), [
      {'id': 'a.b.c.one', 'state': 'implemented', 'backend': 'stack'},
    ]);
  });

  test('a reason cannot hold a skip or a mock', () {
    const text = r'''
void main() {
  specTest(
    'a.b.c.one',
    skip: SpecSkip.notApplicable('skip: SpecSkip.pending("x"), mock: true'),
    () {},
  );
}
''';

    expect(read(text), [
      {
        'id': 'a.b.c.one',
        'state': 'not_applicable',
        'detail': 'skip: SpecSkip.pending("x"), mock: true',
        'backend': 'stack',
      },
    ]);
  });

  test('a comment is not read', () {
    const text = r'''
void main() {
  // specTest('a.b.c.one', () {});
  specTest(
    'a.b.c.two',
    // skip: SpecSkip.notImplemented,
    mock: true, // skip: SpecSkip.pending('SDK-123'),
    /* skip: SpecSkip.notImplemented, */
    () {},
  );
}
''';

    expect(read(text), [
      {'id': 'a.b.c.two', 'state': 'implemented', 'backend': 'mock'},
    ]);
  });

  test('only a call of specTest is a spec test', () {
    const text = r'''
void main() {
  test('auth.session.sign_out.looks_like_an_id', () {});
  group('a.b.c.two', () {});
  suite.specTest('a.b.c.three', () {});
  mySpecTest('a.b.c.four', () {});
  specTest('a.b.c.$five', () {});
}
''';

    expect(read(text), isEmpty);
  });

  test('a spec test in a group is read', () {
    const text = r'''
void main() {
  group('on two devices', () {
    specTest('a.b.c.one', skip: SpecSkip.notImplemented, () {});
  });
}
''';

    expect(read(text), [
      {'id': 'a.b.c.one', 'state': 'not_implemented', 'backend': 'stack'},
    ]);
  });

  test('text with no spec test gives none', () {
    expect(read(''), isEmpty);
    expect(read('void main() {}\n'), isEmpty);
  });

  test('text that does not parse fails, with the line', () {
    const text = '''
void main() {
  specTest('a.b.c.one', () {
''';

    expect(
      () => readSpecTests(text),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          startsWith('Line 2 does not parse: '),
        ),
      ),
    );
  });
}
