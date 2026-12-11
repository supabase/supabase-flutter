// The reader of supabase-flutter: finds the spec tests in the text of a Dart test file. The sync
// and the check of supabase/sdk see the spec tests of this repository only through it, so a test
// it misses does not exist for them.
//
// A spec test is a call of `specTest` from package:supabase_test/spec_test.dart. It knows these
// forms:
//
//   specTest('<id>', ...)                                             implemented
//   specTest('<id>', skip: SpecSkip.notImplemented, ...)              not_implemented
//   specTest('<id>', skip: SpecSkip.notApplicable('<reason>'), ...)   not_applicable
//   specTest('<id>', skip: SpecSkip.pending('<issue>'), ...)          pending
//   specTest('<id>', mock: true, ...)                                 backend mock; stack without it
//
// It reads the argument list of a call with a scanner, not with a Dart parser. Only the named
// arguments `skip` and `mock` of the call itself count, so nothing in the body of a test is taken
// for one. A call may span lines. A call in a line comment is not read.

/** The index just past the string literal that starts at `at`. */
function endOfString(text, at) {
  const raw = text[at - 1] === "r" && !/\w/.test(text[at - 2] ?? "");
  const quote = text.startsWith(text[at].repeat(3), at) ? text[at].repeat(3) : text[at];
  let end = at + quote.length;
  while (end < text.length && !text.startsWith(quote, end)) {
    end += text[end] === "\\" && !raw ? 2 : 1;
  }
  return end + quote.length;
}

/**
 * The arguments of the call whose `(` is at `open`: the text of each one, without its comments.
 * `undefined` when the list does not close.
 */
function argumentsOf(text, open) {
  const args = [];
  let depth = 0;
  let argument = "";
  for (let at = open; at < text.length; at++) {
    const character = text[at];
    if (character === "'" || character === '"') {
      const end = endOfString(text, at);
      argument += text.slice(at, end);
      at = end - 1;
    } else if (text.startsWith("//", at)) {
      at = text.indexOf("\n", at);
      if (at === -1) return undefined;
      argument += "\n";
    } else if (text.startsWith("/*", at)) {
      at = text.indexOf("*/", at) + 1;
      if (at === 0) return undefined;
    } else if ("([{".includes(character)) {
      if (depth++ > 0) argument += character;
    } else if (")]}".includes(character)) {
      if (--depth === 0) return [...args, argument];
      argument += character;
    } else if (character === "," && depth === 1) {
      args.push(argument);
      argument = "";
    } else {
      argument += character;
    }
  }
  return undefined;
}

/** The named arguments among `args`: the text of each value, by its name. */
function namedArguments(args) {
  const named = new Map();
  for (const argument of args) {
    const match = /^\s*(\w+)\s*:([\s\S]*)$/.exec(argument);
    if (match) named.set(match[1], match[2].trim());
  }
  return named;
}

const STRING = `'((?:[^'\\\\]|\\\\.)*)'|"((?:[^"\\\\]|\\\\.)*)"`;
const ID = new RegExp(`^\\s*(?:${STRING})`);
const SKIP = /^(?:const\s+)?SpecSkip\s*\.\s*(notImplemented|notApplicable|pending)\b([\s\S]*)$/;
// The argument of `SpecSkip.notApplicable` and `SpecSkip.pending`: one string literal, or several
// next to each other, which is how Dart splits a string that is too long for a line.
const DETAIL = new RegExp(`^\\(\\s*((?:(?:${STRING})\\s*)+),?\\s*\\)$`);

const literal = (match) => match[1] ?? match[2];
const lineAt = (text, offset) => text.slice(0, offset).split("\n").length;

/** The state the `skip` argument of a test gives it. `skip` is `undefined` when it has none. */
function stateOf(skip) {
  if (skip === undefined) {
    return { state: "implemented" };
  }
  const [, member, argument] = SKIP.exec(skip) ?? [];
  if (member !== "notApplicable" && member !== "pending") {
    // `SpecSkip.notImplemented`, and a `skip` this reader cannot read. That test does not run
    // either, so it is not counted as one that does.
    return { state: "not_implemented" };
  }
  // With an argument that is no string literal there is no detail, and the check asks for it.
  const strings = DETAIL.exec(argument.trim())?.[1];
  const detail = strings && [...strings.matchAll(new RegExp(STRING, "g"))].map(literal).join("");
  return {
    state: member === "pending" ? "pending" : "not_applicable",
    ...(detail ? { detail } : {}),
  };
}

/**
 * The spec tests in the text of a Dart test file.
 *
 * @param {string} text
 * @returns {import("@supabase/spec-test-sync").FoundTest[]}
 */
export function readSpecTests(text) {
  const tests = [];
  for (const call of text.matchAll(/(?<![.\w])specTest\(/g)) {
    const lineStart = text.lastIndexOf("\n", call.index) + 1;
    if (text.slice(lineStart, call.index).includes("//")) {
      continue;
    }
    const open = call.index + "specTest".length;
    const args = argumentsOf(text, open);
    const id = args === undefined ? null : ID.exec(args[0]);
    if (id === null) {
      continue;
    }
    const named = namedArguments(args);
    tests.push({
      id: literal(id),
      ...stateOf(named.get("skip")),
      backend: named.get("mock") === "true" ? "mock" : "stack",
      line: lineAt(text, text.indexOf(literal(id), open)),
    });
  }
  return tests;
}
