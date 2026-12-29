import 'dart:io';

Future<void> main() async {
  await _run('flutter', ['analyze', '--no-fatal-infos']);

  await _run('flutter', [
    'test',
  ], workingDirectory: 'packages/supabase_flutter');
}

Future<void> _run(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
}) async {
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: workingDirectory,
    mode: ProcessStartMode.inheritStdio,
    runInShell: true,
  );
  final exitCode = await process.exitCode;
  if (exitCode != 0) {
    exit(exitCode);
  }
}
