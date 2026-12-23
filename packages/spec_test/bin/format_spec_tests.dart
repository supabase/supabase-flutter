import 'dart:io';

import 'package:spec_test/src/formatter.dart';

/// Formats the test files at [paths] as CI wants them: `dart format`, then
/// the comments that `dart format` leaves longer than the lint allows.
Future<void> main(List<String> paths) async {
  if (paths.isEmpty) return;
  final format = await Process.run(Platform.resolvedExecutable, [
    'format',
    ...paths,
  ]);
  if (format.exitCode != 0) {
    stderr
      ..write(format.stdout)
      ..write(format.stderr);
    exitCode = format.exitCode;
    return;
  }
  for (final path in paths) {
    try {
      final file = File(path);
      final text = file.readAsStringSync();
      final wrapped = wrapLongComments(text);
      if (wrapped != text) file.writeAsStringSync(wrapped);
    } on FormatException catch (error) {
      stderr.writeln('$path: ${error.message}');
      exitCode = 1;
    } on FileSystemException catch (error) {
      stderr.writeln('$path: ${error.message}');
      exitCode = 1;
    }
  }
}
