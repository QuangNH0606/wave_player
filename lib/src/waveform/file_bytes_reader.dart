import 'dart:typed_data';

import 'file_bytes_reader_stub.dart'
    if (dart.library.io) 'file_bytes_reader_io.dart' as impl;

/// Reads up to [maxBytes] from a local file at [path], returning `null` on
/// unsupported platforms (such as Web) or if the file exceeds [maxBytes].
Future<Uint8List?> readLocalFileBytes(String path, {required int maxBytes}) =>
    impl.readLocalFileBytes(path, maxBytes: maxBytes);
