/// [name] as PostgREST reads a column or relation name: bare when it is
/// letters, digits, `_` and `$` only, otherwise double-quoted, which keeps a
/// space, `,`, `.` or `:` part of the name.
String postgrestIdentifier(String name) => _bareIdentifier.hasMatch(name)
    ? name
    : '"${name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

final _bareIdentifier = RegExp(r'^[\p{L}0-9_$]+$', unicode: true);
