import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:meta/meta.dart';

export 'dart:io' show File;

@internal
Future<void> writeStreamAtomically(
  Stream<Uint8List> bytes,
  String destination,
) async {
  final File temporary;
  final RandomAccessFile file;
  try {
    (temporary, file) = await _openTemporaryFile(destination);
  } catch (_) {
    _cancel(bytes);
    rethrow;
  }

  try {
    try {
      await for (final chunk in bytes) {
        await file.writeFrom(chunk);
      }
    } finally {
      await file.close();
    }
    await temporary.rename(destination);
  } catch (_) {
    await _deleteIfPresent(temporary);
    rethrow;
  }
}

Future<(File, RandomAccessFile)> _openTemporaryFile(String destination) async {
  final random = Random.secure();
  while (true) {
    final candidate = File(
      '$destination.${random.nextInt(1 << 32).toRadixString(16)}.tmp',
    );
    try {
      await candidate.create(exclusive: true);
    } on PathExistsException {
      continue;
    }
    try {
      return (candidate, await candidate.open(mode: FileMode.write));
    } catch (_) {
      await _deleteIfPresent(candidate);
      rethrow;
    }
  }
}

Future<void> _deleteIfPresent(File file) async {
  try {
    await file.delete();
  } on PathNotFoundException {
    // The file is already gone.
  }
}

void _cancel(Stream<Uint8List> bytes) {
  try {
    bytes.listen(null).cancel().ignore();
  } on StateError {
    // The stream already has a listener, which owns its cancellation.
  }
}
