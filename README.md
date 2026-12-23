<div align="center">

# wave_player

A Flutter audio player and waveform visualization package with 16 waveform styles, 5 built-in player layouts (including a responsive vinyl turntable), real MP3, AAC/M4A and WAV waveforms extracted in pure Dart, reactive controller state, and Material `ThemeExtension` theming.

[![pub package](https://img.shields.io/pub/v/wave_player.svg)](https://pub.dev/packages/wave_player)
[![pub points](https://img.shields.io/pub/points/wave_player)](https://pub.dev/packages/wave_player/score)
[![GitHub](https://img.shields.io/badge/GitHub-wave__player-181717?logo=github)](https://github.com/QuangNH0606/wave_player)
[![Dart SDK](https://img.shields.io/badge/dart%20sdk-%3E%3D3.6.0%20%3C4.0.0-blue)](https://dart.dev/)
[![Flutter](https://img.shields.io/badge/flutter-%3E%3D3.27.0-blue)](https://flutter.dev/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

<br />

<table>
  <tr>
    <td align="center" width="48%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/demo_vinyl.gif" width="260" alt="Vinyl Turntable Demo" /><br />
      <strong>Vinyl Player</strong><br />
      <sub>6 disc styles • 4 responsive layouts • tonearm progress tracking</sub>
    </td>
    <td align="center" width="52%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/ribbon.gif" width="290" alt="WaveformStyle.ribbon" /><br />
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/dna_helix.gif" width="290" alt="WaveformStyle.dnaHelix" /><br />
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/peak_hold.gif" width="290" alt="WaveformStyle.peakHold" /><br />
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/constellation.gif" width="290" alt="WaveformStyle.constellation" /><br />
      <strong>16 Waveform Styles</strong><br />
      <sub>SDF atlas &amp; vertex-alpha GPU rendering • pixel-aligned on Impeller</sub>
    </td>
  </tr>
</table>

</div>

---

## Table of Contents

- [Features](#features)
- [Installation & Platform Setup](#installation--platform-setup)
- [Quick Start](#quick-start)
- [Waveform Styles](#waveform-styles)
  - [Standalone `WaveformSlider`](#standalone-waveformslider)
- [Vinyl Player (`WaveformPlayerLayout.vinyl`)](#vinyl-player-waveformplayerlayoutvinyl)
  - [Standalone `WaveVinylDisc`](#standalone-wavevinyldisc)
- [Player Layouts & Custom `builder`](#player-layouts--custom-builder)
- [Controller & Playback Coordination](#controller--playback-coordination)
- [Theming](#theming)
- [Waveform Extraction & Custom Backends](#waveform-extraction--custom-backends)
- [Accessibility & Input](#accessibility--input)
- [API Reference](#api-reference)
- [Requirements & License](#requirements--license)

---

## Features

- **16 waveform renderers** (`WaveformStyle`) supporting solid colors, multi-stop gradients, buffered progress, and 4 thumb shapes. Circles and curves are rendered via a batched SDF texture atlas (`Canvas.drawAtlas`) and vertex-alpha meshes (`Canvas.drawVertices`) snapped to physical pixels to avoid MSAA aliasing on Impeller.
- **5 built-in player layouts** (`compact`, `card`, `studio`, `chatBubble`, `vinyl`), plus a custom `builder` callback and standalone composable widgets (`WaveformSlider`, `WaveVinylDisc`, `WavePlayButton`, `WaveDurationText`, `WaveSpeedButton`).
- **Responsive vinyl turntable** (`WaveVinylDisc` / `WaveformPlayerLayout.vinyl`) with 6 disc styles and 4 form factors (`turntable`, `square`, `horizontal`, `miniBar`).
- **Reactive state management** via `WaveformPlayerController` (`ChangeNotifier` & `ValueListenable<WavePlayerState>`), with speed, volume, loop mode, skip, retry, and race-condition guards.
- **Multi-player coordination** via `WaveAudioCoordinator` so playing one item automatically pauses other players in the same group.
- **Tiered waveform extraction** supporting precomputed peaks, LRU caching, `O(N)` resampling, pure-Dart isolate parsing of MP3, AAC/M4A and WAV on every native platform, Web Audio API decoding on Flutter Web, and custom `WaveformExtractor` / `WaveAudioEngine` implementations.
- **Accessibility & desktop/web input**: `Semantics`, keyboard shortcuts (`Space`, `←/→`, `Home/End`), hover tooltips, RTL support, and `ListView`-compatible horizontal scrubbing.

---

## Installation & Platform Setup

Add `wave_player` to `pubspec.yaml`:

```yaml
dependencies:
  wave_player: ^1.0.0
```

```bash
flutter pub get
```

### Platform Notes

- **Android, iOS, macOS, Web:** Playback uses [`just_audio`](https://pub.dev/packages/just_audio) by default.
  - **Android:** Declare `<uses-permission android:name="android.permission.INTERNET"/>` in `AndroidManifest.xml` for remote URLs.
  - **iOS / macOS:** Configure `NSAppTransportSecurity` in `Info.plist` if loading non-HTTPS URLs.
  - **Web:** Browser-side peak decoding via the Web Audio API requires `Access-Control-Allow-Origin` headers on remote audio servers; otherwise extraction falls back to deterministic peaks.
- **Windows / Linux:** Provide a custom `WaveAudioEngine` implementation (for example wrapping `just_audio_media_kit` or `audioplayers`) via `WaveformPlayer(engine: ...)` or `WaveformPlayerController(engine: ...)`.

---

## Quick Start

```dart
import 'package:wave_player/wave_player.dart';

// 1. Remote URL (supports custom HTTP headers and precomputed peaks)
WaveformPlayer.url(
  'https://example.com/episode-42.mp3',
  headers: const {'Authorization': 'Bearer <token>'},
  waveform: const [0.18, 0.45, 0.88, 0.62, 0.34, 0.76, 0.50],
  layout: WaveformPlayerLayout.card,
  title: 'Episode 42',
  subtitle: 'Podcast • 18:24',
  showSpeedButton: true,
)

// 2. Flutter asset
WaveformPlayer.asset(
  'assets/audio/sample.mp3',
  layout: WaveformPlayerLayout.compact,
  waveformStyle: WaveformStyle.gradientWave,
)

// 3. Local file
WaveformPlayer.file(
  '/path/to/recording.wav',
  layout: WaveformPlayerLayout.chatBubble,
  isOutgoing: true,
)

// 4. In-memory bytes (uses zero-copy Uint8List.sublistView range streaming)
WaveformPlayer.bytes(
  wavBytes,
  mimeType: 'audio/wav',
  waveformStyle: WaveformStyle.peakHold,
)

// 5. External controller
WaveformPlayer.controller(
  myController,
  layout: WaveformPlayerLayout.studio,
  waveformStyle: WaveformStyle.dnaHelix,
)
```

---

## Waveform Styles

All 16 styles support `activeColor` or `activeGradientColors`, resample automatically to fit the available width, and align to `devicePixelRatio`.

```dart
WaveformPlayer.asset(
  'assets/audio/track.mp3',
  waveformStyle: WaveformStyle.ribbon,        // Choose any enum below
  thumbShape: ThumbShape.none,                // circle | verticalBar | roundedBar | none
  activeGradientColors: const [
    Color(0xFF38BDF8), Color(0xFF818CF8), Color(0xFFEC4899),
  ],
)
```

| Preview | Style & Description | Usage |
| :---: | :--- | :--- |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/ribbon.gif" width="280" alt="WaveformStyle.ribbon" /> | **1. Ribbon**<br />Symmetric mirrored envelope curve with translucent fill and upper/lower outlines. | `WaveformStyle.ribbon`<br />`thumbShape: ThumbShape.none`<br />`#38BDF8` → `#818CF8` → `#EC4899` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/dna_helix.gif" width="280" alt="WaveformStyle.dnaHelix" /> | **2. DNA Helix**<br />Two counter-phase sine curves with vertical bridge lines and SDF nodes. | `WaveformStyle.dnaHelix`<br />`thumbShape: ThumbShape.none`<br />`#06B6D4` → `#818CF8` → `#F472B6` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/peak_hold.gif" width="280" alt="WaveformStyle.peakHold" /> | **3. Peak Hold**<br />Equalizer columns with floating peak-hold caps above each bar. | `WaveformStyle.peakHold`<br />`thumbShape: ThumbShape.none`<br />`#10B981` → `#F59E0B` → `#EF4444` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/constellation.gif" width="280" alt="WaveformStyle.constellation" /> | **4. Constellation**<br />Smooth cubic spline connecting amplitude points with concentric SDF dots. | `WaveformStyle.constellation`<br />`thumbShape: ThumbShape.none`<br />`#38BDF8` → `#A855F7` → `#F472B6` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/pulse_line.gif" width="280" alt="WaveformStyle.pulseLine" /> | **5. Pulse Line**<br />Bipolar impulse polyline across a center axis with SDF crest markers. | `WaveformStyle.pulseLine`<br />`thumbShape: ThumbShape.none`<br />`#34D399` → `#06B6D4` → `#3B82F6` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/stepped.gif" width="280" alt="WaveformStyle.stepped" /> | **6. Stepped**<br />Orthogonal staircase contour following discrete sample levels. | `WaveformStyle.stepped`<br />`thumbShape: ThumbShape.none`<br />`#FB923C` → `#F43F5E` → `#EC4899` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/gradient_wave.gif" width="280" alt="WaveformStyle.gradientWave" /> | **7. Gradient Wave**<br />Centered narrow rounded bars rendered with a horizontal multi-stop gradient. | `WaveformStyle.gradientWave`<br />`thumbShape: ThumbShape.none`<br />`#38BDF8` → `#818CF8` → `#F472B6` → `#FB923C` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/oscilloscope.gif" width="280" alt="WaveformStyle.oscilloscope" /> | **8. Oscilloscope**<br />Multiple overlapping phase-shifted sine curves modulated by amplitude. | `WaveformStyle.oscilloscope`<br />`thumbShape: ThumbShape.none`<br />`#38BDF8` → `#818CF8` → `#F472B6` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/smooth_line.gif" width="280" alt="WaveformStyle.smoothLine" /> | **9. Smooth Line**<br />Filled area curve under a smoothed contour line. | `WaveformStyle.smoothLine`<br />`thumbShape: ThumbShape.none`<br />`#FA2D48` → `#F472B6` → `#FB923C` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/mirrored.gif" width="280" alt="WaveformStyle.mirrored" /> | **10. Mirrored**<br />Asymmetric upper bars with a lower-opacity reflection below a horizontal axis. | `WaveformStyle.mirrored`<br />`thumbShape: ThumbShape.none`<br />`#0EA5E9` → `#6366F1` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/needle.gif" width="280" alt="WaveformStyle.needle" /> | **11. Needle**<br />High-density thin vertical lines centered on a 1px horizontal axis. | `WaveformStyle.needle`<br />`thumbShape: ThumbShape.none`<br />`#F43F5E` → `#EC4899` → `#A855F7` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/dot_matrix.gif" width="280" alt="WaveformStyle.dotMatrix" /> | **12. Dot Matrix**<br />Grid of SDF dots scaled by sample amplitude, drawn in a single `drawAtlas` pass. | `WaveformStyle.dotMatrix`<br />`thumbShape: ThumbShape.none`<br />`#6366F1` → `#A855F7` → `#EC4899` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/segmented.gif" width="280" alt="WaveformStyle.segmented" /> | **13. Segmented**<br />Stacked discrete LED-style segments per column. | `WaveformStyle.segmented`<br />`thumbShape: ThumbShape.none`<br />`#FF2D55` → `#FF5E3A` → `#FF9500` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/lollipop.gif" width="280" alt="WaveformStyle.lollipop" /> | **14. Lollipop**<br />Thin vertical stems capped with circular SDF endpoints. | `WaveformStyle.lollipop`<br />`thumbShape: ThumbShape.none`<br />`#06B6D4` → `#14B8A6` → `#3B82F6` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/bars.gif" width="280" alt="WaveformStyle.bars" /> | **15. Bars**<br />Centered rounded vertical bars suited for voice messages and compact players. | `WaveformStyle.bars`<br />`thumbShape: ThumbShape.verticalBar`<br />`#FA2D48` → `#FF6B8B` |
| <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/bottom_aligned.gif" width="280" alt="WaveformStyle.bottomAligned" /> | **16. Bottom Aligned**<br />Vertical bars anchored to the bottom baseline. | `WaveformStyle.bottomAligned`<br />`thumbShape: ThumbShape.none`<br />`#38BDF8` → `#3B82F6` → `#6366F1` |

### Standalone `WaveformSlider`

If you manage audio playback with another backend (`audioplayers`, `video_player`, WebRTC, or a recorder), you can use `WaveformSlider` directly:

```dart
WaveformSlider(
  value: positionMs,                        // Current position
  max: durationMs,                          // Total duration
  bufferedValue: bufferedMs,                // Optional buffered position
  samples: normalizedAmplitudes,            // List<double> in 0.0..1.0
  isPlaying: isPlaying,                     // Enables smooth playhead interpolation
  playbackSpeed: 1.0,
  waveformStyle: WaveformStyle.ribbon,
  resampleMode: WaveformResampleMode.peak,  // peak | rms | average
  thumbShape: ThumbShape.verticalBar,       // circle | verticalBar | roundedBar | none
  height: 44,
  barWidth: 2.6,
  barSpacing: 2.4,
  barRadius: 2.0,
  minBarHeight: 3.0,
  showTooltip: true,
  tooltipFormatter: (ms) => WaveDurationText.format(
    Duration(milliseconds: ms.round()),
  ),
  onChangeStart: () => pauseWhileScrubbing(),
  onChanged: (ms) => setState(() => positionMs = ms),
  onChangeEnd: (ms) => seekTo(Duration(milliseconds: ms.round())),
  onTogglePlayPause: togglePlayPause,       // Invoked by Space key when focused
)
```

---

## Vinyl Player (`WaveformPlayerLayout.vinyl`)

`WaveformPlayerLayout.vinyl` combines a rotating vinyl disc (`WaveVinylDisc`), optional tonearm tracking `progress` (`0.0..1.0`), a synced waveform scrubber, and transport controls. Spin-up acceleration and coast-down inertia scale with `playbackSpeed`.

<table>
  <tr>
    <td align="center" width="50%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/vinyl_deck.png" width="320" alt="Vinyl Turntable Deck" /><br />
      <sub><code>VinylLayoutStyle.turntable</code> — Full deck with tonearm, waveform, and controls</sub>
    </td>
    <td align="center" width="50%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/vinyl_responsive.png" width="320" alt="Responsive Vinyl Form Factors" /><br />
      <sub><code>square</code> (2-column grid), <code>horizontal</code> banner, and <code>miniBar</code></sub>
    </td>
  </tr>
</table>

### Form Factor Examples

```dart
// 1. Full vertical turntable deck
WaveformPlayer.asset(
  'assets/audio/nocturne.mp3',
  layout: WaveformPlayerLayout.vinyl,
  vinylStyle: VinylDiscStyle.amberGold,
  vinylLayoutStyle: VinylLayoutStyle.turntable,
  waveformStyle: WaveformStyle.dnaHelix,
  title: 'Nocturne in Velvet',
  subtitle: 'Amber Gold',
  showSpeedButton: true,
  showLoopButton: true,
)

// 2. Responsive 2-column square grid
Row(
  children: [
    Expanded(
      child: WaveformPlayer.asset(
        'assets/audio/track_a.mp3',
        layout: WaveformPlayerLayout.vinyl,
        vinylLayoutStyle: VinylLayoutStyle.square,
        vinylStyle: VinylDiscStyle.emeraldSmoke,
        waveformStyle: WaveformStyle.ribbon,
        title: 'Track A',
        subtitle: 'Emerald',
      ),
    ),
    const SizedBox(width: 12),
    Expanded(
      child: WaveformPlayer.asset(
        'assets/audio/track_b.mp3',
        layout: WaveformPlayerLayout.vinyl,
        vinylLayoutStyle: VinylLayoutStyle.square,
        vinylStyle: VinylDiscStyle.rosePearl,
        waveformStyle: WaveformStyle.constellation,
        title: 'Track B',
        subtitle: 'Rose Pearl',
      ),
    ),
  ],
)

// 3. Horizontal banner (disc on left, waveform and controls on right)
WaveformPlayer.asset(
  'assets/audio/nocturne.mp3',
  layout: WaveformPlayerLayout.vinyl,
  vinylLayoutStyle: VinylLayoutStyle.horizontal,
  vinylStyle: VinylDiscStyle.holographic,
  waveformStyle: WaveformStyle.oscilloscope,
  title: 'Nocturne in Velvet',
  subtitle: 'Holographic',
)

// 4. Compact bottom mini bar
WaveformPlayer.asset(
  'assets/audio/nocturne.mp3',
  layout: WaveformPlayerLayout.vinyl,
  vinylLayoutStyle: VinylLayoutStyle.miniBar,
  vinylStyle: VinylDiscStyle.liquidGlass,
  waveformStyle: WaveformStyle.bars,
  title: 'Now Playing',
)
```

| `VinylDiscStyle` | Description | `VinylLayoutStyle` | Use Case |
| :--- | :--- | :--- | :--- |
| `classicBlack` | Black vinyl with red center label | `turntable` | Full vertical deck with tonearm and transport controls |
| `amberGold` | Translucent amber-gold disc with brass accents | `square` | 1:1 tiles and multi-column grids (`140dp`–`380dp`) |
| `liquidGlass` | Frosted translucent grey disc with subtle rim tint | `horizontal` | Wide banner cards (disc left, controls right) |
| `emeraldSmoke` | Dark translucent green disc with cream label | `miniBar` | Slim bottom now-playing bar |
| `rosePearl` | Marbled rose-pink disc with rose-gold accents | | |
| `holographic` | Dark disc with multi-color spectral groove sheen | | |

### Standalone `WaveVinylDisc`

```dart
WaveVinylDisc(
  isPlaying: isPlaying,
  progress: progress,                  // 0.0..1.0 (controls tonearm angle)
  playbackSpeed: 1.0,
  size: 220,                           // Optional; fits parent constraints when null
  style: VinylDiscStyle.classicBlack,
  showTonearm: true,
  labelTitle: 'NOCTURNE',
  labelSubtitle: '33⅓ RPM',
  centerArtwork: Image.asset('assets/cover.jpg', fit: BoxFit.cover),
  onTap: togglePlayPause,
)
```

---

## Player Layouts & Custom `builder`

<table>
  <tr>
    <td align="center" width="50%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/players_studio.png" width="320" alt="Card and Studio Layouts" /><br />
      <sub><code>WaveformPlayerLayout.card</code> and <code>WaveformPlayerLayout.studio</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/voice_messages.png" width="320" alt="Chat Bubble Layout" /><br />
      <sub><code>WaveformPlayerLayout.chatBubble</code> (incoming &amp; outgoing)</sub>
    </td>
  </tr>
</table>

### Card & Studio

```dart
WaveformPlayer.url(
  'https://example.com/track.mp3',
  layout: WaveformPlayerLayout.card,          // or WaveformPlayerLayout.studio
  title: 'Midnight Synth Session',
  subtitle: 'Track 01',
  waveformStyle: WaveformStyle.gradientWave,
  showSkipButtons: true,
  skipDuration: const Duration(seconds: 10),
  showSpeedButton: true,
  showLoopButton: true,
)
```

### Chat Voice Bubbles

```dart
// Incoming bubble
WaveformPlayer.asset(
  'assets/audio/voice_in.mp3',
  layout: WaveformPlayerLayout.chatBubble,
  isOutgoing: false,
  waveformStyle: WaveformStyle.bars,
  showSpeedButton: true,
)

// Outgoing bubble with scoped primary color
WavePlayerThemeScope(
  theme: WavePlayerTheme.dark(primaryColor: const Color(0xFF0A84FF)),
  child: WaveformPlayer.asset(
    'assets/audio/voice_out.mp3',
    layout: WaveformPlayerLayout.chatBubble,
    isOutgoing: true,
    waveformStyle: WaveformStyle.bars,
    showSpeedButton: true,
  ),
)
```

### Custom Layout (`builder`)

Use `builder` to compose your own widget tree from `WaveformPlayerController` and `WavePlayerState`:

```dart
WaveformPlayer.controller(
  controller,
  builder: (context, ctrl, state) {
    return Row(
      children: [
        WavePlayButton(
          isPlaying: state.isPlaying,
          isLoading: state.isLoading,
          onPressed: ctrl.togglePlayPause,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: WaveformSlider(
            value: state.position.inMilliseconds.toDouble(),
            max: state.duration.inMilliseconds.toDouble(),
            bufferedValue: state.bufferedPosition.inMilliseconds.toDouble(),
            samples: state.waveform,
            isPlaying: state.isPlaying,
            waveformStyle: WaveformStyle.ribbon,
            onChangeStart: ctrl.beginScrub,
            onChanged: (ms) => ctrl.updateScrub(Duration(milliseconds: ms.round())),
            onChangeEnd: (ms) => ctrl.endScrub(Duration(milliseconds: ms.round())),
          ),
        ),
        const SizedBox(width: 10),
        WaveDurationText(
          position: state.position,
          duration: state.duration,
          mode: WaveDurationDisplayMode.elapsedAndTotal,
        ),
        const SizedBox(width: 6),
        WaveSpeedButton(
          speed: state.speed,
          onSpeedChanged: ctrl.setSpeed,
        ),
      ],
    );
  },
)
```

---

## Controller & Playback Coordination

`WaveformPlayerController` implements `ChangeNotifier` and `ValueListenable<WavePlayerState>`. Generation counters prevent stale `load()` results from overwriting newer sources, and a reference-counted seek lock prevents engine position ticks from fighting rapid seeks.

```dart
final controller = WaveformPlayerController(
  initialSource: const WaveAudioSource.url('https://example.com/track.mp3'),
  exclusivePlayback: true,                 // Pauses other players in the same group
  playbackGroup: 'feed',
  initialSpeed: 1.0,
  initialVolume: 1.0,
  initialLoopMode: WaveLoopMode.off,
  onCompleted: () => debugPrint('Playback completed'),
  stallTimeout: const Duration(seconds: 20), // Reports an error when no audio arrives for this long
  onError: (msg) => debugPrint('Playback error: $msg'),
);

// Playback controls
await controller.play();
await controller.pause();
await controller.togglePlayPause();
await controller.stop();
await controller.seek(const Duration(seconds: 30));
await controller.seekBy(const Duration(seconds: 10));
await controller.seekToPercentage(0.5);
await controller.setSpeed(1.5);
await controller.setVolume(0.8);
await controller.setLoopMode(WaveLoopMode.one);
await controller.retry();

// Load a new source into the same controller
await controller.load(const WaveAudioSource.asset('assets/audio/next.mp3'));

// Pause all coordinated players globally
await WaveAudioCoordinator.instance.pauseAll();

// Listen to state changes
ValueListenableBuilder<WavePlayerState>(
  valueListenable: controller,
  builder: (context, state, _) {
    return Text('${(state.progress * 100).round()}% • ${state.status.name}');
  },
);

// Dispose when no longer needed
controller.dispose();
```

### `WavePlayerState` Properties

| Property | Type | Description |
| :--- | :--- | :--- |
| `status` | `WavePlaybackStatus` | `idle`, `loading`, `ready`, `playing`, `paused`, `buffering`, `completed`, `error` |
| `position` / `duration` | `Duration` | Current playback position and total track duration |
| `bufferedPosition` | `Duration` | Furthest buffered position for streaming sources |
| `progress` / `bufferedProgress` | `double` | Normalized `0.0..1.0` ratios (`remaining` getter also available) |
| `speed` / `volume` | `double` | Playback speed (`0.25–4.0`) and volume (`0.0–1.0`) |
| `loopMode` | `WaveLoopMode` | `off`, `one` |
| `waveform` | `List<double>` | Normalized amplitudes (`0.0..1.0`) |
| `isExtractingWaveform` | `bool` | `true` while waveform extraction is running |
| `errorMessage` | `String?` | Error message when `hasError` is `true` |

---

## Theming

`WavePlayerTheme` extends `ThemeExtension<WavePlayerTheme>`. Theme lookup order:
1. Explicit widget parameter (e.g., `activeColor`)
2. Nearest `WavePlayerThemeScope` ancestor
3. `Theme.of(context).extension<WavePlayerTheme>()`
4. `WavePlayerTheme.fromColorScheme(Theme.of(context).colorScheme)`

```dart
MaterialApp(
  themeMode: ThemeMode.dark,
  theme: ThemeData.light().copyWith(
    extensions: [WavePlayerTheme.light(primaryColor: const Color(0xFFFA2D48))],
  ),
  darkTheme: ThemeData.dark().copyWith(
    extensions: [WavePlayerTheme.dark(primaryColor: const Color(0xFFFF375F))],
  ),
);

// Subtree override
WavePlayerThemeScope(
  theme: WavePlayerTheme.dark(primaryColor: const Color(0xFF38BDF8)).copyWith(
    borderRadius: 20,
    surfaceColor: const Color(0xE6141824),
  ),
  child: WaveformPlayer.asset('assets/audio/clip.mp3'),
);
```

<details>
<summary><strong>All 18 <code>WavePlayerTheme</code> tokens</strong></summary>

`activeWaveformColor`, `inactiveWaveformColor`, `bufferedWaveformColor`, `thumbColor`, `thumbCenterColor`, `playButtonColor`, `playButtonIconColor`, `glowColor`, `backgroundColor`, `surfaceColor`, `borderColor`, `textColor`, `secondaryTextColor`, `errorColor`, `tooltipBackgroundColor`, `tooltipTextColor`, `borderRadius`, `durationTextStyle`.

</details>

---

## Waveform Extraction & Custom Backends

`CompositeWaveformExtractor` resolves amplitude data in the following order (coalescing concurrent requests for the same source):

1. **Precomputed peaks (`source.waveform`)** — Used directly without decoding.
2. **LRU cache & resampler (`WaveformCache`, `WaveformResampler`)** — Reuses cached peaks and resamples in `O(N)` (`peak`, `rms`, or `average`).
3. **Custom `WaveformExtractor`** — Your own decoder, when provided.
4. **WAV PCM parser (`WavPcmParser`)** — Pure-Dart RIFF/WAVE parser (`8/16/24/32-bit PCM` and `32-bit IEEE Float`) running in an isolate via `compute()`.
5. **Web Audio API (`WebAudioWaveformExtractor`)** — Decodes MP3/AAC/OGG/WAV via `decodeAudioData` on Flutter Web.
6. **MP3 and AAC parser (`CompressedAudioParser`)** — Pure-Dart reader for MP3 (MPEG-1/2/2.5) and AAC-LC/HE-AAC (`.aac`, `.m4a`, `.mp4`) on Android, iOS, macOS, Windows and Linux. It measures loudness directly from the compressed spectrum in an isolate, so an hour of audio takes a fraction of a second.
7. **Deterministic fallback (`DeterministicWaveformExtractor`)** — Repeatable *generated* amplitudes that do not reflect the audio. Used for formats without a built-in reader (such as OGG, Opus and FLAC on mobile and desktop) and when the audio cannot be read.

> **Long lists:** at most three downloads and three local files are decoded at a time, newest first.

> **Data usage:** for remote URLs the waveform needs its own download of the file (up to 20 MB by default) in addition to playback. Pass precomputed peaks to avoid it, or turn it off for MP3 and AAC:
>
> ```dart
> CompositeWaveformExtractor(
>   compressedExtractor: CompressedWaveformExtractor(maxDownloadBytes: 0),
> )
> ```

### Custom `WaveformExtractor`

To support other formats or use your own peaks (e.g., via FFmpeg or a backend peak API):

```dart
class NativePeakExtractor implements WaveformExtractor {
  @override
  Future<List<double>?> extract(
    WaveAudioSource source, {
    int targetSamples = CompositeWaveformExtractor.defaultSampleCount,
  }) async {
    // Return normalized 0.0..1.0 values, or null to fall back.
    return null;
  }
}

final controller = WaveformPlayerController(
  initialSource: const WaveAudioSource.url('https://example.com/song.mp3'),
  extractor: CompositeWaveformExtractor(
    customExtractor: NativePeakExtractor(),
  ),
);
```

### Custom `WaveAudioEngine`

To support Windows/Linux or mock audio in tests, implement `WaveAudioEngine` (`load`, `play`, `pause`, `stop`, `seek`, `setSpeed`, `setVolume`, `setLoopMode`, `positionStream`, `bufferedPositionStream`, `durationStream`, `statusStream`, `dispose`) and pass it to `WaveformPlayerController(engine: ...)` or `WaveformPlayer(engine: ...)`.

---

## Accessibility & Input

| Input / Feature | Behavior |
| :--- | :--- |
| `Space` | Toggles play/pause when `WaveformSlider` is focused |
| `←` / `→` | Steps backward/forward by `keyboardStepFraction` (default `5%`) |
| `Home` / `End` | Seeks to `0%` or `100%` |
| Mouse hover / drag | Shows a floating timestamp tooltip at the pointer position |
| Screen readers (`Semantics`) | Announces `semanticLabel`, percentage progress, and supports increment/decrement actions |
| RTL (`TextDirection.rtl`) | Mirrors waveform direction and pointer hit-testing |
| `ListView` scrolling | Horizontal drag gestures do not block vertical list scrolling |

---

## API Reference

<details>
<summary><strong><code>WaveformPlayer</code> parameters</strong></summary>

| Parameter | Default | Description |
| :--- | :--- | :--- |
| `layout` | `WaveformPlayerLayout.compact` | `compact`, `card`, `studio`, `chatBubble`, `vinyl` |
| `waveformStyle` | `WaveformStyle.bars` | Waveform renderer style (`WaveformStyle`) |
| `vinylStyle` | `VinylDiscStyle.classicBlack` | Disc style when `layout == WaveformPlayerLayout.vinyl` |
| `vinylLayoutStyle` | `VinylLayoutStyle.turntable` | `turntable`, `square`, `horizontal`, `miniBar` |
| `showTonearm` | `true` | Shows tonearm on vinyl turntable |
| `title` / `subtitle` / `leading` | `null` | Track metadata and optional leading widget |
| `isOutgoing` | `false` | Right-aligned styling for `chatBubble` |
| `activeColor` / `activeGradientColors` | Theme | Solid color or multi-stop gradient for played portion |
| `thumbShape` / `thumbSize` | `verticalBar` / `12.0` | `circle`, `verticalBar`, `roundedBar`, `none` |
| `waveformHeight` | `38.0` | Height of the waveform area |
| `showSkipButtons` / `skipDuration` | Auto / `10s` | Skip backward/forward buttons |
| `showSpeedButton` / `speedOptions` | `false` / `[1, 1.25, 1.5, 2]` | Playback speed toggle button |
| `showLoopButton` | `false` | Repeat-one toggle button |
| `showGlow` | `true` | Concentric glow rings on `WavePlayButton` while playing |
| `enableLiveBreathing` | `true` | Subtle amplitude animation while playing |
| `exclusivePlayback` / `playbackGroup` | `true` / `'default'` | `WaveAudioCoordinator` focus group |
| `builder` | `null` | Custom builder `(context, controller, state)` |

</details>

---

## Requirements & License

- **Dart:** `>= 3.6.0 < 4.0.0` • **Flutter:** `>= 3.27.0`
- **Dependencies:** [`just_audio`](https://pub.dev/packages/just_audio), [`http`](https://pub.dev/packages/http), [`web`](https://pub.dev/packages/web)
- **License:** MIT — see [LICENSE](LICENSE).
