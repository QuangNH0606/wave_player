import 'dart:io';
import 'dart:typed_data';

/// Reads local file bytes on platforms with `dart:io`, honoring [maxBytes].
Future<Uint8List?> readLocalFileBytes(
  String path, {
  required int maxBytes,
}) async {
  try {
    final file = File(path);
    if (!await file.exists()) return null;
    final size = await file.length();
    if (size <= 0 || size > maxBytes) return null;
    return await file.readAsBytes();
  } catch (_) {
    return null;
  }
}

/// Identifies the current version of the file at [path] by size and time.
Future<String?> localFileStamp(String path) async {
  final stat = await FileStat.stat(path);
  if (stat.type == FileSystemEntityType.notFound) return null;
  return '${stat.size}-${stat.modified.microsecondsSinceEpoch}';
}
