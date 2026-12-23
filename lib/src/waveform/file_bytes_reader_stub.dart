import 'dart:typed_data';

/// Non-IO stub for reading local file bytes.
Future<Uint8List?> readLocalFileBytes(
  String path, {
  required int maxBytes,
}) async =>
    null;

/// Non-IO stub for identifying a local file version.
Future<String?> localFileStamp(String path) async => null;
