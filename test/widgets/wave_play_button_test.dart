// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

void main() {
  group('WavePlayButton', () {
    testWidgets('supports providing only playIcon without null-check crash',
        (tester) async {
      var isPlaying = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return WavePlayButton(
                  isPlaying: isPlaying,
                  playIcon:
                      const Icon(Icons.play_circle, key: Key('custom_play')),
                  showGlow: false,
                  onPressed: () => setState(() => isPlaying = !isPlaying),
                );
              },
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('custom_play')), findsOneWidget);

      await tester.tap(find.byType(WavePlayButton));
      await tester.pumpAndSettle();

      // Falls back safely to default Material pause icon when pauseIcon is null.
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    });

    testWidgets('shows loading spinner and error retry action', (tester) async {
      var retried = false;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: WavePlayButton(
              isPlaying: false,
              isLoading: true,
              showGlow: false,
            ),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WavePlayButton(
              isPlaying: false,
              hasError: true,
              showGlow: false,
              onRetry: () => retried = true,
            ),
          ),
        ),
      );
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);

      await tester.tap(find.byType(WavePlayButton));
      await tester.pump();
      expect(retried, isTrue);
    });

    testWidgets('uses morphing AnimatedIcon and WaveButtonGlow by default',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: WavePlayButton(isPlaying: false),
          ),
        ),
      );

      expect(find.byType(AnimatedIcon), findsOneWidget);
      expect(find.byType(WaveButtonGlow), findsOneWidget);
    });
  });
}
