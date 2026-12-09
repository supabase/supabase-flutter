import 'dart:convert';

import 'package:http/http.dart' as http;

import 'utils.dart';

/// Deletes every mail the local stack has delivered so far.
Future<void> deleteAllMail() async {
  await http.delete(Uri.parse('$localStackMailUrl/api/v1/messages'));
}

/// Waits for the auth service to deliver a mail to [toEmail] and returns the
/// auth link in it.
Future<Uri> waitForAuthLink(String authUrl, String toEmail) async {
  for (var attempt = 0; attempt < 40; attempt++) {
    final search = await _getJson(
      '$localStackMailUrl/api/v1/search?query=${Uri.encodeQueryComponent('to:$toEmail')}',
    );
    final messages = search['messages'] as List;
    if (messages.isNotEmpty) {
      final message = await _getJson(
        '$localStackMailUrl/api/v1/message/${messages.first['ID']}',
      );
      // The link is followed by the text of the mail, so it ends at the
      // first whitespace or wrapping bracket.
      final link = RegExp(
        '${RegExp.escape(authUrl)}'
        r'/verify\?[^\s)>]+',
      ).firstMatch(message['Text'] as String)!.group(0)!;
      return Uri.parse(link);
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  throw StateError('No mail was delivered to $toEmail');
}

/// Opens the auth [link] like a browser would and returns the URL the auth
/// service redirects to, which carries the result for
/// `AuthClient.getSessionFromUrl`.
Future<Uri> followAuthLink(Uri link) async {
  final client = http.Client();
  try {
    final request = http.Request('GET', link)..followRedirects = false;
    final response = await client.send(request);
    return Uri.parse(response.headers['location']!);
  } finally {
    client.close();
  }
}

/// Waits for the auth link sent to [toEmail], opens it and returns the URL
/// the auth service redirects to.
Future<Uri> openMailedAuthLink(String authUrl, String toEmail) async =>
    followAuthLink(await waitForAuthLink(authUrl, toEmail));

Future<Map<String, dynamic>> _getJson(String url) async =>
    jsonDecode((await http.get(Uri.parse(url))).body) as Map<String, dynamic>;
