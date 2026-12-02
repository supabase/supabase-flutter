// coverage:ignore-file
import 'dart:typed_data';

import 'package:meta/meta.dart';

/// A stub for the `dart:io` [File] class.
typedef File = dynamic;

@internal
Future<void> writeStreamAtomically(
  Stream<Uint8List> bytes,
  String destination,
) {
  try {
    bytes.listen(null).cancel().ignore();
  } on StateError {
    // The stream already has a listener, which owns its cancellation.
  }
  throw UnsupportedError('Writing a download to a file needs dart:io.');
}
