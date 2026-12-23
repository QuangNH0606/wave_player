// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

void main() {
  group('WaveDurationText', () {
    test('formats sub-hour and multi-hour durations accurately', () {
      expect(WaveDurationText.format(const Duration(seconds: 65)), '01:05');
      expect(
        WaveDurationText.format(
            const Duration(hours: 1, minutes: 5, seconds: 9)),
        '01:05:09',
      );
      expect(
        WaveDurationText.format(const Duration(seconds: -10)),
        '00:00',
      );
    });

    testWidgets(
        'renders elapsed, total, elapsedAndTotal, remaining, and loading',
        (tester) async {
      const pos = Duration(minutes: 1, seconds: 20);
      const dur = Duration(hours: 1, minutes: 5, seconds: 30);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                WaveDurationText(
                  position: Duration.zero,
                  duration: Duration.zero,
                  isLoading: true,
                ),
                WaveDurationText(
                  position: pos,
                  duration: dur,
                  mode: WaveDurationDisplayMode.elapsedAndTotal,
                ),
                WaveDurationText(
                  position: pos,
                  duration: dur,
                  mode: WaveDurationDisplayMode.remaining,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('--:--'), findsOneWidget);
      expect(find.text('00:01:20 / 01:05:30'), findsOneWidget);
      expect(find.text('-01:04:10'), findsOneWidget);
    });
  });
}
