// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

import '../helpers/fake_audio_engine.dart';

void main() {
  group('WaveformPlayer widget', () {
    testWidgets(
        'supports autoPlay, completion callback, speed button, and presets',
        (tester) async {
      final engine = FakeAudioEngine(loadDuration: const Duration(seconds: 30));
      final coordinator = WaveAudioCoordinator();
      var completed = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WaveformPlayer.url(
              'https://example.com/song.mp3',
              waveform: const [0.2, 0.6, 0.9, 0.4, 0.7],
              autoPlay: true,
              engine: engine,
              coordinator: coordinator,
              layout: WaveformPlayerLayout.card,
              title: 'Demo Track',
              subtitle: 'Unit Test',
              showSpeedButton: true,
              showGlow: false,
              onCompleted: () => completed++,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Demo Track'), findsOneWidget);
      expect(find.text('Unit Test'), findsOneWidget);
      expect(find.text('1x'), findsOneWidget);
      expect(engine.playCallCount, 1);

      // Cycle playback speed via WaveSpeedButton
      await tester.tap(find.text('1x'));
      await tester.pump();
      expect(find.text('1.25x'), findsOneWidget);
      expect(engine.speed, 1.25);

      // Trigger track completion
      engine.emitCompleted();
      await tester.pump(const Duration(milliseconds: 350));
      expect(completed, 1);

      await engine.dispose();
    });

    testWidgets('displays error banner and recovers when tapping Retry',
        (tester) async {
      final engine = FakeAudioEngine(failNextLoad: true);
      final coordinator = WaveAudioCoordinator();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WaveformPlayer.url(
              'https://example.com/broken.mp3',
              waveform: const [0.3, 0.5, 0.8],
              engine: engine,
              coordinator: coordinator,
              layout: WaveformPlayerLayout.chatBubble,
              showGlow: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsNothing);
      expect(find.byType(WaveformSlider), findsOneWidget);

      await engine.dispose();
    });

    testWidgets('supports custom builder layout with external controller',
        (tester) async {
      final engine = FakeAudioEngine(loadDuration: const Duration(seconds: 45));
      final coordinator = WaveAudioCoordinator();
      final controller = WaveformPlayerController(
        initialSource: const WaveAudioSource.url(
          'https://example.com/custom.mp3',
          waveform: [0.4, 0.8],
        ),
        engine: engine,
        coordinator: coordinator,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WaveformPlayer.controller(
              controller,
              builder: (context, ctrl, state) {
                return Text(
                    'Custom:${state.status.name}:${state.duration.inSeconds}');
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Custom:ready:45'), findsOneWidget);

      controller.dispose();
      await engine.dispose();
    });
  });
}
