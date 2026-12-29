import 'dart:convert';
import 'dart:io';

import 'package:spec_test/src/reader.dart';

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
