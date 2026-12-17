/// The anchors GitHub generates for the headings of [markdown], outside fenced
/// code blocks.
Set<String> headingAnchors(String markdown) {
  final anchors = <String>{};
  final counts = <String, int>{};
  void add(String heading) {
    final slug = heading
        .replaceAllMapped(
          RegExp(r'!?\[([^\]]*)\]\([^)]*\)'),
          (link) => link[1]!,
        )
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s_-]', unicode: true), '')
        .replaceAll(' ', '-');
    var count = counts[slug] ?? 0;
    var anchor = slug;
    while (anchors.contains(anchor)) {
      count++;
      anchor = '$slug-$count';
    }
    counts[slug] = count;
    anchors.add(anchor);
  }

  String? previous;
  for (final line in _proseLines(markdown)) {
    final atx = RegExp(r'^ {0,3}#{1,6}\s+(.*?)(\s+#+)?\s*$').firstMatch(line);
    if (atx != null) {
      add(atx[1]!);
      previous = null;
      continue;
    }
    final paragraph = previous;
    if (paragraph != null && RegExp(r'^ {0,3}(=+|-+)\s*$').hasMatch(line)) {
      add(paragraph);
      previous = null;
      continue;
    }
    previous = _startsParagraph(line) ? line : null;
  }
  return anchors;
}

/// The anchors of the links in [markdown] that point into the same document,
/// such as `[order](#order-now-sorts-ascending-by-default)`, outside code.
Iterable<String> inPageLinks(String markdown) => _proseLines(markdown)
    .map((line) => line.replaceAll(RegExp('`[^`]*`'), ''))
    .expand((line) => RegExp(r'\]\(#([^)\s]+)\)').allMatches(line))
    .map((match) => match[1]!);

/// The lines of [markdown] outside fenced code blocks, with an empty line in
/// place of each block. A fence closes only on a line of the same character,
/// at least as long as the opening one.
Iterable<String> _proseLines(String markdown) sync* {
  final fence = RegExp(r'^ {0,3}(`{3,}|~{3,})');
  String? opening;
  for (final line in markdown.split('\n')) {
    final marker = fence.firstMatch(line)?[1];
    final open = opening;
    if (open == null) {
      if (marker != null) {
        opening = marker;
        yield '';
        continue;
      }
      yield line;
    } else if (marker != null &&
        marker[0] == open[0] &&
        marker.length >= open.length &&
        line.trim() == marker) {
      opening = null;
    }
  }
}

bool _startsParagraph(String line) =>
    line.trim().isNotEmpty &&
    !RegExp(r'^\s*([-*+>|]|\d+[.)]\s|<)').hasMatch(line);
