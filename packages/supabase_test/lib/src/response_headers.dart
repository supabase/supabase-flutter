/// Keeps a single `content-type` so a caller can override the default
/// with any capitalization of the header name.
Map<String, String> responseHeaders(
  String contentType,
  Map<String, String> headers,
) => {
  'content-type': contentType,
  for (final MapEntry(:key, :value) in headers.entries)
    (key.toLowerCase() == 'content-type' ? 'content-type' : key): value,
};
