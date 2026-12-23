// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

import '../helpers/fake_audio_engine.dart';

const _source = WaveAudioSource.url(
  'https://example.com/a.mp3',
  waveform: [0.2, 0.6, 0.9, 0.4],
);

void main() {
  late FakeAudioEngine engine;
  late WaveformPlayerController controller;

  setUp(() {
    engine = FakeAudioEngine(loadDuration: const Duration(minutes: 3));
    controller = WaveformPlayerController(
      engine: engine,
      coordinator: WaveAudioCoordinator(),
    );
  });

  Widget app(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('loading into an external controller never notifies during build',
      (tester) async {
    addTearDown(controller.dispose);
    var show = false;
    late StateSetter update;
    await tester.pumpWidget(
      app(
        Column(
          children: [
            // Listens to the shared controller from outside the rebuilt part.
            ListenableBuilder(
              listenable: controller,
              builder: (_, __) => Text(controller.state.status.name),
            ),
            StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return show
                    ? WaveformPlayer(source: _source, controller: controller)
                    : const SizedBox();
              },
            ),
          ],
        ),
      ),
    );

    update(() => show = true);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ready'), findsOneWidget);
  });

  testWidgets('position ticks update time without rebuilding the layout',
      (tester) async {
    addTearDown(controller.dispose);
    await controller.load(_source);
    await tester.pumpWidget(
      app(
        WaveformPlayer.controller(
          controller,
          layout: WaveformPlayerLayout.card,
          title: 'Track',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    final rebuilt = <Type>{};
    debugOnRebuildDirtyWidget = (e, _) => rebuilt.add(e.widget.runtimeType);
    engine.emitPosition(const Duration(seconds: 65));
    await tester.pump();
    await tester.pump();
    debugOnRebuildDirtyWidget = null;

    expect(find.text(WaveDurationText.format(const Duration(seconds: 65))),
        findsOneWidget);
    expect(rebuilt, contains(WaveformSlider));
    expect(rebuilt, isNot(contains(WavePlayButton)));
    expect(rebuilt, isNot(contains(WaveformPlayer)));
  });

  testWidgets('play button can pause a rebuffering track', (tester) async {
    addTearDown(controller.dispose);
    await controller.load(_source);
    await tester.pumpWidget(
      app(WaveformPlayer.controller(controller, showGlow: false)),
    );
    await controller.play();
    await tester.pump();
    engine.emitStatus(WavePlaybackStatus.buffering);
    await tester.pump();
    await tester.pump();
    expect(controller.state.isBuffering, isTrue);

    await tester.tap(find.byType(WavePlayButton));
    await tester.pump();
    expect(controller.state.status, WavePlaybackStatus.paused);
  });

  testWidgets('unmute restores the previous volume and skip icons match',
      (tester) async {
    addTearDown(controller.dispose);
    await controller.load(_source);
    await controller.setVolume(0.4);
    await tester.pumpWidget(
      app(
        WaveformPlayer.controller(
          controller,
          layout: WaveformPlayerLayout.studio,
          skipDuration: const Duration(seconds: 30),
          showSpeedButton: false,
          showSkipButtons: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byIcon(Icons.forward_30_rounded), findsOneWidget);
    await tester.tap(find.byTooltip('Mute'));
    await tester.pump();
    expect(engine.volume, 0.0);
    await tester.tap(find.byTooltip('Unmute'));
    await tester.pump();
    expect(engine.volume, 0.4);
  });

  test('formatSpeed never leaves a trailing dot', () {
    expect(WaveSpeedButton.formatSpeed(0.999), '1x');
    expect(WaveSpeedButton.formatSpeed(1.5), '1.5x');
    expect(WaveSpeedButton.formatSpeed(1.25), '1.25x');
    expect(WaveSpeedButton.formatSpeed(10), '10x');
  });
}
