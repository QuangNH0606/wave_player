import 'dart:typed_data';

import 'web_audio_extractor_stub.dart'
    if (dart.library.js_interop) 'web_audio_extractor_web.dart' as impl;

/// Decodes encoded audio [bytes] (MP3, M4A, OGG, WAV, FLAC, etc.) using the
/// browser's Web Audio API (`AudioContext.decodeAudioData`) on Web platforms,
/// returning [targetSamples] normalized amplitudes in `0.0..1.0`.
///
/// Returns `null` on non-Web platforms or if decoding fails.
Future<List<double>?> decodeWithWebAudio(
  Uint8List bytes, {
  required int targetSamples,
}) =>
    impl.decodeWithWebAudio(bytes, targetSamples: targetSamples);
