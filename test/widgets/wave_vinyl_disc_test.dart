// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

import '../helpers/fake_audio_engine.dart';

void main() {
  testWidgets('WaveVinylDisc renders all 5 collector styles and toggles spin',
      (tester) async {
    var tapped = false;

    for (final style in VinylDiscStyle.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: WaveVinylDisc(
                size: 160,
                style: style,
                isPlaying: true,
                progress: 0.45,
                labelTitle: 'Nocturne',
                labelSubtitle: '33⅓ RPM',
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byType(WaveVinylDisc), findsOneWidget);
    }

    await tester.tap(find.byType(WaveVinylDisc));
    await tester.pump();
    expect(tapped, isTrue);

    // Custom center artwork renders cleanly without tonearm.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: WaveVinylDisc(
              size: 140,
              style: VinylDiscStyle.liquidGlass,
              showTonearm: false,
              centerArtwork: ColoredBox(color: Colors.indigo),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(ColoredBox), findsWidgets);
  });

  testWidgets('WaveformPlayer supports WaveformPlayerLayout.vinyl preset',
      (tester) async {
    final engine = FakeAudioEngine();
    addTearDown(engine.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: WaveformPlayer.url(
              'https://example.com/vinyl.mp3',
              engine: engine,
              waveform: const [0.2, 0.6, 0.9, 0.5, 0.3],
              layout: WaveformPlayerLayout.vinyl,
              vinylStyle: VinylDiscStyle.amberGold,
              title: 'Velvet Vinyl',
              subtitle: 'Amber 24K Edition',
              showSpeedButton: true,
              showLoopButton: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WaveVinylDisc), findsOneWidget);
    expect(find.text('Velvet Vinyl'), findsOneWidget);
    expect(find.text('Amber 24K Edition'), findsOneWidget);
  });

  testWidgets(
      'All 4 VinylLayoutStyle form factors respond cleanly across narrow and wide widths',
      (tester) async {
    final widths = <double>[165.0, 240.0, 360.0, 720.0];

    for (final layoutStyle in VinylLayoutStyle.values) {
      for (final width in widths) {
        // Horizontal banner is designed for >= 240dp; square/miniBar/turntable handle even 165dp.
        if (layoutStyle == VinylLayoutStyle.horizontal && width < 240.0) {
          continue;
        }
        final engine = FakeAudioEngine();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: width,
                    child: WaveformPlayer.url(
                      'https://example.com/responsive.mp3',
                      engine: engine,
                      waveform: const [0.2, 0.5, 0.9, 0.4, 0.7, 0.3],
                      layout: WaveformPlayerLayout.vinyl,
                      vinylStyle: VinylDiscStyle.emeraldSmoke,
                      vinylLayoutStyle: layoutStyle,
                      title: 'Responsive Vinyl Track Title',
                      subtitle: 'Collector Pressing Edition',
                      showSpeedButton: true,
                      showLoopButton: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(WaveVinylDisc), findsOneWidget);
        expect(tester.takeException(), isNull);
        await engine.dispose();
      }
    }
  });
}
