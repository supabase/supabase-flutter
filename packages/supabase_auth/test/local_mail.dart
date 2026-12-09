import 'dart:convert';

import 'package:http/http.dart' as http;

import 'utils.dart';

/// Deletes every mail the local stack has delivered so far.
Future<void> deleteAllMail() async {
  await http.delete(Uri.parse('$localStackMailUrl/api/v1/messages'));
}

/// Waits for the auth service to deliver a mail with an auth link to
/// [toEmail] and returns that link.
Future<Uri> waitForAuthLink(String authUrl, String toEmail) async {
  // The link is followed by the text of the mail, so it ends at the first
  // whitespace or wrapping bracket.
  final linkPattern = RegExp(
    '${RegExp.escape(authUrl)}'
    r'/verify\?[^\s)>]+',
  );
  final searchUrl = Uri.parse(
    '$localStackMailUrl/api/v1/search',
  ).replace(queryParameters: {'query': 'to:$toEmail'});
  for (var attempt = 0; attempt < 40; attempt++) {
    final search = await _getJson(searchUrl);
    for (final summary in search['messages'] as List) {
      final message = await _getJson(
        Uri.parse('$localStackMailUrl/api/v1/message/${summary['ID']}'),
      );
      final link = linkPattern.firstMatch(message['Text'] as String);
      if (link != null) return Uri.parse(link.group(0)!);
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  throw StateError('No mail with an auth link was delivered to $toEmail');
}

/// Opens the auth [link] like a browser would and returns the URL the auth
/// service redirects to, which carries the result for
/// `AuthClient.getSessionFromUrl`.
Future<Uri> followAuthLink(Uri link) async {
  final client = http.Client();
  try {
    final request = http.Request('GET', link)..followRedirects = false;
    final response = await client.send(request);
    final location = response.headers['location'];
    if (location == null) {
      throw StateError(
        'The auth link did not redirect: ${response.statusCode} '
        '${await response.stream.bytesToString()}',
      );
    }
    return Uri.parse(location);
  } finally {
    client.close();
  }
}

/// Waits for the auth link sent to [toEmail], opens it and returns the URL
/// the auth service redirects to.
Future<Uri> openMailedAuthLink(String authUrl, String toEmail) async =>
    followAuthLink(await waitForAuthLink(authUrl, toEmail));

Future<Map<String, dynamic>> _getJson(Uri url) async =>
    jsonDecode((await http.get(url)).body) as Map<String, dynamic>;
