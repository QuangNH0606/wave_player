// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:wave_player/wave_player.dart';

void main() {
  runApp(const WavePlayerExampleApp());
}

class WavePlayerExampleApp extends StatefulWidget {
  const WavePlayerExampleApp({super.key});

  @override
  State<WavePlayerExampleApp> createState() => _WavePlayerExampleAppState();
}

class _WavePlayerExampleAppState extends State<WavePlayerExampleApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Wave Player v1.0.0',
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3F4F8),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFA2D48),
          primary: const Color(0xFFFA2D48),
          surface: Colors.white,
        ),
        extensions: [
          WavePlayerTheme.light(primaryColor: const Color(0xFFFA2D48)),
        ],
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0B12),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF375F),
          brightness: Brightness.dark,
          primary: const Color(0xFFFF375F),
          surface: const Color(0xFF141520),
        ),
        extensions: [
          WavePlayerTheme.dark(primaryColor: const Color(0xFFFF375F)),
        ],
      ),
      home: WavePlayerShowcasePage(
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class WavePlayerShowcasePage extends StatefulWidget {
  const WavePlayerShowcasePage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  State<WavePlayerShowcasePage> createState() => _WavePlayerShowcasePageState();
}

class _WavePlayerShowcasePageState extends State<WavePlayerShowcasePage>
    with SingleTickerProviderStateMixin {
  static const String _remoteAudioUrl =
      'https://raw.githubusercontent.com/QuangNH0606/wave_player/main/assets/mp3_url.mp3';

  static const List<double> _voiceSamples = [
    0.08,
    0.14,
    0.36,
    0.72,
    0.90,
    0.68,
    0.30,
    0.14,
    0.10,
    0.28,
    0.62,
    0.88,
    1.00,
    0.78,
    0.52,
    0.74,
    0.50,
    0.22,
    0.10,
    0.16,
    0.46,
    0.80,
    0.92,
    0.64,
    0.38,
    0.68,
    0.42,
    0.18,
    0.10,
    0.26,
    0.62,
    0.78,
    0.44,
    0.18,
    0.08,
  ];

  static const List<(WaveformStyle, String, String, Color, List<Color>?)>
      _styleCatalog = [
    (
      WaveformStyle.ribbon,
      'Liquid Ribbon',
      'Symmetric Sculptural Envelope',
      Color(0xFFEC4899),
      [Color(0xFF38BDF8), Color(0xFF818CF8), Color(0xFFEC4899)],
    ),
    (
      WaveformStyle.dnaHelix,
      'Harmonic Helix',
      'Braided Bi-Phase Double Helix',
      Color(0xFF06B6D4),
      [Color(0xFF06B6D4), Color(0xFF818CF8), Color(0xFFF472B6)],
    ),
    (
      WaveformStyle.peakHold,
      'Studio Peak',
      'Mastering EQ + Floating Caps',
      Color(0xFFF59E0B),
      [Color(0xFF10B981), Color(0xFFF59E0B), Color(0xFFEF4444)],
    ),
    (
      WaveformStyle.constellation,
      'Starlight',
      'Luminous Acoustic Constellation',
      Color(0xFFA855F7),
      [Color(0xFF38BDF8), Color(0xFFA855F7), Color(0xFFF472B6)],
    ),
    (
      WaveformStyle.pulseLine,
      'Acoustic ECG',
      'Hi-Fi Oscillographic Impulse',
      Color(0xFF10B981),
      [Color(0xFF34D399), Color(0xFF06B6D4), Color(0xFF3B82F6)],
    ),
    (
      WaveformStyle.stepped,
      'Staircase',
      'Modular Synth Stepped Contour',
      Color(0xFFF97316),
      [Color(0xFFFB923C), Color(0xFFF43F5E), Color(0xFFEC4899)],
    ),
    (
      WaveformStyle.gradientWave,
      'Iridescent',
      'Apple Music Spectral Bars',
      Color(0xFF818CF8),
      [
        Color(0xFF38BDF8),
        Color(0xFF818CF8),
        Color(0xFFF472B6),
        Color(0xFFFB923C),
      ],
    ),
    (
      WaveformStyle.oscilloscope,
      'Siri Wave',
      'Multi-Strand Harmonic Silk',
      Color(0xFF6366F1),
      [Color(0xFF38BDF8), Color(0xFF818CF8), Color(0xFFF472B6)],
    ),
    (
      WaveformStyle.smoothLine,
      'Aurora',
      'Liquid Glass Layered Area',
      Color(0xFFFA2D48),
      [Color(0xFFFA2D48), Color(0xFFF472B6), Color(0xFFFB923C)],
    ),
    (
      WaveformStyle.mirrored,
      'Mirrored',
      'Luminous Glass Reflection',
      Color(0xFF0EA5E9),
      [Color(0xFF0EA5E9), Color(0xFF6366F1)],
    ),
    (
      WaveformStyle.needle,
      'Silk Needle',
      'Optical Fiber Filaments',
      Color(0xFFEC4899),
      [Color(0xFFF43F5E), Color(0xFFEC4899), Color(0xFFA855F7)],
    ),
    (
      WaveformStyle.dotMatrix,
      'Liquid Pearl',
      'Radial Halftone Droplets',
      Color(0xFF8B5CF6),
      [Color(0xFF6366F1), Color(0xFFA855F7), Color(0xFFEC4899)],
    ),
    (
      WaveformStyle.segmented,
      'Glass VU',
      'Frosted Micro-LED Matrix',
      Color(0xFFFF5E3A),
      [Color(0xFFFF2D55), Color(0xFFFF5E3A), Color(0xFFFF9500)],
    ),
    (
      WaveformStyle.lollipop,
      'Glass Pins',
      'Acoustic Pearl Nodes',
      Color(0xFF14B8A6),
      [Color(0xFF06B6D4), Color(0xFF14B8A6), Color(0xFF3B82F6)],
    ),
    (
      WaveformStyle.bars,
      'Silk Bars',
      'Centered Liquid Capsules',
      Color(0xFFFA2D48),
      [Color(0xFFFA2D48), Color(0xFFFF6B8B)],
    ),
    (
      WaveformStyle.bottomAligned,
      'Horizon EQ',
      'Luminous Baseline Bars',
      Color(0xFF3B82F6),
      [Color(0xFF38BDF8), Color(0xFF3B82F6), Color(0xFF6366F1)],
    ),
  ];

  static const List<
          (VinylDiscStyle, String, String, Color, List<Color>, WaveformStyle)>
      _vinylCatalog = [
    (
      VinylDiscStyle.classicBlack,
      'Obsidian 180g',
      'Audiophile Studio Master',
      Color(0xFFFA2D48),
      [Color(0xFFFA2D48), Color(0xFFFF6B8B)],
      WaveformStyle.bars,
    ),
    (
      VinylDiscStyle.amberGold,
      'Amber 24K',
      'Limited Cognac Gold Pressing',
      Color(0xFFF5B73B),
      [Color(0xFFF59E0B), Color(0xFFFDE047), Color(0xFFFB923C)],
      WaveformStyle.needle,
    ),
    (
      VinylDiscStyle.liquidGlass,
      'Crystal Glass',
      'iOS 26 Frosted Quartz Edition',
      Color(0xFF6366F1),
      [Color(0xFF38BDF8), Color(0xFF818CF8), Color(0xFFF472B6)],
      WaveformStyle.gradientWave,
    ),
    (
      VinylDiscStyle.emeraldSmoke,
      'Emerald Jade',
      'Smoked Translucent 180g Jazz',
      Color(0xFF10B981),
      [Color(0xFF34D399), Color(0xFF10B981), Color(0xFF059669)],
      WaveformStyle.mirrored,
    ),
    (
      VinylDiscStyle.rosePearl,
      'Sakura Marble',
      'Rose Quartz Swirl Pressing',
      Color(0xFFEC4899),
      [Color(0xFFF43F5E), Color(0xFFEC4899), Color(0xFFC084FC)],
      WaveformStyle.smoothLine,
    ),
    (
      VinylDiscStyle.holographic,
      'Prism Holo',
      'Spatial Diffraction Disc',
      Color(0xFF38BDF8),
      [
        Color(0xFF38BDF8),
        Color(0xFF818CF8),
        Color(0xFFF472B6),
        Color(0xFF34D399),
      ],
      WaveformStyle.oscilloscope,
    ),
  ];

  static const List<(IconData, String)> _dockItems = [
    (Icons.album_rounded, 'Vinyl'),
    (Icons.graphic_eq_rounded, 'Players'),
    (Icons.waves_rounded, 'Waves'),
    (Icons.chat_bubble_rounded, 'Voice'),
  ];

  late final PageController _pageController;
  late final WaveformPlayerController _podcastController;
  late final List<double> _gallerySamples;
  late final Ticker _galleryTicker;

  int _currentTab = 0;
  VinylDiscStyle _vinylStyle = VinylDiscStyle.classicBlack;
  VinylLayoutStyle _vinylLayoutStyle = VinylLayoutStyle.turntable;
  WaveformStyle _vinylWaveformStyle = WaveformStyle.bars;
  WaveformStyle _heroStyle = WaveformStyle.gradientWave;
  WaveformStyle _studioStyle = WaveformStyle.oscilloscope;

  final ValueNotifier<double> _galleryPosition = ValueNotifier<double>(58000);
  bool _isGalleryPlaying = false;
  Duration _lastGalleryTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _podcastController = WaveformPlayerController(
      initialSource: const WaveAudioSource.url(_remoteAudioUrl),
    );
    _gallerySamples = DeterministicWaveformExtractor.generate(
      'apple_liquid_glass_master_v2',
      targetSamples: 140,
    );
    _galleryTicker = createTicker(_onGalleryTick);
  }

  @override
  void dispose() {
    _galleryTicker.dispose();
    _galleryPosition.dispose();
    _pageController.dispose();
    _podcastController.dispose();
    super.dispose();
  }

  void _onGalleryTick(Duration elapsed) {
    final dtMs = _lastGalleryTick == Duration.zero
        ? 16.0
        : (elapsed - _lastGalleryTick).inMicroseconds / 1000.0;
    _lastGalleryTick = elapsed;
    // Update ValueNotifier directly — ZERO page/AppBar/dock rebuilds at 120Hz!
    _galleryPosition.value = (_galleryPosition.value + dtMs * 2.2) % 120000.0;
  }

  void _toggleGalleryPlayback() {
    HapticFeedback.selectionClick();
    setState(() {
      _isGalleryPlaying = !_isGalleryPlaying;
      if (_isGalleryPlaying) {
        _lastGalleryTick = Duration.zero;
        _galleryTicker.start();
      } else {
        _galleryTicker.stop();
      }
    });
  }

  void _selectDockTab(int index) {
    if (index == _currentTab) return;
    HapticFeedback.selectionClick();
    setState(() => _currentTab = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  (WaveformStyle, String, String, Color, List<Color>?) _entryFor(
    WaveformStyle style,
  ) =>
      _styleCatalog.firstWhere((e) => e.$1 == style);

  (
    VinylDiscStyle,
    String,
    String,
    Color,
    List<Color>,
    WaveformStyle
  ) _vinylEntryFor(VinylDiscStyle style) =>
      _vinylCatalog.firstWhere((e) => e.$1 == style);

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDarkMode;
    final theme = WavePlayerTheme.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        title: Row(
          spacing: 10,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFF375F),
                    Color(0xFF818CF8),
                    Color(0xFF38BDF8),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFA2D48).withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.graphic_eq_rounded,
                size: 17,
                color: Colors.white,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Wave Player v1.0.0',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.45,
                    height: 1.1,
                  ),
                ),
                Text(
                  _subtitleForTab(_currentTab),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: theme.secondaryTextColor,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onToggleTheme();
              },
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.10)
                      : Colors.white.withValues(alpha: 0.80),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.14)
                        : Colors.white,
                    width: 0.9,
                  ),
                ),
                child: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  size: 19,
                  color: theme.textColor,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Soft iOS 26 Liquid Glass ambient mesh backdrop so frosted cards glow.
          Positioned.fill(
            child: IgnorePointer(
              child: _AmbientGlassBackdrop(isDark: isDark),
            ),
          ),
          SafeArea(
            bottom: false,
            child: PageView(
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (index) {
                if (index != _currentTab) {
                  setState(() => _currentTab = index);
                }
              },
              children: [
                _KeepAlivePage(
                  child: _buildVinylTab(
                    context,
                    theme: theme,
                    isDark: isDark,
                    bottomPadding: bottomInset + 96,
                  ),
                ),
                _KeepAlivePage(
                  child: _buildPlayersTab(
                    context,
                    theme: theme,
                    isDark: isDark,
                    bottomPadding: bottomInset + 96,
                  ),
                ),
                _KeepAlivePage(
                  child: _buildWavesTab(
                    context,
                    theme: theme,
                    isDark: isDark,
                    bottomPadding: bottomInset + 96,
                  ),
                ),
                _KeepAlivePage(
                  child: _buildVoiceTab(
                    context,
                    theme: theme,
                    isDark: isDark,
                    bottomPadding: bottomInset + 96,
                  ),
                ),
              ],
            ),
          ),
          // Floating iOS 26 Liquid Glass Bottom Dock with silky sliding pill!
          Positioned(
            left: 18,
            right: 18,
            bottom: bottomInset + 12,
            child: _LiquidGlassBottomDock(
              pageController: _pageController,
              currentIndex: _currentTab,
              items: _dockItems,
              isDark: isDark,
              theme: theme,
              onSelect: _selectDockTab,
            ),
          ),
        ],
      ),
    );
  }

  String _subtitleForTab(int index) {
    switch (index) {
      case 0:
        return 'Collector Vinyl Studio • 6 Pressings';
      case 1:
        return 'Liquid Glass & Spatial Audio Players';
      case 2:
        return '16 Handcrafted Waveform Designs';
      default:
        return 'iOS 26 Voice & Compact Players';
    }
  }

  // ---------------------------------------------------------------------------
  // TAB 1: COLLECTOR VINYL STUDIO
  // ---------------------------------------------------------------------------

  Widget _buildVinylTab(
    BuildContext context, {
    required WavePlayerTheme theme,
    required bool isDark,
    required double bottomPadding,
  }) {
    final vinylEntry = _vinylEntryFor(_vinylStyle);

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPadding),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildSectionHeader(
          context,
          title: 'COLLECTOR VINYL DECK',
          badge: vinylEntry.$2,
          accent: vinylEntry.$4,
        ),
        const SizedBox(height: 10),
        // Smooth morphing container when switching Deck / Square / Banner / Mini Bar!
        AnimatedSize(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: WaveformPlayer.asset(
            'assets/500kb.mp3',
            waveform: _gallerySamples,
            layout: WaveformPlayerLayout.vinyl,
            vinylStyle: _vinylStyle,
            vinylLayoutStyle: _vinylLayoutStyle,
            showTonearm: true,
            title: 'Nocturne in Velvet',
            subtitle: '${vinylEntry.$2} • ${vinylEntry.$3}',
            activeColor: vinylEntry.$4,
            activeGradientColors: vinylEntry.$5,
            waveformStyle: _vinylWaveformStyle,
            thumbShape: ThumbShape.none,
            waveformHeight: 40,
            showSpeedButton: true,
            showLoopButton: true,
          ),
        ),
        const SizedBox(height: 12),
        _SlidingGlassSegmentedControl<VinylLayoutStyle>(
          theme: theme,
          isDark: isDark,
          items: const [
            (VinylLayoutStyle.turntable, 'Deck'),
            (VinylLayoutStyle.square, 'Square'),
            (VinylLayoutStyle.horizontal, 'Banner'),
            (VinylLayoutStyle.miniBar, 'Mini Bar'),
          ],
          selected: _vinylLayoutStyle,
          onSelect: (s) => setState(() => _vinylLayoutStyle = s),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 106,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _vinylCatalog.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final entry = _vinylCatalog[index];
              final selected = entry.$1 == _vinylStyle;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _vinylStyle = entry.$1;
                    _vinylWaveformStyle = entry.$6;
                  });
                },
                child: AnimatedScale(
                  scale: selected ? 1.0 : 0.97,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    width: 88,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? (isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : Colors.white)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.white.withValues(alpha: 0.65)),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected
                            ? entry.$4.withValues(alpha: 0.85)
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.10)
                                : Colors.white.withValues(alpha: 0.90)),
                        width: selected ? 1.4 : 0.9,
                      ),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: entry.$4.withValues(alpha: 0.20),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        WaveVinylDisc(
                          size: 54,
                          style: entry.$1,
                          showTonearm: false,
                          accentColor: entry.$4,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          entry.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? theme.textColor
                                : theme.secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _buildWaveformStyleStrip(
          theme: theme,
          isDark: isDark,
          selected: _vinylWaveformStyle,
          onSelect: (style) => setState(() => _vinylWaveformStyle = style),
        ),
        const SizedBox(height: 24),
        _buildSectionHeader(
          context,
          title: 'RESPONSIVE FORM FACTORS',
          badge: '1:1 & Wide',
          accent: const Color(0xFF10B981),
        ),
        const SizedBox(height: 10),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: WaveformPlayer.asset(
                'assets/500kb.mp3',
                waveform: _gallerySamples,
                layout: WaveformPlayerLayout.vinyl,
                vinylStyle: VinylDiscStyle.amberGold,
                vinylLayoutStyle: VinylLayoutStyle.square,
                title: 'Amber 24K',
                subtitle: '1:1 Square Tile',
                activeColor: const Color(0xFFF5B73B),
                activeGradientColors: const [
                  Color(0xFFF59E0B),
                  Color(0xFFFDE047),
                  Color(0xFFFB923C),
                ],
                waveformStyle: WaveformStyle.needle,
                thumbShape: ThumbShape.none,
              ),
            ),
            Expanded(
              child: WaveformPlayer.asset(
                'assets/500kb.mp3',
                waveform: _gallerySamples,
                layout: WaveformPlayerLayout.vinyl,
                vinylStyle: VinylDiscStyle.liquidGlass,
                vinylLayoutStyle: VinylLayoutStyle.square,
                title: 'Crystal Glass',
                subtitle: '1:1 Square Tile',
                activeColor: const Color(0xFF6366F1),
                activeGradientColors: const [
                  Color(0xFF38BDF8),
                  Color(0xFF818CF8),
                  Color(0xFFF472B6),
                ],
                waveformStyle: WaveformStyle.gradientWave,
                thumbShape: ThumbShape.none,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        WaveformPlayer.asset(
          'assets/500kb.mp3',
          waveform: _gallerySamples,
          layout: WaveformPlayerLayout.vinyl,
          vinylStyle: VinylDiscStyle.emeraldSmoke,
          vinylLayoutStyle: VinylLayoutStyle.horizontal,
          title: 'Emerald Nocturne',
          subtitle: 'Wide Rectangular Deck',
          activeColor: const Color(0xFF10B981),
          activeGradientColors: const [
            Color(0xFF34D399),
            Color(0xFF10B981),
            Color(0xFF059669),
          ],
          waveformStyle: WaveformStyle.mirrored,
          thumbShape: ThumbShape.none,
          showSpeedButton: true,
        ),
        const SizedBox(height: 12),
        WaveformPlayer.asset(
          'assets/500kb.mp3',
          waveform: _gallerySamples,
          layout: WaveformPlayerLayout.vinyl,
          vinylStyle: VinylDiscStyle.holographic,
          vinylLayoutStyle: VinylLayoutStyle.miniBar,
          title: 'Prism Spatial Mix',
          activeColor: const Color(0xFF38BDF8),
          activeGradientColors: const [
            Color(0xFF38BDF8),
            Color(0xFF818CF8),
            Color(0xFFF472B6),
            Color(0xFF34D399),
          ],
          waveformStyle: WaveformStyle.oscilloscope,
          thumbShape: ThumbShape.none,
          showSpeedButton: true,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: LIQUID GLASS & STUDIO PLAYERS
  // ---------------------------------------------------------------------------

  Widget _buildPlayersTab(
    BuildContext context, {
    required WavePlayerTheme theme,
    required bool isDark,
    required double bottomPadding,
  }) {
    final heroEntry = _entryFor(_heroStyle);
    final studioEntry = _entryFor(_studioStyle);

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPadding),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildSectionHeader(
          context,
          title: 'LIQUID GLASS • STREAMING URL',
          badge: heroEntry.$2,
          accent: heroEntry.$4,
        ),
        const SizedBox(height: 10),
        WaveformPlayer.controller(
          _podcastController,
          layout: WaveformPlayerLayout.card,
          title: 'Midnight Synth Session',
          subtitle: '${heroEntry.$2} • ${heroEntry.$3}',
          activeColor: heroEntry.$4,
          activeGradientColors: heroEntry.$5,
          waveformStyle: _heroStyle,
          thumbShape: ThumbShape.none,
          waveformHeight: 46,
          showSpeedButton: true,
          showLoopButton: true,
        ),
        const SizedBox(height: 10),
        _buildWaveformStyleStrip(
          theme: theme,
          isDark: isDark,
          selected: _heroStyle,
          onSelect: (style) => setState(() => _heroStyle = style),
        ),
        const SizedBox(height: 24),
        _buildSectionHeader(
          context,
          title: 'APPLE MUSIC DARK GLASS STUDIO',
          badge: studioEntry.$2,
          accent: studioEntry.$4,
        ),
        const SizedBox(height: 10),
        WaveformPlayer.asset(
          'assets/500kb.mp3',
          layout: WaveformPlayerLayout.studio,
          title: 'Velvet Horizon (Spatial)',
          subtitle: '${studioEntry.$2} • Lossless Spatial Audio',
          activeColor: studioEntry.$4,
          activeGradientColors: studioEntry.$5,
          waveformStyle: _studioStyle,
          thumbShape: ThumbShape.circle,
          thumbSize: 11,
          waveformHeight: 48,
          showSpeedButton: true,
          showLoopButton: true,
        ),
        const SizedBox(height: 10),
        _SlidingGlassSegmentedControl<WaveformStyle>(
          theme: theme,
          isDark: isDark,
          items: const [
            (WaveformStyle.oscilloscope, 'Siri Wave'),
            (WaveformStyle.ribbon, 'Ribbon'),
            (WaveformStyle.dnaHelix, 'Helix'),
            (WaveformStyle.peakHold, 'Peak EQ'),
          ],
          selected: _studioStyle,
          onSelect: (s) => setState(() => _studioStyle = s),
        ),
        const SizedBox(height: 24),
        _buildSectionHeader(
          context,
          title: 'FLOATING MINI GLASS PILL',
          badge: 'Compact',
          accent: const Color(0xFF818CF8),
        ),
        const SizedBox(height: 10),
        WaveformPlayer.asset(
          'assets/500kb.mp3',
          layout: WaveformPlayerLayout.compact,
          waveformStyle: WaveformStyle.gradientWave,
          activeColor: const Color(0xFF818CF8),
          activeGradientColors: const [
            Color(0xFF38BDF8),
            Color(0xFF818CF8),
            Color(0xFFF472B6),
          ],
          thumbShape: ThumbShape.none,
          waveformHeight: 28,
          playButtonSize: 38,
          showSpeedButton: true,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 3: 10 HANDCRAFTED LIQUID GLASS WAVEFORM GALLERY
  // ---------------------------------------------------------------------------

  Widget _buildWavesTab(
    BuildContext context, {
    required WavePlayerTheme theme,
    required bool isDark,
    required double bottomPadding,
  }) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPadding),
      physics: const BouncingScrollPhysics(),
      children: [
        // Live synchronized preview bar so users can animate all 10 styles at 120fps!
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color:
                  isDark ? Colors.white.withValues(alpha: 0.12) : Colors.white,
              width: 0.9,
            ),
          ),
          child: Row(
            children: [
              WavePlayButton(
                isPlaying: _isGalleryPlaying,
                onPressed: _toggleGalleryPlayback,
                size: 36,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isGalleryPlaying
                          ? 'Live 120Hz Motion Preview'
                          : 'Interactive Waveform Gallery',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: theme.textColor,
                      ),
                    ),
                    Text(
                      'Tap Play or scrub any wave below to sync all 16 styles',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [Color(0xEB1B1C28), Color(0xF2151621)]
                  : [
                      Colors.white.withValues(alpha: 0.94),
                      const Color(0xF5F8F9FD),
                    ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color:
                  isDark ? Colors.white.withValues(alpha: 0.14) : Colors.white,
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              for (var i = 0; i < _styleCatalog.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 24,
                    thickness: 0.6,
                    color: theme.textColor.withValues(alpha: 0.08),
                  ),
                _buildGalleryItem(
                  theme: theme,
                  entry: _styleCatalog[i],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 4: iOS 26 VOICE MESSAGES CONVERSATION FRAME
  // ---------------------------------------------------------------------------

  Widget _buildVoiceTab(
    BuildContext context, {
    required WavePlayerTheme theme,
    required bool isDark,
    required double bottomPadding,
  }) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPadding),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildSectionHeader(
          context,
          title: 'IOS 26 VOICE MESSAGES',
          badge: 'Chat Bubbles',
          accent: const Color(0xFF0A84FF),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xCC141520)
                : Colors.white.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color:
                  isDark ? Colors.white.withValues(alpha: 0.12) : Colors.white,
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.26 : 0.05),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: theme.textColor.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'TODAY • 2:14 PM',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: theme.secondaryTextColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Incoming text message
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(right: 64),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.09)
                        : const Color(0xFFE9ECF4),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                      bottomLeft: Radius.circular(6),
                    ),
                  ),
                  child: Text(
                    'Listen to the new vinyl master mix I just bounced 🎧',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: theme.textColor,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Incoming voice bubble
              Padding(
                padding: const EdgeInsets.only(right: 40),
                child: WavePlayerThemeScope(
                  theme: isDark
                      ? WavePlayerTheme.dark(
                          primaryColor: const Color(0xFF38BDF8),
                        ).copyWith(
                          backgroundColor: const Color(0xCC1E2130),
                          inactiveWaveformColor:
                              Colors.white.withValues(alpha: 0.20),
                        )
                      : WavePlayerTheme.light(
                          primaryColor: const Color(0xFF6366F1),
                        ).copyWith(
                          backgroundColor: Colors.white,
                          inactiveWaveformColor:
                              const Color(0xFF6366F1).withValues(alpha: 0.20),
                        ),
                  child: WaveformPlayer.asset(
                    'assets/500kb.mp3',
                    layout: WaveformPlayerLayout.chatBubble,
                    isOutgoing: false,
                    borderColor: isDark
                        ? Colors.white.withValues(alpha: 0.12)
                        : const Color(0xFFE5E8F2),
                    waveform: _voiceSamples,
                    activeGradientColors: const [
                      Color(0xFF38BDF8),
                      Color(0xFF6366F1),
                    ],
                    thumbShape: ThumbShape.none,
                    showSpeedButton: true,
                    durationDisplayMode: WaveDurationDisplayMode.remaining,
                    waveformHeight: 26,
                    playButtonSize: 38,
                    barWidth: 2.4,
                    barSpacing: 2.2,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Outgoing text reply
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(left: 72),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    color: Color(0xFF0A84FF),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                      bottomRight: Radius.circular(6),
                    ),
                  ),
                  child: const Text(
                    'So crisp! Sending back my vocal take right now ✨',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.white,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Outgoing voice bubble
              Padding(
                padding: const EdgeInsets.only(left: 40),
                child: WavePlayerThemeScope(
                  theme: WavePlayerTheme.dark(
                    primaryColor: Colors.white,
                  ).copyWith(
                    backgroundColor: const Color(0xFF0A84FF),
                    activeWaveformColor: Colors.white,
                    inactiveWaveformColor: Colors.white.withValues(alpha: 0.34),
                    playButtonColor: Colors.white.withValues(alpha: 0.22),
                    playButtonIconColor: Colors.white,
                    textColor: Colors.white,
                    secondaryTextColor: Colors.white.withValues(alpha: 0.85),
                  ),
                  child: WaveformPlayer.asset(
                    'assets/500kb.mp3',
                    layout: WaveformPlayerLayout.chatBubble,
                    isOutgoing: true,
                    waveform: _voiceSamples.reversed.toList(),
                    thumbShape: ThumbShape.none,
                    showSpeedButton: true,
                    waveformHeight: 26,
                    playButtonSize: 38,
                    barWidth: 2.4,
                    barSpacing: 2.2,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _buildSectionHeader(
          context,
          title: 'COMPACT AUDIO CAPSULE',
          badge: 'Inline',
          accent: const Color(0xFFFA2D48),
        ),
        const SizedBox(height: 10),
        WaveformPlayer.asset(
          'assets/500kb.mp3',
          layout: WaveformPlayerLayout.compact,
          waveformStyle: WaveformStyle.bars,
          activeColor: const Color(0xFFFA2D48),
          activeGradientColors: const [Color(0xFFFA2D48), Color(0xFFFF6B8B)],
          thumbShape: ThumbShape.none,
          waveformHeight: 28,
          playButtonSize: 38,
          showSpeedButton: true,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SHARED UI HELPERS
  // ---------------------------------------------------------------------------

  Widget _buildGalleryItem({
    required WavePlayerTheme theme,
    required (WaveformStyle, String, String, Color, List<Color>?) entry,
  }) {
    final (style, title, subtitle, color, gradient) = entry;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                spacing: 7,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        stops: const [0.0, 0.78, 1.0],
                        colors: [
                          color,
                          color,
                          color.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: theme.textColor,
                    ),
                  ),
                ],
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: theme.secondaryTextColor,
                ),
              ),
            ],
          ),
          ValueListenableBuilder<double>(
            valueListenable: _galleryPosition,
            builder: (context, pos, _) {
              return WaveformSlider(
                value: pos,
                max: 120000,
                bufferedValue: 0,
                isPlaying: _isGalleryPlaying,
                samples: _gallerySamples,
                waveformStyle: style,
                activeColor: color,
                activeGradientColors: gradient,
                thumbColor: color,
                thumbShape: ThumbShape.none,
                height: 42,
                onChanged: (v) => _galleryPosition.value = v,
                onChangeEnd: (v) => _galleryPosition.value = v,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWaveformStyleStrip({
    required WavePlayerTheme theme,
    required bool isDark,
    required WaveformStyle selected,
    required ValueChanged<WaveformStyle> onSelect,
  }) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _styleCatalog.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final entry = _styleCatalog[index];
          final isSelected = entry.$1 == selected;
          return GestureDetector(
            onTap: () {
              if (!isSelected) {
                HapticFeedback.selectionClick();
                onSelect(entry.$1);
              }
            },
            child: AnimatedScale(
              scale: isSelected ? 1.0 : 0.96,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? entry.$4
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.74)),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.35)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : Colors.white.withValues(alpha: 0.92)),
                    width: 0.9,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: entry.$4.withValues(alpha: 0.30),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : theme.secondaryTextColor,
                  ),
                  child: Text(entry.$2),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    required String badge,
    required Color accent,
  }) {
    final theme = WavePlayerTheme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: theme.secondaryTextColor,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            badge,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: accent,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    );
  }
}

