/// [headers] with lowercase names, like the `package:http` clients return
/// them, under a `content-type` of [contentType] unless [headers] has one.
Map<String, String> responseHeaders(
  String contentType,
  Map<String, String> headers,
) => {
  'content-type': contentType,
  for (final MapEntry(:key, :value) in headers.entries)
    key.toLowerCase(): value,
};
