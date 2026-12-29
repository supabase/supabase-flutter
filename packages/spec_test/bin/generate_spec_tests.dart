import 'dart:convert';
import 'dart:io';

import 'package:spec_test/src/generator.dart';

Future<void> main() async {
  final request = await utf8.decodeStream(stdin);
  try {
    stdout.writeln(jsonEncode(generateSpecTests(jsonDecode(request))));
  } on FormatException catch (error) {
    stderr.writeln('The request of the sync cannot be read: ${error.message}');
    exitCode = 1;
  }
}
