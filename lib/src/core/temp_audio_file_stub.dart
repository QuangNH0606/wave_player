import 'dart:typed_data';

/// Non-IO stub: there is no file system to write to.
Future<String?> writeTempAudioFile(Uint8List bytes) async => null;

/// Non-IO stub.
Future<void> deleteTempAudioFile(String path) async {}
