<div align="center">

# Wave Player

**A 120fps Flutter audio waveform & collector vinyl player package** — engineered with a **256-level analytical GPU anti-aliasing renderer**, **16 individual handcrafted waveforms**, **6 photorealistic vinyl pressings across 4 responsive form factors**, real WAV/Web Audio peak extraction, reactive `ChangeNotifier` / `ValueListenable` state, and Material `ThemeExtension` theming.

[![pub package](https://img.shields.io/pub/v/wave_player.svg)](https://pub.dev/packages/wave_player)
[![Dart SDK](https://img.shields.io/badge/dart%20sdk-%3E%3D3.6.0%20%3C4.0.0-blue)](https://pub.dev/packages/wave_player)
[![Flutter](https://img.shields.io/badge/flutter-%3E%3D3.27.0-blue)](https://flutter.dev/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

<br />

<table>
  <tr>
    <td align="center" width="48%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/demo_vinyl.gif" width="290" alt="Collector Vinyl Studio Live Demo" /><br />
      <strong>Collector Vinyl Turntable</strong><br />
      <sub>33⅓ RPM inertia • Articulated S-tonearm • 6 pressings • 4 responsive layouts</sub>
    </td>
    <td align="center" width="52%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/ribbon.gif" width="320" alt="Liquid Ribbon Waveform" /><br />
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/dna_helix.gif" width="320" alt="Harmonic Helix Waveform" /><br />
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/peak_hold.gif" width="320" alt="Studio Peak Waveform" /><br />
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/constellation.gif" width="320" alt="Starlight Constellation Waveform" /><br />
      <strong>16 Analytical-AA Waveforms</strong><br />
      <sub>256-level SDF circles &amp; GPU vertex-alpha curves • Zero jaggedness on Impeller</sub>
    </td>
  </tr>
</table>

</div>

---

## Table of Contents

- [Why Wave Player?](#why-wave-player)
- [Installation & Platform Setup](#installation--platform-setup)
- [Quick Start (All 5 Constructors)](#quick-start-all-5-constructors)
- [16 Waveform Styles — Live Previews & Usage](#16-waveform-styles--live-previews--usage)
  - [Standalone `WaveformSlider` & Customization](#standalone-waveformslider--customization)
- [Collector Vinyl Turntable (`6 Pressings × 4 Form Factors`)](#collector-vinyl-turntable-6-pressings--4-form-factors)
  - [Standalone `WaveVinylDisc`](#standalone-wavevinyldisc)
- [Built-in Player Layouts & Custom `builder`](#built-in-player-layouts--custom-builder)
- [Reactive Controller & Multi-Player Coordination](#reactive-controller--multi-player-coordination)
- [Theming (`WavePlayerTheme` & `WavePlayerThemeScope`)](#theming-waveplayertheme--waveplayerthemescope)
- [Waveform Extraction Pipeline, Caching & Custom Backends](#waveform-extraction-pipeline-caching--custom-backends)
- [Accessibility, Keyboard Shortcuts & Desktop/Web UX](#accessibility-keyboard-shortcuts--desktopweb-ux)
- [API Reference](#api-reference)
- [Requirements & License](#requirements--license)

---

## Why Wave Player?

| Problem in Standard Flutter Audio UIs | How `wave_player` Solves It |
| :--- | :--- |
| **Jagged dots & stair-stepped curves on Impeller Vulkan/Metal** | Uses a 128×128 analytical SDF circle/ring atlas (`Canvas.drawAtlas`) + GPU vertex-alpha curves (`Canvas.drawVertices`) + physical pixel-grid snapping (`devicePixelRatio`) for true 256-level anti-aliasing. |
| **Stuttering `Timer.periodic` UI updates & widget rebuilds** | `WaveformPlayerController` streams state via `ValueListenable<WavePlayerState>` with zero polling; `WaveformSlider` interpolates playhead & organic breathing directly on the GPU `CustomPainter` layer at 60–120fps. |
| **Multiple players talking over each other in a `ListView`** | `WaveAudioCoordinator` enforces automatic exclusive playback per `playbackGroup`—tapping Play on one card pauses all peers cleanly. |
| **Random fake bars instead of real audio peaks** | 5-tier extraction pipeline: precomputed `waveform` peaks → LRU `WaveformCache` + `WaveformResampler` → Isolate RIFF/WAVE PCM parser (`8/16/24/32-bit PCM` & `32-bit Float`) → Web Audio API → pluggable `WaveformExtractor`. |
| **Hardcoded non-responsive vinyl/player cards** | 5 built-in layouts (`compact`, `card`, `studio`, `chatBubble`, `vinyl`) + 4 responsive `VinylLayoutStyle`s (`turntable`, `square`, `horizontal`, `miniBar`) that adapt to any parent constraint without overflow. |

---

## Installation & Platform Setup

Add `wave_player` to your `pubspec.yaml`:

```yaml
dependencies:
  wave_player: ^1.0.0
```

```bash
flutter pub get
```

### Platform Notes

- **Android / iOS / macOS / Web:** Works out of the box via [`just_audio`](https://pub.dev/packages/just_audio).
  - **iOS / macOS:** For `http://` URLs (non-HTTPS), configure `NSAppTransportSecurity` in `Info.plist`.
  - **Android:** Ensure `<uses-permission android:name="android.permission.INTERNET"/>` is declared in `AndroidManifest.xml` for remote URLs.
  - **Flutter Web:** Real waveform extraction via Web Audio API (`AudioContext.decodeAudioData`) requires CORS headers (`Access-Control-Allow-Origin`) on remote audio hosts; otherwise `wave_player` falls back seamlessly to deterministic peaks.
- **Windows / Linux:** Supply any `WaveAudioEngine` implementation (e.g., wrapping `just_audio_media_kit` or `audioplayers`) via `WaveformPlayer(engine: ...)` or `WaveformPlayerController(engine: ...)`.

---

## Quick Start (All 5 Constructors)

```dart
import 'package:wave_player/wave_player.dart';

// 1. Remote HTTP/HTTPS URL (supports auth headers & instant precomputed peaks)
WaveformPlayer.url(
  'https://example.com/episode-42.mp3',
  headers: const {'Authorization': 'Bearer <token>'},
  waveform: const [0.18, 0.45, 0.88, 0.62, 0.34, 0.76, 0.50],
  layout: WaveformPlayerLayout.card,
  title: 'Episode 42 — Designing 120Hz Audio UIs',
  subtitle: 'Podcast • 18:24',
  showSpeedButton: true,
)

// 2. Bundled Flutter asset
WaveformPlayer.asset(
  'assets/audio/nocturne.mp3',
  layout: WaveformPlayerLayout.compact,
  waveformStyle: WaveformStyle.gradientWave,
)

// 3. Local device file (voice recording, downloaded WAV/MP3)
WaveformPlayer.file(
  '/path/to/recording.wav',
  layout: WaveformPlayerLayout.chatBubble,
  isOutgoing: true,
)

// 4. In-memory audio bytes (zero-copy Uint8List.sublistView range streaming)
WaveformPlayer.bytes(
  wavBytes,
  mimeType: 'audio/wav',
  waveformStyle: WaveformStyle.peakHold,
)

// 5. Externally managed reactive controller (shared state / custom UI)
WaveformPlayer.controller(
  myController,
  layout: WaveformPlayerLayout.studio,
  waveformStyle: WaveformStyle.dnaHelix,
)
```

---

## 16 Waveform Styles — Live Previews & Usage

Every style below is rendered live by `WaveformPainter` + `AnalyticalCircleAtlas`, supports custom `activeColor` or multi-stop `activeGradientColors`, and adapts automatically to any width and `devicePixelRatio`.

<table>
  <tr>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/ribbon.gif" width="100%" alt="WaveformStyle.ribbon" /><br />
      <strong>1. Liquid Ribbon</strong> — <code>WaveformStyle.ribbon</code><br />
      <sub>Symmetric monotone-cubic acoustic envelope with translucent layered fill and twin specular contours.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.ribbon,
  thumbShape: ThumbShape.none,
  activeGradientColors: const [
    Color(0xFF38BDF8), Color(0xFF818CF8), Color(0xFFEC4899),
  ],
)</code></pre>
    </td>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/dna_helix.gif" width="100%" alt="WaveformStyle.dnaHelix" /><br />
      <strong>2. Harmonic Helix</strong> — <code>WaveformStyle.dnaHelix</code><br />
      <sub>Braided bi-phase double helix with vertical acoustic phase rungs and 256-level SDF pearl nodes.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.dnaHelix,
  thumbShape: ThumbShape.none,
  activeGradientColors: const [
    Color(0xFF06B6D4), Color(0xFF818CF8), Color(0xFFF472B6),
  ],
)</code></pre>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/peak_hold.gif" width="100%" alt="WaveformStyle.peakHold" /><br />
      <strong>3. Studio Peak</strong> — <code>WaveformStyle.peakHold</code><br />
      <sub>Mastering equalizer columns topped with suspended floating peak-hold micro-caps.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.peakHold,
  thumbShape: ThumbShape.none,
  activeGradientColors: const [
    Color(0xFF10B981), Color(0xFFF59E0B), Color(0xFFEF4444),
  ],
)</code></pre>
    </td>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/constellation.gif" width="100%" alt="WaveformStyle.constellation" /><br />
      <strong>4. Starlight</strong> — <code>WaveformStyle.constellation</code><br />
      <sub>Connected luminous cubic spline with dual-layer concentric SDF starlight nodes &amp; drop filaments.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.constellation,
  thumbShape: ThumbShape.none,
  activeGradientColors: const [
    Color(0xFF38BDF8), Color(0xFFA855F7), Color(0xFFF472B6),
  ],
)</code></pre>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/pulse_line.gif" width="100%" alt="WaveformStyle.pulseLine" /><br />
      <strong>5. Acoustic ECG</strong> — <code>WaveformStyle.pulseLine</code><br />
      <sub>Bipolar oscillographic impulse trace across a studio axis with SDF round joins &amp; crest rings.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.pulseLine,
  thumbShape: ThumbShape.none,
  activeGradientColors: const [
    Color(0xFF34D399), Color(0xFF06B6D4), Color(0xFF3B82F6),
  ],
)</code></pre>
    </td>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/stepped.gif" width="100%" alt="WaveformStyle.stepped" /><br />
      <strong>6. Digital Staircase</strong> — <code>WaveformStyle.stepped</code><br />
      <sub>Architectural orthogonal stepped contour inspired by modular synthesizers and DAW metering.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.stepped,
  thumbShape: ThumbShape.none,
  activeGradientColors: const [
    Color(0xFFFB923C), Color(0xFFF43F5E), Color(0xFFEC4899),
  ],
)</code></pre>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/gradient_wave.gif" width="100%" alt="WaveformStyle.gradientWave" /><br />
      <strong>7. Iridescent</strong> — <code>WaveformStyle.gradientWave</code><br />
      <sub>Centered slender capsules rendered with a smooth multi-stop spectral gradient shader.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.gradientWave,
  activeGradientColors: const [
    Color(0xFF38BDF8), Color(0xFF818CF8),
    Color(0xFFF472B6), Color(0xFFFB923C),
  ],
)</code></pre>
    </td>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/oscilloscope.gif" width="100%" alt="WaveformStyle.oscilloscope" /><br />
      <strong>8. Siri Wave</strong> — <code>WaveformStyle.oscilloscope</code><br />
      <sub>Multi-strand interwoven harmonic silk ribbons with continuous infinite phase motion.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.oscilloscope,
  thumbShape: ThumbShape.none,
  activeGradientColors: const [
    Color(0xFF38BDF8), Color(0xFF818CF8), Color(0xFFF472B6),
  ],
)</code></pre>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/smooth_line.gif" width="100%" alt="WaveformStyle.smoothLine" /><br />
      <strong>9. Aurora</strong> — <code>WaveformStyle.smoothLine</code><br />
      <sub>Layered translucent Liquid Glass area curve with an analytical anti-aliased contour stroke.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.smoothLine,
  thumbShape: ThumbShape.none,
  activeGradientColors: const [
    Color(0xFFFA2D48), Color(0xFFF472B6), Color(0xFFFB923C),
  ],
)</code></pre>
    </td>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/mirrored.gif" width="100%" alt="WaveformStyle.mirrored" /><br />
      <strong>10. Mirrored</strong> — <code>WaveformStyle.mirrored</code><br />
      <sub>SoundCloud-style asymmetric bars above a crisp hairline axis with subtle glass reflection below.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.mirrored,
  activeGradientColors: const [
    Color(0xFF0EA5E9), Color(0xFF6366F1),
  ],
)</code></pre>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/needle.gif" width="100%" alt="WaveformStyle.needle" /><br />
      <strong>11. Silk Needle</strong> — <code>WaveformStyle.needle</code><br />
      <sub>High-density optical-fiber vertical filaments balanced across a 1px center reference line.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.needle,
  activeGradientColors: const [
    Color(0xFFF43F5E), Color(0xFFEC4899), Color(0xFFA855F7),
  ],
)</code></pre>
    </td>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/dot_matrix.gif" width="100%" alt="WaveformStyle.dotMatrix" /><br />
      <strong>12. Liquid Pearl</strong> — <code>WaveformStyle.dotMatrix</code><br />
      <sub>Radial halftone droplet matrix rendered in a single batched 256-level SDF <code>drawAtlas</code> pass.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.dotMatrix,
  activeGradientColors: const [
    Color(0xFF6366F1), Color(0xFFA855F7), Color(0xFFEC4899),
  ],
)</code></pre>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/segmented.gif" width="100%" alt="WaveformStyle.segmented" /><br />
      <strong>13. Glass VU</strong> — <code>WaveformStyle.segmented</code><br />
      <sub>Classic studio micro-LED VU meter columns snapped cleanly to physical pixel rows.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.segmented,
  activeGradientColors: const [
    Color(0xFFFF2D55), Color(0xFFFF5E3A), Color(0xFFFF9500),
  ],
)</code></pre>
    </td>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/lollipop.gif" width="100%" alt="WaveformStyle.lollipop" /><br />
      <strong>14. Glass Pins</strong> — <code>WaveformStyle.lollipop</code><br />
      <sub>Slender vertical stems capped with crisp analytical SDF pearl nodes.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.lollipop,
  activeGradientColors: const [
    Color(0xFF06B6D4), Color(0xFF14B8A6), Color(0xFF3B82F6),
  ],
)</code></pre>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/bars.gif" width="100%" alt="WaveformStyle.bars" /><br />
      <strong>15. Silk Bars</strong> — <code>WaveformStyle.bars</code><br />
      <sub>Centered pixel-aligned rounded capsules—ideal for voice notes, podcasts, and compact pills.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.bars,
  thumbShape: ThumbShape.verticalBar,
  activeColor: const Color(0xFFFA2D48),
)</code></pre>
    </td>
    <td width="50%" valign="top">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/waves/bottom_aligned.gif" width="100%" alt="WaveformStyle.bottomAligned" /><br />
      <strong>16. Horizon EQ</strong> — <code>WaveformStyle.bottomAligned</code><br />
      <sub>Rising equalizer capsules anchored cleanly to a bottom hairline baseline.</sub>
<pre><code class="language-dart">WaveformPlayer.asset(
  'assets/track.mp3',
  waveformStyle: WaveformStyle.bottomAligned,
  activeGradientColors: const [
    Color(0xFF38BDF8), Color(0xFF3B82F6), Color(0xFF6366F1),
  ],
)</code></pre>
    </td>
  </tr>
</table>

### Standalone `WaveformSlider` & Customization

Already have your own audio engine (`audioplayers`, `video_player`, WebRTC, recorder)? Use `WaveformSlider` directly—it handles tap-to-seek, horizontal scrubbing, 120fps playhead interpolation, organic breathing, buffered progress, hover timestamp tooltips, haptics, RTL, and keyboard navigation out of the box:

```dart
WaveformSlider(
  value: positionMs,                        // Current position (e.g. ms)
  max: durationMs,                          // Total duration (e.g. ms)
  bufferedValue: bufferedMs,                // Optional buffered range
  samples: normalizedAmplitudes,            // List<double> in 0.0..1.0
  isPlaying: isPlaying,                     // Enables 120fps motion & breathing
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
  onChangeStart: () => pauseEngineWhileScrubbing(),
  onChanged: (ms) => setState(() => positionMs = ms),
  onChangeEnd: (ms) => seekEngineTo(Duration(milliseconds: ms.round())),
  onTogglePlayPause: togglePlayPause,       // Triggered by Space key when focused
)
```

---

## Collector Vinyl Turntable (`6 Pressings × 4 Form Factors`)

`WaveformPlayerLayout.vinyl` renders a 120fps audiophile turntable featuring:
- **Direct-drive motor physics:** authentic spin-up torque and coast-down inertia synced to `playbackSpeed` (33⅓ RPM cadence).
- **60+ micro-grooves & dual-cone studio reflections:** stationary softbox specular sheen while 4 tonal LP bands and 72 batched SDF stroboscope platter dots rotate smoothly underneath.
- **2-stage articulated S-tonearm:** machined gimbal, counterweight, physical armrest, headshell, and cueing lift/swing/drop tracking playback progress from outer lead-in to inner run-out.
- **4 100% responsive form factors:** adapts cleanly from hero decks down to `140dp` 2-column square tiles, wide banners, and slim mini-player bars.

<table>
  <tr>
    <td align="center" width="50%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/vinyl_deck.png" width="320" alt="Collector Vinyl Deck and Pressing Selector" /><br />
      <sub><strong>Deck &amp; Pressing Selector</strong> — Pair any of 6 pressings with any of 16 waveforms</sub>
    </td>
    <td align="center" width="50%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/vinyl_responsive.png" width="320" alt="Responsive Vinyl Square Banner and Mini Bar" /><br />
      <sub><strong>Responsive Form Factors</strong> — 2-col Square Tiles, Wide Banner &amp; Persistent Mini Bar</sub>
    </td>
  </tr>
</table>

### Usage Across All 4 Form Factors

```dart
// 1. Full Hero Turntable Deck (tonearm + synced waveform + transport bar)
WaveformPlayer.asset(
  'assets/audio/nocturne.mp3',
  layout: WaveformPlayerLayout.vinyl,
  vinylStyle: VinylDiscStyle.amberGold,
  vinylLayoutStyle: VinylLayoutStyle.turntable,
  waveformStyle: WaveformStyle.dnaHelix,
  title: 'Nocturne in Velvet',
  subtitle: 'Amber 24K • Limited Cognac Gold Pressing',
  showSpeedButton: true,
  showLoopButton: true,
)

// 2. Responsive 2-Column Square Grid (auto-scales to any tile width)
Row(
  children: [
    Expanded(
      child: WaveformPlayer.asset(
        'assets/audio/track_a.mp3',
        layout: WaveformPlayerLayout.vinyl,
        vinylLayoutStyle: VinylLayoutStyle.square,
        vinylStyle: VinylDiscStyle.emeraldSmoke,
        waveformStyle: WaveformStyle.ribbon,
        title: 'Emerald Jazz',
        subtitle: '180g Jade',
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
        title: 'Sakura Vinyl',
        subtitle: 'Rose Quartz',
      ),
    ),
  ],
)

// 3. Horizontal Wide Banner (disc left, waveform & controls right)
WaveformPlayer.asset(
  'assets/audio/nocturne.mp3',
  layout: WaveformPlayerLayout.vinyl,
  vinylLayoutStyle: VinylLayoutStyle.horizontal,
  vinylStyle: VinylDiscStyle.holographic,
  waveformStyle: WaveformStyle.oscilloscope,
  title: 'Spatial Prism Edition',
  subtitle: 'Holographic Diffraction Pressing',
)

// 4. Persistent Slim Mini Bar (ideal for bottom Now Playing dock)
WaveformPlayer.asset(
  'assets/audio/nocturne.mp3',
  layout: WaveformPlayerLayout.vinyl,
  vinylLayoutStyle: VinylLayoutStyle.miniBar,
  vinylStyle: VinylDiscStyle.liquidGlass,
  waveformStyle: WaveformStyle.bars,
  title: 'Now Playing — Nocturne',
)
```

| `VinylDiscStyle` | Visual Aesthetic | `VinylLayoutStyle` | Best Used For |
| :--- | :--- | :--- | :--- |
| `classicBlack` | 180g Obsidian black with crimson-gold label | `turntable` | Full vertical turntable deck with tonearm & transport bar |
| `amberGold` | Translucent 24K cognac-gold & brushed brass | `square` | 1:1 album tiles & 2-column grids (`140dp`–`380dp`) |
| `liquidGlass` | Frosted quartz crystal with prism refraction | `horizontal` | Wide rectangular cards & featured banners |
| `emeraldSmoke` | Translucent smoked jade & vintage cream label | `miniBar` | Slim persistent bottom mini-player bar |
| `rosePearl` | Marbled sakura-rose & pearl swirl with rose-gold | | |
| `holographic` | Midnight spatial prism diffraction grooves | | |

### Standalone `WaveVinylDisc`

Use the spinning turntable widget independently inside any custom player UI:

```dart
WaveVinylDisc(
  isPlaying: isPlaying,
  progress: progress,                  // 0.0..1.0 (drives tonearm tracking)
  playbackSpeed: 1.0,                  // Scales RPM smoothly
  size: 220,                           // Optional; auto-fits parent constraints if null
  style: VinylDiscStyle.classicBlack,
  showTonearm: true,
  labelTitle: 'NOCTURNE',
  labelSubtitle: '33⅓ RPM',
  centerArtwork: Image.asset('assets/cover.jpg', fit: BoxFit.cover),
  onTap: togglePlayPause,              // Includes optional mechanical haptic click
)
```

---

## Built-in Player Layouts & Custom `builder`

<table>
  <tr>
    <td align="center" width="50%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/players_studio.png" width="320" alt="Card and Dark Glass Studio Players" /><br />
      <sub><strong>Card &amp; Studio Layouts</strong> — Streaming URL, gradients, skip ±10s, speed &amp; loop</sub>
    </td>
    <td align="center" width="50%">
      <img src="https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/demo/voice_messages.png" width="320" alt="Incoming and Outgoing Chat Voice Bubbles" /><br />
      <sub><strong>Chat Bubble &amp; Compact Layouts</strong> — Incoming/outgoing voice messages via <code>isOutgoing</code></sub>
    </td>
  </tr>
</table>

### 1. Card & Atmospheric Studio

```dart
WaveformPlayer.url(
  'https://example.com/midnight-synth.mp3',
  layout: WaveformPlayerLayout.card,          // or WaveformPlayerLayout.studio
  title: 'Midnight Synth Session',
  subtitle: 'Iridescent • Spectral Bars',
  waveformStyle: WaveformStyle.gradientWave,
  showSkipButtons: true,
  skipDuration: const Duration(seconds: 10),
  showSpeedButton: true,
  showLoopButton: true,
)
```

### 2. Chat Voice Message Bubbles (Incoming & Outgoing)

```dart
// Incoming bubble (left-aligned, frosted glass)
WaveformPlayer.asset(
  'assets/audio/voice_in.mp3',
  layout: WaveformPlayerLayout.chatBubble,
  isOutgoing: false,
  waveformStyle: WaveformStyle.bars,
  showSpeedButton: true,
)

// Outgoing bubble (right-aligned, tinted via WavePlayerThemeScope)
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

### 3. Completely Custom Layout via `builder` & Composable Widgets

Build any bespoke layout while reusing `WaveformPlayerController`, `WavePlayButton`, `WaveformSlider`, `WaveDurationText`, and `WaveSpeedButton`:

```dart
WaveformPlayer.controller(
  controller,
  builder: (context, ctrl, state) {
    return Row(
      children: [
        WavePlayButton(
          isPlaying: state.isPlaying,
          isLoading: state.isLoading || state.isBuffering,
          onPressed: ctrl.togglePlayPause,
          showGlow: true,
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
          onPressed: () => ctrl.cycleSpeed(),
        ),
      ],
    );
  },
)
```

---

## Reactive Controller & Multi-Player Coordination

`WaveformPlayerController` implements both `ChangeNotifier` and `ValueListenable<WavePlayerState>`. It guards against stale async `load()` races and overlapping rapid `seek()` calls automatically.

```dart
final controller = WaveformPlayerController(
  initialSource: const WaveAudioSource.url('https://example.com/track.mp3'),
  exclusivePlayback: true,                 // Auto-pauses other players in the same group
  playbackGroup: 'podcast_feed',
  initialSpeed: 1.0,
  initialVolume: 1.0,
  initialLoopMode: WaveLoopMode.off,
  onCompleted: () => debugPrint('Track finished'),
  onError: (msg) => debugPrint('Playback error: $msg'),
);

// Transport commands
await controller.play();
await controller.pause();
await controller.togglePlayPause();
await controller.stop();
await controller.seek(const Duration(seconds: 30));
await controller.seekBy(const Duration(seconds: 10));
await controller.seekToFraction(0.5);
await controller.setSpeed(1.5);
await controller.cycleSpeed([1.0, 1.25, 1.5, 2.0]);
await controller.setVolume(0.8);
await controller.setLoopMode(WaveLoopMode.one);
await controller.retry();                  // Reloads source after a network error

// Switch track without recreating controller
await controller.load(const WaveAudioSource.asset('assets/audio/next.mp3'));

// Global coordination (e.g. when leaving a screen or opening a call)
await WaveAudioCoordinator.instance.pauseAll();

// Zero-polling reactive UI
ValueListenableBuilder<WavePlayerState>(
  valueListenable: controller,
  builder: (context, state, _) {
    return Text('${(state.progress * 100).round()}% • ${state.status.name}');
  },
);

// Always dispose when you own the controller
controller.dispose();
```

### `WavePlayerState` Snapshot Reference

| Property | Type | Description |
| :--- | :--- | :--- |
| `status` | `WavePlaybackStatus` | `idle`, `loading`, `ready`, `playing`, `paused`, `buffering`, `completed`, `error` |
| `position` / `duration` | `Duration` | Current playback timestamp and total track length |
| `bufferedPosition` | `Duration` | Furthest downloaded position for streaming audio |
| `progress` / `bufferedProgress` | `double` | Clamped `0.0..1.0` ratios (`remaining` getter also provided) |
| `speed` / `volume` | `double` | Playback speed (`0.25–4.0`) and volume (`0.0–1.0`) |
| `loopMode` | `WaveLoopMode` | `off`, `one` |
| `waveform` | `List<double>` | Normalized amplitudes (`0.0..1.0`) |
| `isExtractingWaveform` | `bool` | `true` while waveform extraction is running in background |
| `errorMessage` | `String?` | Human-readable error message when `hasError` is `true` |

---

## Theming (`WavePlayerTheme` & `WavePlayerThemeScope`)

`WavePlayerTheme` is a native Flutter `ThemeExtension` with built-in dark, light, and `ColorScheme`-derived presets. Resolution order:
1. Explicit widget parameter (e.g. `activeColor: ...`)
2. Nearest `WavePlayerThemeScope` ancestor
3. `Theme.of(context).extension<WavePlayerTheme>()`
4. Automatic `WavePlayerTheme.fromColorScheme(Theme.of(context).colorScheme)`

```dart
// App-wide Dark & Light Liquid Glass themes
MaterialApp(
  themeMode: ThemeMode.dark,
  theme: ThemeData.light().copyWith(
    extensions: [WavePlayerTheme.light(primaryColor: const Color(0xFFFA2D48))],
  ),
  darkTheme: ThemeData.dark().copyWith(
    extensions: [WavePlayerTheme.dark(primaryColor: const Color(0xFFFF375F))],
  ),
);

// Subtree override for a specific card or chat bubble
WavePlayerThemeScope(
  theme: WavePlayerTheme.dark(primaryColor: const Color(0xFF38BDF8)).copyWith(
    borderRadius: 20,
    surfaceColor: const Color(0xE6141824),
  ),
  child: WaveformPlayer.asset('assets/audio/clip.mp3'),
);
```

<details>
<summary><strong>All 18 <code>WavePlayerTheme</code> visual tokens</strong></summary>

`activeWaveformColor`, `inactiveWaveformColor`, `bufferedWaveformColor`, `thumbColor`, `thumbCenterColor`, `playButtonColor`, `playButtonIconColor`, `glowColor`, `backgroundColor`, `surfaceColor`, `borderColor`, `textColor`, `secondaryTextColor`, `errorColor`, `tooltipBackgroundColor`, `tooltipTextColor`, `borderRadius`, `durationTextStyle`.

</details>

---

## Waveform Extraction Pipeline, Caching & Custom Backends

`CompositeWaveformExtractor` automatically resolves amplitudes through a 5-tier pipeline with concurrent in-flight request coalescing (so identical URLs/assets mounted simultaneously only extract once):

1. **Precomputed peaks (`source.precomputedWaveform`)** — Instant, zero decoding cost.
2. **LRU `WaveformCache` + `O(N)` `WaveformResampler`** — Reuses cached peaks across rebuilds and resizes cleanly to any bar count (`peak`, `rms`, `average`).
3. **Pure-Dart Isolate RIFF/WAVE PCM Parser (`WavPcmParser`)** — Parses `8/16/24/32-bit PCM` and `32-bit IEEE Float` WAV files off the UI thread.
4. **Web Audio API (`WebAudioWaveformExtractor`)** — Decodes MP3/AAC/OGG/WAV natively via `AudioContext.decodeAudioData` on Flutter Web.
5. **Custom `WaveformExtractor` → Deterministic Fallback (`DeterministicWaveformExtractor`)** — Falls back cleanly to repeatable musical contours if native decoding isn't supplied.

### Plug in a Native MP3/M4A Peak Extractor (e.g. `just_waveform`, FFmpeg, or Backend API)

```dart
class NativePeakExtractor implements WaveformExtractor {
  @override
  Future<List<double>?> extract(
    WaveAudioSource source, {
    int targetSamples = CompositeWaveformExtractor.defaultSampleCount,
  }) async {
    // Decode peaks using just_waveform, FFmpeg, or fetch precomputed peaks
    // from your backend, then return normalized 0.0..1.0 values (or null to fallback).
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

### Plug in a Custom `WaveAudioEngine` (Windows / Linux / Unit Tests)

Implement `WaveAudioEngine` (`load`, `play`, `pause`, `stop`, `seek`, `setSpeed`, `setVolume`, `setLoopMode`, `positionStream`, `bufferedPositionStream`, `durationStream`, `statusStream`, `dispose`) and pass it to `WaveformPlayerController(engine: myEngine)` or `WaveformPlayer(engine: myEngine)`.

---

## Accessibility, Keyboard Shortcuts & Desktop/Web UX

| Feature | Behavior |
| :--- | :--- |
| **Keyboard (`Space`)** | Toggles play/pause when `WaveformSlider` is focused |
| **Keyboard (`←` / `→`)** | Steps backward/forward by `keyboardStepFraction` (default `5%`) |
| **Keyboard (`Home` / `End`)** | Jumps immediately to `0%` or `100%` |
| **Mouse Hover & Scrub Tooltip** | Displays a crisp floating timestamp pill tracking pointer hover or drag |
| **Screen Readers (`Semantics`)** | Announces `semanticLabel`, current percentage, and supports VoiceOver/TalkBack swipe increments |
| **RTL (`TextDirection.rtl`)** | Automatically mirrors waveform progress direction and drag coordinates |
| **`ListView` Safe Scrubbing** | Claims horizontal drag gestures cleanly without hijacking vertical scroll |

---

## API Reference

<details>
<summary><strong><code>WaveformPlayer</code> key parameters</strong></summary>

| Parameter | Default | Description |
| :--- | :--- | :--- |
| `layout` | `WaveformPlayerLayout.compact` | `compact`, `card`, `studio`, `chatBubble`, `vinyl` |
| `waveformStyle` | `WaveformStyle.bars` | Any of the 16 `WaveformStyle` designs |
| `vinylStyle` | `VinylDiscStyle.classicBlack` | Pressing style for `WaveformPlayerLayout.vinyl` |
| `vinylLayoutStyle` | `VinylLayoutStyle.turntable` | `turntable`, `square`, `horizontal`, `miniBar` |
| `showTonearm` | `true` | Show articulated S-tonearm on vinyl turntable |
| `title` / `subtitle` / `leading` | `null` | Track metadata and custom artwork widget |
| `isOutgoing` | `false` | Right-aligned outgoing bubble style for `chatBubble` |
| `activeColor` / `activeGradientColors` | Theme | Played wave solid color or multi-stop gradient |
| `thumbShape` / `thumbSize` | `verticalBar` / `12.0` | `circle`, `verticalBar`, `roundedBar`, `none` |
| `waveformHeight` | `38.0` | Height of the waveform scrubber area |
| `showSkipButtons` / `skipDuration` | Auto / `10s` | Backward/forward skip buttons in `card`/`studio`/`vinyl` |
| `showSpeedButton` / `speedOptions` | `false` / `[1, 1.25, 1.5, 2]` | Playback speed cycler pill |
| `showLoopButton` | `false` | Repeat-one toggle button |
| `enableLiveBreathing` | `true` | Subtle organic wave motion while playing |
| `exclusivePlayback` / `playbackGroup` | `true` / `'default'` | `WaveAudioCoordinator` focus group |
| `builder` | `null` | Custom UI builder receiving `(context, controller, state)` |

</details>

---

## Requirements & License

- **Dart:** `>= 3.6.0 < 4.0.0` • **Flutter:** `>= 3.27.0`
- **Dependencies:** [`just_audio`](https://pub.dev/packages/just_audio), [`http`](https://pub.dev/packages/http), [`web`](https://pub.dev/packages/web)
- **License:** MIT — see [LICENSE](LICENSE).
