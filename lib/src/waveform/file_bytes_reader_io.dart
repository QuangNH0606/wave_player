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
