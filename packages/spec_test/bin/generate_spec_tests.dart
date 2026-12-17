// The generator as the program the spec test sync of supabase/sdk runs, see
// `generator` in ../spec_tests.yaml:
//
//   dart run spec_test:generate_spec_tests < request.json
//
// It reads the request of the sync on its standard input, and prints the test
// file and the stubs of each capability as JSON. A request it cannot read is
// named on the standard error, and the exit code is then 1.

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
