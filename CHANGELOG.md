# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-23

### Added
- **Real waveforms for MP3 and AAC/M4A** on Android, iOS, macOS, Windows and Linux, which used to show a generated shape. The new `CompressedAudioParser` reads the loudness from the compressed spectrum in pure Dart, inside an isolate and without native code. Supports MP3 (MPEG-1/2/2.5) and AAC-LC/HE-AAC in `.aac`, `.m4a` and `.mp4` files.
- `CompressedWaveformExtractor` and `CompositeWaveformExtractor(compressedExtractor: ...)` to configure size limits and downloads.
- `WaveformPlayerController(stallTimeout: ...)`, 20 seconds by default.

### Changed
- **Waveforms look different:** levels are now relative to the loudest part, so evenly loud music shows its rhythm instead of a solid block. This also applies to WAV files and to all formats on Web.
- **Data usage:** remote MP3 and AAC files are downloaded once more for their waveform, up to 20 MB. Pass precomputed peaks to avoid it, or use `CompressedWaveformExtractor(maxDownloadBytes: 0)` to turn it off.
- The glow, artwork, vinyl disc and loading placeholder respect the system's reduced motion setting.

### Fixed
- **Playback:** `play()`, `pause()` and `seek()` called while a track is loading are no longer lost, and starting the next track from `onCompleted` works reliably.
- **Errors:** failures during playback are reported, and `retry()` resumes at the same position. This includes a connection lost mid-track on iOS, which kept buffering forever.
- `WaveformSlider` calls `onChangeEnd` when it is removed in the middle of a drag.
- **Multiple players:** starting two players at once leaves only the last one playing, and a player resumed by the system pauses the others again.
- **Waveform cache:** a source that failed to load (for example while offline) is tried again later, and a local file that was replaced gets a new waveform.
- **Gestures:** changing the track or removing the player during a drag no longer freezes the position.
- **Accessibility:** screen readers get only the increase and decrease actions, holding Space toggles playback once, and the tooltip and speed button fit large text.
- 24-bit WAV files are read correctly on Web.

### Performance
- Position updates rebuild only the time and the waveform instead of the whole player.
- The vinyl disc and waveform drawing reuse recorded layers and buffers instead of creating new objects on every frame.
- At most three downloads and three local files are decoded for their waveform at a time, so long lists stay light on memory.
- Local files are read inside the isolate, downloads stop as soon as they exceed the size limit, and Web decodes at 8 kHz, which takes about a sixth of the memory.

## [1.0.1] - 2026-12-18

### Fixed
- Use absolute `https://raw.githubusercontent.com/...` image URLs in `README.md` so all demo GIFs and screenshots render properly on `pub.dev` (in addition to GitHub).
- Add `pub points` and `GitHub` badges to `README.md`.

## [1.0.0] - 2026-12-18

A ground-up overhaul transforming `wave_player` into a production-ready, reactive, accessible, and extensible Flutter audio waveform package.

### Added
- **Unified `WaveAudioSource` sealed class:** `.url` (with custom HTTP headers), `.asset` (with `package`), `.file`, `.bytes`, and optional precomputed normalized `waveform` peaks.
- **Pluggable `WaveAudioEngine` abstraction** with default `JustAudioEngine` (Android/iOS/Web/macOS) and Windows/Linux extensibility + deterministic testability.
- **Reactive `WaveformPlayerController`** implementing `ChangeNotifier` & `ValueListenable<WavePlayerState>` with `load`, `play`, `pause`, `togglePlayPause`, `stop`, `replay`, `seek`, `seekToPercentage`, `seekBy`, `setSpeed`, `setVolume`, `setLoopMode`, `retry`, `beginScrub`/`updateScrub`/`endScrub`, and buffered position tracking.
- **`WaveAudioCoordinator`** replacing `AudioManager` with group-based exclusive/concurrent playback and safe `reset()`.
- **Real Pure-Dart Waveform Pipeline:**
  - `WavPcmParser`: standards-compliant RIFF/WAVE chunk parser (`8/16/24/32-bit PCM` & `32-bit IEEE Float`, mono/stereo, skips `LIST`/`JUNK`/`bext` chunks) running on a background Isolate via `compute()`.
  - `WebAudioWaveformExtractor`: real browser `AudioContext.decodeAudioData` extraction for MP3/M4A/OGG/WAV on Flutter Web.
  - `CompositeWaveformExtractor` + pluggable `WaveformExtractor` interface + explicit `DeterministicWaveformExtractor` fallback (no redundant `AudioPlayer` download).
  - `WaveformResampler` (`O(N)` peak/RMS downsampling & linear upsampling on resize) + resolution-independent bounded LRU `WaveformCache`.
