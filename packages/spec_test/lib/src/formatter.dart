/// The formatter of supabase-flutter: what the sync of supabase/sdk runs on
/// the test files it wrote, after `dart format`. The sync writes its lines
/// the same way for every SDK, and some are longer than the 80 columns that
/// `lines_longer_than_80_chars` allows here, such as the one that marks a
/// retired test.
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/token.dart';

/// The longest line that `lines_longer_than_80_chars` allows.
const lineLength = 80;

/// [text], the text of a Dart file, with each comment that is longer than
/// [lineLength] wrapped at the spaces between its words.
///
/// Only a `//` or a `///` comment that starts its line is wrapped, and only
/// when it holds more than one word. A comment that is a single word, such
/// as the link above a spec test, stays as it is: the lint allows a comment
/// that is only a URL to be long. So a line it changes is one that the lint
/// fails. The code of an example, fenced or indented, stays as it is too.
///
/// Throws a [FormatException] when [text] does not parse.
String wrapLongComments(String text) {
  final parsed = parseString(content: text, throwIfDiagnostics: false);
  final error = parsed.errors.firstOrNull;
  if (error != null) {
    final line = parsed.lineInfo.getLocation(error.offset).lineNumber;
    throw FormatException('Line $line does not parse: ${error.message}');
  }
  final wrapped = StringBuffer();
  var copied = 0;
  for (final comments in _commentsByToken(parsed.unit.beginToken)) {
    var inFence = false;
    for (final comment in comments) {
      if (_fence.hasMatch(comment.lexeme)) inFence = !inFence;
      if (inFence || _code.hasMatch(comment.lexeme)) continue;
      final lineStart = parsed.lineInfo.getOffsetOfLine(
        parsed.lineInfo.getLocation(comment.offset).lineNumber - 1,
      );
      final indent = text.substring(lineStart, comment.offset);
      final lines = indent.trim().isEmpty
          ? _wrap(indent, comment.lexeme)
          : null;
      if (lines == null) continue;
      wrapped
        ..write(text.substring(copied, lineStart))
        ..write(lines.join('\n'));
      copied = comment.end;
    }
  }
  return (wrapped..write(text.substring(copied))).toString();
}

/// The line that opens or closes a fenced code block in a comment.
final _fence = RegExp(r'^///?\s*(```|~~~)');

/// A line of an indented code block in a comment.
final _code = RegExp(r'^///? {5,}\S');

/// The comments of the tokens from [token] on, in the order of the file:
/// one list for each token that has comments before it, such as the lines
/// of one doc comment.
Iterable<List<Token>> _commentsByToken(Token token) sync* {
  for (Token? next = token; next != null; next = next.next) {
    final comments = [
      for (
        Token? comment = next.precedingComments;
        comment != null && comment.offset < next.offset;
        comment = comment.next
      )
        comment,
    ];
    if (comments.isNotEmpty) yield comments;
    if (next.isEof) return;
  }
}

/// The lines of [comment], at [indent], wrapped to [lineLength], or `null`
/// when it stays as it is.
List<String>? _wrap(String indent, String comment) {
  final match = RegExp(r'^(///?)(?!/)\s*(.*)$').firstMatch(comment);
  if (match == null || indent.length + comment.length <= lineLength) {
    return null;
  }
  final words = match[2]!.trim().split(RegExp(r'\s+'));
  // An analyzer directive keeps its line, or it stops working.
  if (words.length < 2 ||
      words.first.startsWith(RegExp('ignore(_for_file)?:'))) {
    return null;
  }
  final start = '$indent${match[1]}';
  final lines = <String>[];
  var line = '$start ${words.first}';
  for (final word in words.skip(1)) {
    if (line.length + 1 + word.length > lineLength) {
      lines.add(line);
      line = '$start $word';
    } else {
      line = '$line $word';
    }
  }
  return lines..add(line);
}
