import assert from "node:assert/strict";
import { test } from "node:test";
import { readSpecTests } from "../reader.mjs";

const read = (text) => readSpecTests(text).map(({ line: _line, ...found }) => found);

test("a stub is not implemented, on the stack unless it says mock", () => {
  const text = `void main() {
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
`;
  assert.deepEqual(readSpecTests(text), [
    { id: "auth.session.sign_out.local_no_session", state: "not_implemented", backend: "stack", line: 4 },
    { id: "auth.session.sign_out.local_429", state: "not_implemented", backend: "mock", line: 12 },
  ]);
});

test("a test with no skip is implemented, on one line or on several", () => {
  const text = `
  specTest('a.b.c.one', () async {
    expect(1, 1);
  });
  specTest(
    "a.b.c.two",
    mock: true,
    () {},
  );
`;
  assert.deepEqual(read(text), [
    { id: "a.b.c.one", state: "implemented", backend: "stack" },
    { id: "a.b.c.two", state: "implemented", backend: "mock" },
  ]);
});

test("not applicable and pending carry their detail", () => {
  const text = `
  specTest(
    'a.b.c.one',
    skip: SpecSkip.notApplicable('SignOutScope is an enum (so, never invalid)'),
    () async {},
  );
  specTest('a.b.c.two', mock: true, skip: SpecSkip.pending("SDK-123"), () async {});
`;
  assert.deepEqual(read(text), [
    {
      id: "a.b.c.one",
      state: "not_applicable",
      detail: "SignOutScope is an enum (so, never invalid)",
      backend: "stack",
    },
    { id: "a.b.c.two", state: "pending", detail: "SDK-123", backend: "mock" },
  ]);
});

test("a detail on lines of its own, or split into several strings, is read whole", () => {
  const text = `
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
`;
  assert.deepEqual(read(text), [
    {
      id: "a.b.c.one",
      state: "not_applicable",
      detail: "SignOutScope is an enum, so the SDK cannot send a scope the server does not know",
      backend: "stack",
    },
    { id: "a.b.c.two", state: "pending", detail: "SDK-123", backend: "stack" },
  ]);
});

test("a skip the reader cannot read does not count as implemented", () => {
  const text = `
  specTest('a.b.c.one', skip: later, () {});
  specTest('a.b.c.two', skip: SpecSkip.pending(issue), () {});
  specTest('a.b.c.three', skip: SpecSkip.notApplicable('No \$scope'.trim()), () {});
`;
  assert.deepEqual(read(text), [
    { id: "a.b.c.one", state: "not_implemented", backend: "stack" },
    { id: "a.b.c.two", state: "pending", backend: "stack" },
    { id: "a.b.c.three", state: "not_applicable", backend: "stack" },
  ]);
});

test("nothing in the body of a test is a skip or a mock", () => {
  const text = `
  specTest(
    'a.b.c.one',
    () async {
      final words = {'skip: SpecSkip.notImplemented', "mock: true", r'\\', '''it's'''};
      helper(skip: SpecSkip.pending('x'), mock: true); // don't (
      /* skip: SpecSkip.notApplicable('x') ) */
      expect(words, hasLength(4));
    },
  );
`;
  assert.deepEqual(read(text), [{ id: "a.b.c.one", state: "implemented", backend: "stack" }]);
});

test("a reason cannot hold a skip or a mock", () => {
  const text = `
  specTest(
    'a.b.c.one',
    skip: SpecSkip.notApplicable('skip: SpecSkip.pending("x"), mock: true'),
    () {},
  );
`;
  assert.deepEqual(read(text), [
    {
      id: "a.b.c.one",
      state: "not_applicable",
      detail: 'skip: SpecSkip.pending("x"), mock: true',
      backend: "stack",
    },
  ]);
});

test("a comment between the arguments is not read", () => {
  const text = `
  specTest(
    'a.b.c.one',
    // skip: SpecSkip.notImplemented,
    mock: true, // skip: SpecSkip.pending('SDK-123'),
    /* skip: SpecSkip.notImplemented, */
    () {},
  );
`;
  assert.deepEqual(read(text), [{ id: "a.b.c.one", state: "implemented", backend: "mock" }]);
});

test("only a call of specTest is a spec test", () => {
  const text = `
  test('auth.session.sign_out.looks_like_an_id', () {});
  group('a.b.c.two', () {});
  suite.specTest('a.b.c.three', () {});
  mySpecTest('a.b.c.four', () {});
`;
  assert.deepEqual(read(text), []);
});

test("a call in a line comment is not read", () => {
  const text = `
  // specTest('a.b.c.one', () {});
  specTest('a.b.c.two', () {});
`;
  assert.deepEqual(read(text), [{ id: "a.b.c.two", state: "implemented", backend: "stack" }]);
});

test("a spec test in a group is read", () => {
  const text = `
  group('on two devices', () {
    specTest('a.b.c.one', skip: SpecSkip.notImplemented, () {});
  });
`;
  assert.deepEqual(read(text), [{ id: "a.b.c.one", state: "not_implemented", backend: "stack" }]);
});

test("text with no spec test, or with a call that does not close, gives none", () => {
  assert.deepEqual(read(""), []);
  assert.deepEqual(read("void main() {}\n"), []);
  assert.deepEqual(read("specTest('a.b.c.one', () {"), []);
});
