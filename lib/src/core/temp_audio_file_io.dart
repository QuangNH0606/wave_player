import 'dart:io';
import 'dart:typed_data';

const _prefix = 'wave_player_';
Future<Directory>? _directory;
int _nextId = 0;

/// Writes [bytes] to a new temporary file and returns its path, or `null` if
/// the file could not be written.
Future<String?> writeTempAudioFile(Uint8List bytes) async {
  try {
    final directory = await (_directory ??= _prepareDirectory());
    final file = File('${directory.path}/${_nextId++}');
    await file.writeAsBytes(bytes);
    return file.path;
  } catch (_) {
    _directory = null;
    return null;
  }
}

/// Deletes a file created by [writeTempAudioFile].
Future<void> deleteTempAudioFile(String path) async {
  try {
    await File(path).delete();
  } catch (_) {
    // Already gone, for example because the system cleared the cache.
  }
}

/// Creates a directory for this process and removes the ones left behind by
/// earlier runs that were killed before they could clean up.
Future<Directory> _prepareDirectory() async {
  final root = Directory.systemTemp;
  final own = '$_prefix$pid';
  await for (final entry in root.list(followLinks: false)) {
    final name = entry.path.split(Platform.pathSeparator).last;
    final owner = name.startsWith(_prefix)
        ? int.tryParse(name.substring(_prefix.length))
        : null;
    if (entry is Directory && owner != null && name != own) {
      try {
        await entry.delete(recursive: true);
      } catch (_) {
        // Try again on the next run.
      }
    }
  }
  return Directory('${root.path}/$own').create();
}