- **Idiomatic Flutter Theming:** `WavePlayerTheme` (`ThemeExtension` with `.light()`, `.dark()`, `.fromColorScheme()`) and `WavePlayerThemeScope` (`InheritedWidget`).
- **Composable UI Widgets & Presets:**
  - `WaveformSlider` & `WaveformPainter`: **16 studio-grade waveform styles** (`bars`, `mirrored`, `bottomAligned`, `smoothLine`, `needle`, `segmented`, `dotMatrix`, `oscilloscope`, `gradientWave`, `lollipop`, `ribbon`, `peakHold`, `dnaHelix`, `stepped`, `pulseLine`, `constellation`), **256-level analytical GPU anti-aliasing** (batched SDF circle/ring atlas + vertex-alpha curves + physical pixel-grid alignment), custom `activeGradientColors`, 4 thumb shapes (`circle`, `verticalBar`, `roundedBar`, `none`), zero-rebuild 120fps liquid playhead interpolation & infinite continuous breathing motion, buffered progress track, hover preview + floating timestamp tooltip, RTL support, keyboard navigation (`Space`, `ArrowLeft/Right`, `Home/End`), and full `Semantics`.
  - `WaveVinylDisc` & `WaveformPlayerLayout.vinyl`: 6 collector pressings (`classicBlack`, `amberGold`, `liquidGlass`, `emeraldSmoke`, `rosePearl`, `holographic`), direct-drive torque & coast-down physics, 2-stage articulated S-tonearm cueing, batched SDF strobe dots, and **4 responsive form factors** (`VinylLayoutStyle.turntable`, `square`, `horizontal`, `miniBar`).
  - `WavePlayButton` & `WaveButtonGlow`: safe partial custom icon overrides, crisp matte-satin analytical edge rendering, buffering/loading spinner, error retry action, and zero-allocation `CustomPainter` repaint lifecycle.
  - `WaveDurationText`: `elapsed`, `total`, `elapsedAndTotal`, `remaining` modes with automatic `hh:mm:ss` formatting for tracks `>= 1 hour`.
  - `WaveSpeedButton`: interactive playback speed selector (`1x`, `1.25x`, `1.5x`, `2x`).
  - `WaveformPlayer`: named constructors (`.url`, `.asset`, `.file`, `.bytes`, `.controller`), 5 layout presets (`compact`, `card`, `chatBubble`, `studio`, `vinyl`), zero-rebuild waveform shimmer loading skeleton, frosted error banner with retry, and custom `builder`.
- Comprehensive unit and widget test suite covering WAV parsing, resampling, LRU caching, reactive controller state transitions, coordination, theming, gestures, keyboard navigation, and accessibility.

### Fixed
- **Memory & allocation optimizations:** Eliminated per-build `CurvedAnimation` allocation leak inside `WaveformPlayer`, disposed native `ui.Paragraph` caches in `WaveVinylDisc`, switched `JustAudioEngine` byte range slicing to zero-copy `Uint8List.sublistView`, added in-flight extraction coalescing in `CompositeWaveformExtractor`, and added reusable scratch typed-data buffers for 120fps analytical curves.
- **Async race conditions:** Eliminated parallel duplicate waveform requests inside `LayoutBuilder`, replaced boolean seek lock with reference-counted `_activeSeekCount`, added `_loadGeneration` guards across async `play()` / `load()` boundaries, and ensured deterministic fallback if a custom extractor throws.
- **Null-check crash:** Providing only `playIcon` or only `pauseIcon` no longer crashes.
- **`onCompleted` reliability:** Removed the 100ms early auto-stop workaround so tracks finish naturally and reliably trigger `onCompleted` and release coordinator focus.
- **Previously ignored props:** `autoPlay`, `backgroundColor`, `borderColor`, and `animationDuration` are now fully wired.
- **Slider gesture & geometry bugs:** Replaced `onPan*` with `onHorizontalDrag*` (no longer blocks vertical `ListView` scrolling), added `onTapCancel`/`onHorizontalDragCancel` (prevents stuck thumb scale/drag state), aligned pointer math with rendered bar bounds, fixed bar `0` lighting up at `0.0` progress, completed `shouldRepaint` comparisons, and eliminated per-bar shader allocation overhead.
- **Duration formatting:** Tracks `>= 1 hour` now render `hh:mm:ss` instead of wrapping minutes modulo 60.
- **Package hygiene:** Removed 4.4MB demo assets from `pubspec.yaml` bundle, deleted extraneous root `ios/` directory, untracked `.fvm/`, added `.pubignore`, and aligned Flutter SDK constraint to `>=3.27.0`.

