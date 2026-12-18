# Wave Player

A production-ready Flutter package for interactive audio waveform visualization and playback — built with a reactive controller, real WAV & Web Audio waveform extraction, composable widgets, Material `ThemeExtension` theming, and full accessibility.

> **Package:** [wave_player on pub.dev](https://pub.dev/packages/wave_player)

[![pub package](https://img.shields.io/pub/v/wave_player.svg)](https://pub.dev/packages/wave_player)
[![Dart SDK](https://img.shields.io/badge/dart%20sdk-%3E%3D3.6.0%20%3C4.0.0-blue)](https://pub.dev/packages/wave_player)
[![Flutter](https://img.shields.io/badge/flutter-%3E%3D3.27.0-blue)](https://flutter.dev/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Demo

| Screenshot | Recording 1 | Recording 2 |
| :---: | :---: | :---: |
| ![](https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/screenshot.png) | ![](https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/recording_1.gif) | ![](https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/recording_2.gif) |

## Key Features

- **Reactive Controller (`WaveformPlayerController`)** — `ChangeNotifier` & `ValueListenable<WavePlayerState>` with zero-polling updates, playback speed (`0.25x–4x`), volume, loop mode, buffering progress, skip `±Δ`, retry, and race-condition guards.
- **Unified Audio Sources (`WaveAudioSource`)** — Sealed class supporting `.url` (with custom HTTP headers), `.asset`, `.file`, and `.bytes`, plus instant `waveform` precomputed peaks.
- **Real Pure-Dart Waveform Pipeline** —
  1. Instant `precomputedWaveform` peaks (`0.0..1.0`)
  2. Resolution-independent LRU `WaveformCache` + `O(N)` `WaveformResampler` on resize
  3. Real RIFF/WAVE chunk parser (`8/16/24/32-bit PCM` & `32-bit IEEE Float`, mono/stereo) running in a background **Isolate**
  4. Real browser **Web Audio API** (`decodeAudioData`) decoding on Flutter Web (MP3/M4A/OGG/WAV)
  5. Pluggable `WaveformExtractor` interface (plug in `just_waveform` or FFmpeg if desired) + deterministic fallback
- **16 Studio-Grade Waveform Designs** — `bars`, `mirrored` (SoundCloud), `bottomAligned`, `smoothLine` (Aurora), `needle` (Optical Fiber), `segmented` (Glass VU), `dotMatrix` (Liquid Pearl), `oscilloscope` (Siri Wave), `gradientWave` (Iridescent), `lollipop` (Glass Pins), `ribbon` (Liquid Ribbon), `peakHold` (Studio Peak EQ), `dnaHelix` (Harmonic Helix), `stepped` (Digital Staircase), `pulseLine` (Acoustic ECG), and `constellation` (Starlight) — rendered with a **256-level analytical GPU anti-aliasing engine** (SDF circle/ring atlas + vertex-alpha curves + physical pixel-grid alignment) for crisp, zero-jaggedness 120fps rendering on Impeller Vulkan, Metal, Skia, and Web.
- **Collector Vinyl Turntable (`WaveVinylDisc` & `WaveformPlayerLayout.vinyl`)** — 6 photorealistic pressings (`classicBlack`, `amberGold`, `liquidGlass`, `emeraldSmoke`, `rosePearl`, `holographic`) with 33⅓ RPM inertia physics, articulated 2-stage S-tonearm tracking, rotating Technics strobe dots, and **4 100% responsive form factors** (`VinylLayoutStyle.turntable`, `square`, `horizontal`, `miniBar`) that adapt to any container width or height without overflow.
- **Composable Widgets & Presets** — Built-in `compact`, `card`, `chatBubble`, `studio`, and `vinyl` layouts, Liquid Glass shimmer loading skeleton, full `builder` escape hatch, plus standalone `WaveformSlider`, `WaveVinylDisc`, `WavePlayButton`, `WaveDurationText`, and `WaveSpeedButton`.
- **Idiomatic Flutter Theming** — `WavePlayerTheme` (`ThemeExtension`) with `.light()`, `.dark()`, `.fromColorScheme()`, and `WavePlayerThemeScope` for per-widget styling (e.g., incoming vs. outgoing chat bubbles).
- **Accessibility & Desktop/Web UX** — Full `Semantics`, keyboard shortcuts (`Space`, `←/→`, `Home/End`), hover preview + timestamp tooltip, RTL support, and `ListView`-safe horizontal scrubbing.
- **Pluggable Audio Engine (`WaveAudioEngine`)** — Uses `just_audio` out of the box on Android, iOS, Web, and macOS, and supports Windows/Linux or custom backends via `WaveAudioEngine`.

## Installation

```yaml
dependencies:
  wave_player: ^1.0.0
```

```bash
flutter pub get
```

## Quick Start

### Drop-in URL / Asset / File / Bytes

```dart
import 'package:wave_player/wave_player.dart';

// Remote URL (with optional auth headers & precomputed peaks)
WaveformPlayer.url(
  'https://example.com/audio.mp3',
  headers: const {'Authorization': 'Bearer token'},
  waveform: const [0.2, 0.5, 0.9, 0.6, 0.3],
)

// Bundled asset
WaveformPlayer.asset('assets/audio/sample.mp3')

// Local file
WaveformPlayer.file('/path/to/recording.wav')

// Raw bytes
WaveformPlayer.bytes(myUint8List, mimeType: 'audio/wav')
```

### Reactive Controller

```dart
final controller = WaveformPlayerController(
  initialSource: const WaveAudioSource.url('https://example.com/podcast.mp3'),
);

WaveformPlayer.controller(
  controller,
  layout: WaveformPlayerLayout.card,
  title: 'Episode 42',
  subtitle: 'Flutter Engineering',
  waveformStyle: WaveformStyle.mirrored,
  showSpeedButton: true,
  durationDisplayMode: WaveDurationDisplayMode.elapsedAndTotal,
);

// Programmatic control:
await controller.play();
await controller.pause();
await controller.seekBy(const Duration(seconds: 15));
await controller.setSpeed(1.5);
await controller.setLoopMode(WaveLoopMode.one);

// Reactive UI without timers:
ValueListenableBuilder<WavePlayerState>(
  valueListenable: controller,
  builder: (context, state, _) => Text(
    '${(state.progress * 100).round()}% (${state.status.name})',
  ),
);

// Remember to dispose when done:
controller.dispose();
```

### Theming (`ThemeExtension` & Subtree Scope)

```dart
// Global MaterialApp theme (Light + Dark)
MaterialApp(
  theme: ThemeData.light().copyWith(
    extensions: [WavePlayerTheme.light()],
  ),
  darkTheme: ThemeData.dark().copyWith(
    extensions: [WavePlayerTheme.dark()],
  ),
);

// Local override for a single chat bubble
WavePlayerThemeScope(
  theme: WavePlayerTheme.light(primaryColor: Colors.teal),
  child: WaveformPlayer.asset(
    'assets/voice.mp3',
    layout: WaveformPlayerLayout.chatBubble,
  ),
);
```

### Collector Vinyl Turntable (Responsive Form Factors)

```dart
WaveformPlayer.asset(
  'assets/audio/nocturne.mp3',
  layout: WaveformPlayerLayout.vinyl,
  vinylStyle: VinylDiscStyle.amberGold,
  vinylLayoutStyle: VinylLayoutStyle.square, // turntable | square | horizontal | miniBar
  waveformStyle: WaveformStyle.dnaHelix,
  title: 'Nocturne in Velvet',
  subtitle: 'Amber 24K • Limited Pressing',
  showSpeedButton: true,
)
```

### Standalone `WaveformSlider`

```dart
WaveformSlider(
  value: positionMs,
  max: durationMs,
  bufferedValue: bufferedMs,
  samples: normalizedAmplitudes, // 0.0..1.0
  waveformStyle: WaveformStyle.mirrored,
  thumbShape: ThumbShape.roundedBar,
  onChanged: (ms) => setState(() => positionMs = ms),
  onChangeEnd: (ms) => seekAudio(ms),
)
```

### Custom Audio Engine (Windows / Linux / Testing)

Implement `WaveAudioEngine` and pass it to `WaveformPlayerController(engine: myEngine)` or `WaveformPlayer.url(..., engine: myEngine)`.

### Custom Waveform Extractor (e.g., Native Mobile MP3/M4A Decoding)

Implement `WaveformExtractor` and pass it via `CompositeWaveformExtractor(customExtractor: myExtractor)` to plug in `just_waveform`, FFmpeg, or a backend peak service:

```dart
class MyNativeExtractor implements WaveformExtractor {
  @override
  Future<List<double>?> extract(
    WaveAudioSource source, {
    int targetSamples = CompositeWaveformExtractor.defaultSampleCount,
  }) async {
    // Decode real peaks (normalized 0.0..1.0) or fetch from your API.
    return null; // Return null to fall back cleanly to built-in extractors.
  }
}

final controller = WaveformPlayerController(
  initialSource: const WaveAudioSource.url('https://example.com/track.mp3'),
  extractor: CompositeWaveformExtractor(customExtractor: MyNativeExtractor()),
);
```

## Requirements

- Dart `>= 3.6.0 < 4.0.0`
- Flutter `>= 3.27.0`
- Out-of-the-box audio playback: Android, iOS, Web, macOS (`just_audio`)
- Desktop (Windows / Linux): supported via custom `WaveAudioEngine` (or `just_audio_media_kit`)

## Dependencies

- [`just_audio`](https://pub.dev/packages/just_audio) — Default cross-platform audio engine
- [`http`](https://pub.dev/packages/http) — Streaming HTTP fetch for WAV/Web Audio extraction
- [`web`](https://pub.dev/packages/web) — Web Audio API interop on Flutter Web

## License

MIT — see [LICENSE](LICENSE).