/// Preserves scroll position and active audio state across [PageView] tabs.
class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.child});

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Silky iOS 26 Liquid Glass segmented control with a physically sliding pill
/// indicator and animated text crossfade (zero abrupt snapping).
class _SlidingGlassSegmentedControl<T> extends StatelessWidget {
  const _SlidingGlassSegmentedControl({
    required this.theme,
    required this.isDark,
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  final WavePlayerTheme theme;
  final bool isDark;
  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final rawIndex = items.indexWhere((e) => e.$1 == selected);
    final selectedIndex = rawIndex < 0 ? 0 : rawIndex;
    final count = items.length;

    return Container(
      height: 40,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.07)
            : Colors.white.withValues(alpha: 0.68),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.11)
              : Colors.white.withValues(alpha: 0.92),
          width: 0.9,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabW = constraints.maxWidth / count;
          return Stack(
            children: [
              // Physically sliding Liquid Glass pill thumb.
              AnimatedPositioned(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                left: selectedIndex * tabW,
                top: 0,
                bottom: 0,
                width: tabW,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              Colors.white.withValues(alpha: 0.21),
                              Colors.white.withValues(alpha: 0.13),
                            ]
                          : const [Colors.white, Color(0xFFF6F7FB)],
                    ),
                    borderRadius: BorderRadius.circular(10.5),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.18)
                          : Colors.white,
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.28 : 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (items[i].$1 != selected) {
                            HapticFeedback.selectionClick();
                            onSelect(items[i].$1);
                          }
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: i == selectedIndex
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              letterSpacing: -0.1,
                              color: i == selectedIndex
                                  ? theme.textColor
                                  : theme.secondaryTextColor,
                            ),
                            child: Text(
                              items[i].$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Floating iOS 26 Liquid Glass Bottom Dock whose luminous pill indicator
/// tracks [PageController] continuously at 120fps during both taps and swipes.
class _LiquidGlassBottomDock extends StatelessWidget {
  const _LiquidGlassBottomDock({
    required this.pageController,
    required this.currentIndex,
    required this.items,
    required this.isDark,
    required this.theme,
    required this.onSelect,
  });

  final PageController pageController;
  final int currentIndex;
  final List<(IconData, String)> items;
  final bool isDark;
  final WavePlayerTheme theme;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final accent = theme.activeWaveformColor;
    final count = items.length;

    return Container(
      height: 62,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141621) : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(31),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : const Color(0xFFE5E7F0),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.48 : 0.10),
            blurRadius: 24,
            spreadRadius: -4,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final tabW = constraints.maxWidth / count;
            return AnimatedBuilder(
              animation: pageController,
              builder: (context, _) {
                final page = (pageController.hasClients &&
                        pageController.position.hasContentDimensions)
                    ? (pageController.page ?? currentIndex.toDouble())
                    : currentIndex.toDouble();
                final clampedPage = page.clamp(0.0, (count - 1).toDouble());

                return Stack(
                  children: [
                    // Real-time fluid gliding pill synchronized with 120Hz page physics.
                    Positioned(
                      left: clampedPage * tabW,
                      top: 0,
                      bottom: 0,
                      width: tabW,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: isDark ? 0.18 : 0.11),
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color:
                                accent.withValues(alpha: isDark ? 0.36 : 0.24),
                            width: 0.85,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < count; i++)
                          _buildDockButton(
                            index: i,
                            icon: items[i].$1,
                            label: items[i].$2,
                            closeness: (1.0 - (clampedPage - i).abs()).clamp(
                              0.0,
                              1.0,
                            ),
                            accent: accent,
                          ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildDockButton({
    required int index,
    required IconData icon,
    required String label,
    required double closeness,
    required Color accent,
  }) {
    final fg =
        Color.lerp(theme.secondaryTextColor, accent, closeness) ?? accent;
    final scale = 0.94 + 0.08 * closeness;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(index),
        child: Transform.scale(
          scale: scale,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              Icon(icon, size: 20, color: fg),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight:
                      closeness > 0.5 ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: -0.1,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle architectural depth backdrop (zero milky pastel wash).
class _AmbientGlassBackdrop extends StatelessWidget {
  const _AmbientGlassBackdrop({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    if (!isDark) {
      return const ColoredBox(color: Color(0xFFF2F3F7));
    }
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C0D14), Color(0xFF07080D)],
        ),
      ),
    );
  }
}
