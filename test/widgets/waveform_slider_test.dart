// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

void main() {
  group('WaveformSlider & WaveformPainter', () {
    final samples = List<double>.generate(40, (i) => ((i % 10) + 1) / 10);

    test('WaveformGeometry converts dx <-> progress accurately in LTR and RTL',
        () {
      final geom = WaveformGeometry.compute(
        size: const Size(200, 40),
        barCount: 20,
        barWidth: 4,
        barSpacing: 2,
      );

      expect(geom.dxToProgress(geom.startX, isRtl: false), 0.0);
      expect(
        geom.dxToProgress(geom.startX + geom.totalWidth, isRtl: false),
        1.0,
      );
      expect(geom.dxToProgress(geom.startX, isRtl: true), 1.0);
      expect(
        geom.dxToProgress(geom.startX + geom.totalWidth, isRtl: true),
        0.0,
      );
    });

    test('WaveformPainter.shouldRepaint detects color and sample updates', () {
      WaveformPainter makePainter({
        Color active = Colors.blue,
        List<double>? data,
        List<Color>? gradient,
      }) {
        return WaveformPainter(
          samples: data ?? const [0.2, 0.8],
          progress: 0.5,
          bufferedProgress: 0.7,
          activeColor: active,
          activeGradientColors: gradient,
          inactiveColor: Colors.grey,
          bufferedColor: Colors.lightBlue,
          thumbColor: Colors.blue,
          thumbCenterColor: Colors.white,
          thumbSize: 14,
          thumbScale: 1,
          thumbShape: ThumbShape.circle,
          waveformStyle: WaveformStyle.bars,
          barWidth: 3,
          barSpacing: 2,
          barRadius: 2,
          minBarHeight: 4,
          animationProgress: 1,
          isRtl: false,
        );
      }

      final base = makePainter();
      expect(base.shouldRepaint(makePainter()), isFalse);
      expect(base.shouldRepaint(makePainter(active: Colors.red)), isTrue);
      expect(base.shouldRepaint(makePainter(data: const [0.9, 0.1])), isTrue);
      expect(
        base.shouldRepaint(
          makePainter(gradient: const [Colors.orange, Colors.pink]),
        ),
        isTrue,
      );
    });

    testWidgets('supports tap-to-seek, horizontal drag, and all styles',
        (tester) async {
      double? lastChanged;
      double? lastCommitted;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 240,
                child: WaveformSlider(
                  value: 0,
                  max: 1000,
                  bufferedValue: 600,
                  samples: samples,
                  waveformStyle: WaveformStyle.mirrored,
                  thumbShape: ThumbShape.roundedBar,
                  enableHaptics: false,
                  onChanged: (v) => lastChanged = v,
                  onChangeEnd: (v) => lastCommitted = v,
                ),
              ),
            ),
          ),
        ),
      );

      final sliderFinder = find.byType(WaveformSlider);
      final center = tester.getCenter(sliderFinder);

      // Tap center -> ~500ms
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      expect(lastChanged, closeTo(500, 35));
      expect(lastCommitted, closeTo(500, 35));

      // Horizontal drag right -> increases value and commits cleanly.
      await tester.drag(sliderFinder, const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(lastCommitted, greaterThan(500));

      // Verify remaining styles paint without error.
      for (final style in WaveformStyle.values) {
        for (final shape in ThumbShape.values) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 200,
                  child: WaveformSlider(
                    value: 250,
                    max: 1000,
                    samples: samples,
                    waveformStyle: style,
                    thumbShape: shape,
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
        }
      }
    });

    testWidgets('supports keyboard ArrowRight, End, Home, and Space',
        (tester) async {
      var currentValue = 200.0;
      var toggled = 0;
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SizedBox(
                  width: 200,
                  child: WaveformSlider(
                    value: currentValue,
                    max: 1000,
                    samples: samples,
                    focusNode: focusNode,
                    keyboardStepFraction: 0.1,
                    enableHaptics: false,
                    onChanged: (v) => setState(() => currentValue = v),
                    onChangeEnd: (v) => setState(() => currentValue = v),
                    onTogglePlayPause: () => toggled++,
                  ),
                );
              },
            ),
          ),
        ),
      );

      focusNode.requestFocus();
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(currentValue, closeTo(300, 1));

      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(currentValue, 1000);

      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(currentValue, 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(toggled, 1);
    });
  });
}
