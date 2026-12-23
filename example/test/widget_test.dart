// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';
import 'package:wave_player_example/main.dart';

void main() {
  testWidgets('WavePlayerExampleApp renders showcase and toggles theme',
      (WidgetTester tester) async {
    await tester.pumpWidget(const WavePlayerExampleApp());
    await tester.pump();

    expect(find.text('Wave Player v1.0.0'), findsOneWidget);
    expect(find.byType(WaveformPlayer), findsWidgets);
    expect(find.byType(WaveVinylDisc), findsWidgets);
    expect(find.byType(WaveformSlider), findsWidgets);

    // Toggle light mode via AppBar button (app defaults to dark mode)
    await tester.tap(find.byIcon(Icons.light_mode_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);

    // Switch through floating Liquid Glass dock tabs cleanly
    await tester.tap(find.text('Players'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Midnight Synth Session'), findsOneWidget);

    await tester.tap(find.text('Waves'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Interactive Waveform Gallery'), findsOneWidget);

    await tester.tap(find.text('Voice'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('IOS 26 VOICE MESSAGES'), findsOneWidget);
  });
}
