// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

void main() {
  group('WavePlayerTheme', () {
    test('copyWith, lerp, and equality work consistently', () {
      final light = WavePlayerTheme.light();
      final dark = WavePlayerTheme.dark();

      expect(light, isNot(equals(dark)));
      expect(light.copyWith(), equals(light));
      expect(light.lerp(dark, 0.0), equals(light));
      expect(light.lerp(dark, 1.0), equals(dark));

      final mid = light.lerp(dark, 0.5);
      expect(mid.borderRadius, light.borderRadius);
      expect(mid.activeWaveformColor, isNot(equals(light.activeWaveformColor)));
    });

    testWidgets('WavePlayerTheme.of resolves Scope > Extension > ColorScheme',
        (tester) async {
      final extTheme = WavePlayerTheme.light(primaryColor: Colors.purple);
      final scopeTheme = WavePlayerTheme.dark(primaryColor: Colors.orange);

      late WavePlayerTheme resolvedFromExt;
      late WavePlayerTheme resolvedFromScope;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light().copyWith(extensions: [extTheme]),
          home: Column(
            children: [
              Builder(
                builder: (context) {
                  resolvedFromExt = WavePlayerTheme.of(context);
                  return const SizedBox.shrink();
                },
              ),
              WavePlayerThemeScope(
                theme: scopeTheme,
                child: Builder(
                  builder: (context) {
                    resolvedFromScope = WavePlayerTheme.of(context);
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          ),
        ),
      );

      expect(resolvedFromExt, equals(extTheme));
      expect(resolvedFromScope, equals(scopeTheme));
    });
  });
}
