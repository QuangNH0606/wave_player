// TODO: migrate to material_ui once the minimum Flutter version is >=3.47.
// ignore_for_file: deprecated_member_use

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

import '../helpers/fake_audio_engine.dart';

const _source = WaveAudioSource.url(
  'https://example.com/a.mp3',
  waveform: [0.2, 0.6, 0.9, 0.4],
);

Widget _app(Widget child, {bool reduceMotion = false, double textScale = 1}) =>
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduceMotion,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(body: Center(child: child)),
        ),
      ),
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

  Future<TestGesture> startDrag(WidgetTester tester) async {
    final gesture = await tester
        .startGesture(tester.getCenter(find.byType(WaveformSlider)));
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    expect(controller.isScrubbing, isTrue);
    return gesture;
  }

  Widget customBuilder(
    BuildContext context,
    WaveformPlayerController ctrl,
    WavePlayerState state,
  ) =>
      WaveformSlider(
        value: state.position.inMilliseconds.toDouble(),
        max: state.duration.inMilliseconds.toDouble(),
        samples: state.waveform,
        onChangeStart: ctrl.beginScrub,
        onChanged: (ms) => ctrl.updateScrub(Duration(milliseconds: ms.round())),
        onChangeEnd: (ms) => ctrl.endScrub(Duration(milliseconds: ms.round())),
      );

  for (final custom in [false, true]) {
    testWidgets(
        'removing the player mid-drag does not freeze the controller '
        '(custom builder: $custom)', (tester) async {
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          WaveformPlayer(
            source: _source,
            controller: controller,
            builder: custom ? customBuilder : null,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final gesture = await startDrag(tester);

      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pump();
      expect(controller.isScrubbing, isFalse);

      engine.emitPosition(const Duration(seconds: 170));
      await tester.pump();
      expect(controller.position, const Duration(seconds: 170));
      await gesture.up();
    });
  }

  testWidgets('a standalone slider removed mid-drag ends the scrub',
      (tester) async {
    addTearDown(controller.dispose);
    await controller.load(_source);
    await tester.pumpWidget(
      _app(
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (_, state, __) => WaveformSlider(
            value: state.position.inMilliseconds.toDouble(),
            max: state.duration.inMilliseconds.toDouble(),
            samples: state.waveform,
            onChangeStart: controller.beginScrub,
            onChanged: (ms) =>
                controller.updateScrub(Duration(milliseconds: ms.round())),
            onChangeEnd: (ms) =>
                controller.endScrub(Duration(milliseconds: ms.round())),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final gesture = await startDrag(tester);

    await tester.pumpWidget(_app(const SizedBox()));
    await tester.pump();
    expect(controller.isScrubbing, isFalse);
    expect(engine.seekCalls, hasLength(1));
    await gesture.up();
    expect(engine.seekCalls, hasLength(1));
  });

  testWidgets('a track change mid-drag ignores the rest of the gesture',
      (tester) async {
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(WaveformPlayer(source: _source, controller: controller)),
    );
    await tester.pumpAndSettle();
    final gesture = await startDrag(tester);

    await controller.load(
      const WaveAudioSource.url('https://example.com/b.mp3', waveform: [0.5]),
    );
    await tester.pump();
    await gesture.moveBy(const Offset(20, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.position, Duration.zero);
    expect(engine.seekCalls, isEmpty);
  });

  testWidgets('an engine passed to the widget is paused on removal',
      (tester) async {
    controller.dispose();
    engine.disposed = false;
    final own = FakeAudioEngine();
    await tester.pumpWidget(
      _app(WaveformPlayer(source: _source, engine: own, autoPlay: true)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(own.playCallCount, 1);

    await tester.pumpWidget(_app(const SizedBox()));
    await tester.pump();
    expect(own.pauseCallCount, 1);
    expect(own.disposed, isFalse);
  });

  testWidgets('screen readers only get increase and decrease', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        WaveformSlider(
          value: 30,
          max: 180,
          samples: const [0.5, 0.8],
          onChanged: (_) {},
        ),
      ),
    );
    final data = tester
        .getSemantics(find.bySemanticsLabel(RegExp('.+')).first)
        .getSemanticsData();
    expect(data.hasAction(SemanticsAction.increase), isTrue);
    expect(data.hasAction(SemanticsAction.decrease), isTrue);
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    expect(data.hasAction(SemanticsAction.scrollLeft), isFalse);
    semantics.dispose();
  });

  testWidgets('holding Space toggles playback once', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    var toggles = 0;
    await tester.pumpWidget(
      _app(
        WaveformSlider(
          value: 0,
          max: 100,
          samples: const [0.5],
          focusNode: focusNode,
          onChanged: (_) {},
          onTogglePlayPause: () => toggles++,
        ),
      ),
    );
    focusNode.requestFocus();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    for (var i = 0; i < 5; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    expect(toggles, 1);
  });

  testWidgets('the tooltip fits long timestamps and large text',
      (tester) async {
    await tester.pumpWidget(
      _app(
        WaveformSlider(
          value: 0,
          max: const Duration(hours: 2).inMilliseconds.toDouble(),
          samples: const [0.5, 0.8],
          onChanged: (_) {},
        ),
        textScale: 2,
      ),
    );
    final rect = tester.getRect(find.byType(WaveformSlider));
    final gesture =
        await tester.startGesture(rect.centerRight - const Offset(5, 0));
    await gesture.moveBy(const Offset(-30, 0));
    await gesture.moveBy(const Offset(28, 0));
    await tester.pump(const Duration(milliseconds: 200));

    final label = find.descendant(
      of: find.byType(WaveformSlider),
      matching: find.byType(Text),
    );
    final paragraph = tester.renderObject<RenderBox>(label);
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)),
    );
    expect(tester.getRect(label).right, lessThanOrEqualTo(rect.right));
    await gesture.up();
  });

  testWidgets('the speed button keeps its size with large text',
      (tester) async {
    addTearDown(controller.dispose);
    await controller.setSpeed(1.25);
    await tester.pumpWidget(
      _app(
        WaveformPlayer(
          source: _source,
          controller: controller,
          layout: WaveformPlayerLayout.card,
          showSpeedButton: true,
        ),
        textScale: 2,
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byType(WaveSpeedButton);
    expect(tester.getRect(button).height, lessThan(44));
    expect(tester.takeException(), isNull);
  });

  group('reduced motion', () {
    testWidgets('stops the glow and follows the setting', (tester) async {
      Widget glow({required bool reduceMotion}) => _app(
            const WaveButtonGlow(child: SizedBox.square(dimension: 40)),
            reduceMotion: reduceMotion,
          );
      await tester.pumpWidget(glow(reduceMotion: true));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(glow(reduceMotion: false));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpWidget(glow(reduceMotion: true));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('keeps the vinyl still while playing', (tester) async {
      await tester.pumpWidget(
        _app(
          const WaveVinylDisc(isPlaying: true, size: 160),
          reduceMotion: true,
        ),
      );
      // The tonearm may still settle onto the record.
      await tester.pump();
      for (var i = 0; i < 300; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  test('a rewritten file gets a new waveform', () async {
    final directory = Directory.systemTemp.createTempSync('wave_player_test');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/note.wav');
    final extractor = CompositeWaveformExtractor();
    final source = WaveAudioSource.file(file.path);

    file.writeAsBytesSync(_wav(4000, (i) => i < 2000 ? 20000 : 1000));
    final first = await extractor.extract(source);
    expect(first.first, greaterThan(first.last));

    file.writeAsBytesSync(_wav(6000, (i) => i < 3000 ? 1000 : 20000));
    final second = await extractor.extract(source);
    expect(second.first, lessThan(second.last));
  });
}

/// Mono 16-bit WAV whose samples alternate between plus and minus [level].
Uint8List _wav(int samples, int Function(int index) level) {
  final data = ByteData(44 + samples * 2);
  void ascii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      data.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + samples * 2, Endian.little);
  ascii(8, 'WAVEfmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, 8000, Endian.little)
    ..setUint32(28, 16000, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, samples * 2, Endian.little);
  for (var i = 0; i < samples; i++) {
    data.setInt16(44 + i * 2, i.isEven ? level(i) : -level(i), Endian.little);
  }
  return data.buffer.asUint8List();
}