### Breaking Changes & Migration Guide (`0.0.5` -> `1.0.0`)

| `0.0.5` | `1.0.0` |
| :--- | :--- |
| `WaveformPlayer(audioUrl: url)` | `WaveformPlayer.url(url)` |
| `WaveformPlayer(assetPath: path)` | `WaveformPlayer.asset(path)` |
| `onPlayPause` | `onPlayingChanged` |
| `playIconWidget` / `pauseIconWidget` | `playIcon` / `pauseIcon` |
| `BasicAudioSlider(waveformData: heights)` | `WaveformSlider(samples: normalizedZeroToOne)` |
| `PlayPauseButton` | `WavePlayButton` |
| `AudioManager()` | `WaveAudioCoordinator.instance` |
| `RealWaveformGenerator` | `CompositeWaveformExtractor` / `WavPcmParser` |
| `WavePlayerColors.setTheme(...)` | `ThemeData(extensions: [WavePlayerTheme.light()])` or `WavePlayerThemeScope` |
| `WaveformPlayerDelegate` | Removed (controller owns `WaveAudioEngine` directly) |

## [0.0.5] - 2025-03-13

### Added
- `PlayPauseButton` — extracted reusable play/pause widget with glow effect
- `WaveformPlayerDelegate` — delegate pattern for controller ↔ widget communication
- `assetPath` support — play audio from local assets
- Custom icon support: `playIconWidget`, `pauseIconWidget`, `animatedIcon`
- Glow customization: `glowColor`, `glowCount`, `glowRadiusFactor`, `glowDuration`, `showGlow`
- CI/CD with GitHub Actions (format, analyze, test)
- PR template, issue template, CONTRIBUTING.md

### Changed
- Refactored `WaveformPlayer` architecture — separated play button, delegate, controller
- Improved `BasicAudioSlider` — gesture handling split (tap vs drag)
- Seek behavior: audio keeps playing during drag, only seeks on release
- `onPlayPause` fires consistently from both UI and controller
- `onPositionChanged` fires during seek drag
- Rewrote `RealWaveformGenerator` with better normalization and web compatibility
- Stricter `analysis_options.yaml` lint rules
- README rewritten — concise, focused on usage

### Fixed
- Audio stutter and position jump when starting to drag slider
- Memory leaks in audio subscriptions
- Type safety improvements across all widgets

## [0.0.4]

### Added
- `WaveformPlayerController` — programmatic play/pause/seek
- Controller API: `play()`, `pause()`, `togglePlayPause()`, `seekTo()`, `seekToPercentage()`
- State getters: `isPlaying`, `position`, `duration`, `isLoading`, `hasError`

### Changed
- Streamlined example app with controller demo

## [0.0.3]

### Fixed
- Demo audio URL

## [0.0.2]

### Fixed
- Platform support — only platforms compatible with `just_audio` (Android, iOS, Web, macOS)
- Web compatibility in waveform generation

### Changed
- Updated `just_audio` to `^0.10.5`
- Updated `path_provider` to `^2.1.5`
- Removed Windows and Linux platform support

## [0.0.1]

### Added
- Initial release
- `WaveformPlayer` widget with audio visualization and playback
- `BasicAudioSlider` with customizable waveform and thumb shapes
- `AudioManager` singleton for coordinated playback
- `RealWaveformGenerator` for audio waveform data
- `WavePlayerTheme` for global theming
- Cross-platform support (Android, iOS, Web, macOS)
