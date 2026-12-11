// The reader as the program the spec test sync of supabase/sdk runs, see
// `reader` in ../../test-generator/spec-tests.config.mjs:
//
//   dart bin/read_spec_tests.dart <path of a test file>...
//
// It prints the spec tests of each file as JSON. A file that cannot be read
// is named on the standard error, and the exit code is then 1.

import 'dart:convert';
import 'dart:io';

import 'package:spec_test_reader/spec_test_reader.dart';

void main(List<String> paths) {
  final files = <Map<String, Object?>>[];
  for (final path in paths) {
    try {
      final tests = readSpecTests(File(path).readAsStringSync());
      files.add({'path': path, 'tests': tests});
    } on FormatException catch (error) {
      stderr.writeln('$path: ${error.message}');
      exitCode = 1;
    } on FileSystemException catch (error) {
      stderr.writeln('$path: ${error.message}');
      exitCode = 1;
    }
  }
  if (exitCode == 0) stdout.writeln(jsonEncode({'files': files}));
}
