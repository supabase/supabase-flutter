/// The names a generated member cannot use as they are.
///
/// The Dart [keywords](https://dart.dev/language/keywords) table puts each
/// keyword in one of four groups:
///
/// - Keywords no identifier can use, such as `class`. All of them are here.
/// - Keywords that can be used as an identifier depending on context:
///   `await` and `yield`. Code in an async or generator function cannot use
///   them as a name, so they are here.
/// - Keywords that cannot name a type, an extension or an import prefix, such
///   as `get` and `type`. Of these, only `dynamic` is here, since a member
///   named `dynamic` would shadow the type in the `Map<String, dynamic>` of
///   the generated code.
/// - Keywords that can be used as an identifier without restriction, such as
///   `on`.
const _reservedWords = {
  'assert',
  'await',
  'break',
  'case',
  'catch',
  'class',
  'const',
  'continue',
  'default',
  'do',
  'dynamic',
  'else',
  'enum',
  'extends',
  'false',
  'final',
  'finally',
  'for',
  'if',
  'in',
  'is',
  'new',
  'null',
  'rethrow',
  'return',
  'super',
  'switch',
  'this',
  'throw',
  'true',
  'try',
  'var',
  'void',
  'while',
  'with',
  'yield',
};

/// Members every extension type inherits from `Object`, so column getters
/// cannot use these names.
const _objectMembers = {
  'hashCode',
  'noSuchMethod',
  'runtimeType',
  'toString',
};

final _wordSeparator = RegExp('[^a-zA-Z0-9]+');
final _camelHumpBoundary = RegExp('(?<=[a-z0-9])(?=[A-Z])');

/// The words of [name]. A letter or digit outside ASCII is a word of its
/// own, spelled as `u` and its code point in hex, so `статус` gets an
/// identifier of its own instead of none. Any other character outside ASCII
/// separates words.
List<String> _words(String name) => [
  for (final part in _spellNonAscii(name).split(_wordSeparator))
    ...part.split(_camelHumpBoundary),
].where((word) => word.isNotEmpty).toList();

String _spellNonAscii(String name) => String.fromCharCodes([
  for (final rune in name.runes)
    if (rune < 0x80)
      rune
    else if (_letterOrDigit.hasMatch(String.fromCharCode(rune)))
      ...' u${rune.toRadixString(16)} '.codeUnits
    else
      0x20,
]);

final _letterOrDigit = RegExp(r'[\p{L}\p{M}\p{N}]', unicode: true);

/// Converts [name] to PascalCase, for example `author_stats` to
/// `AuthorStats`.
String pascalCase(String name) {
  final words = _words(name);
  if (words.isEmpty) return r'$';
  final pascal = [
    for (final word in words)
      word[0].toUpperCase() + word.substring(1).toLowerCase(),
  ].join();
  return pascal.startsWith(RegExp('[0-9]')) ? '\$$pascal' : pascal;
}

/// Converts [name] to snake_case, for example `mapByMood` to `map_by_mood`.
String snakeCase(String name) => [
  for (final word in _words(name)) word.toLowerCase(),
].join('_');

/// Converts [name] to camelCase, for example `created_at` to `createdAt`.
String camelCase(String name) {
  final pascal = pascalCase(name);
  return pascal[0].toLowerCase() + pascal.substring(1);
}

/// Converts [name] to a valid Dart member identifier in camelCase.
///
/// Keywords no identifier can use, `await`, `yield`, `dynamic`, and members
/// that would collide with `Object` get a `$` suffix, for example `class`
/// becomes `class$`. The other Dart
/// [keywords](https://dart.dev/language/keywords), such as `get` and `type`,
/// can name a member, so they are kept as they are.
String memberIdentifier(String name) {
  final identifier = camelCase(name);
  if (_reservedWords.contains(identifier) ||
      _objectMembers.contains(identifier)) {
    return '$identifier\$';
  }
  return identifier;
}
