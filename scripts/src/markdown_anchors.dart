/// The anchors GitHub generates for the headings of [markdown], outside fenced
/// code blocks.
Set<String> headingAnchors(String markdown) {
  final anchors = <String>{};
  final counts = <String, int>{};
  var inFence = false;
  for (final line in markdown.split('\n')) {
    if (line.trimLeft().startsWith('```')) {
      inFence = !inFence;
      continue;
    }
    if (inFence) continue;
    final heading = RegExp(r'^#{1,6}\s+(.*?)\s*#*\s*$').firstMatch(line);
    if (heading == null) continue;
    final slug = heading[1]!
        .replaceAllMapped(
          RegExp(r'!?\[([^\]]*)\]\([^)]*\)'),
          (link) => link[1]!,
        )
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s_-]', unicode: true), '')
        .replaceAll(' ', '-');
    final count = counts[slug] ?? 0;
    counts[slug] = count + 1;
    anchors.add(count == 0 ? slug : '$slug-$count');
  }
  return anchors;
}

/// The anchors of the links in [markdown] that point into the same document,
/// such as `[order](#order-now-sorts-ascending-by-default)`.
Iterable<String> inPageLinks(String markdown) =>
    RegExp(r'\]\(#([^)\s]+)\)').allMatches(markdown).map((match) => match[1]!);
