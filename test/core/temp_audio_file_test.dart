import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/src/core/temp_audio_file.dart';

void main() {
  test('writes distinct files, deletes them, and clears earlier runs',
      () async {
    // 0 is never the id of a real app process.
    final leftover = Directory('${Directory.systemTemp.path}/wave_player_0');
    await leftover.create();
    await File('${leftover.path}/1').writeAsBytes([1]);

    final first = (await writeTempAudioFile(Uint8List.fromList([1, 2])))!;
    final second = (await writeTempAudioFile(Uint8List.fromList([3])))!;
    expect(first, isNot(second));
    expect(await File(first).readAsBytes(), [1, 2]);
    expect(leftover.existsSync(), isFalse);

    await deleteTempAudioFile(first);
    await deleteTempAudioFile(first); // A missing file is not an error.
    await deleteTempAudioFile(second);
    expect(File(first).existsSync(), isFalse);
    expect(File(second).existsSync(), isFalse);
  });
}
