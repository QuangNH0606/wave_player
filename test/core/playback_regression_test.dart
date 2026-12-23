import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

import '../helpers/fake_audio_engine.dart';

const _a = WaveAudioSource.url('https://example.com/a.mp3', waveform: [0.5]);
const _b = WaveAudioSource.url('https://example.com/b.mp3', waveform: [0.5]);

void main() {
  late WaveAudioCoordinator coordinator;
  late FakeAudioEngine engine;

  WaveformPlayerController create({
    FakeAudioEngine? withEngine,
    void Function()? onCompleted,
    void Function(String)? onError,
  }) {
    final controller = WaveformPlayerController(
      initialSource: _a,
      engine: withEngine ?? engine,
      coordinator: coordinator,
      onCompleted: onCompleted,
      onError: onError,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  setUp(() {
    coordinator = WaveAudioCoordinator();
    engine = FakeAudioEngine(playCompletesOnStop: true);
  });

  test('play(), replay() and load(autoPlay) do not wait for the track to end',
      () async {
    final controller = create();
    await pumpEventQueue();

    const limit = Duration(seconds: 1);
    await controller.play().timeout(limit);
    expect(controller.isPlaying, isTrue);
    await controller.replay().timeout(limit);
    await controller.load(_b, autoPlay: true).timeout(limit);
    expect(controller.isPlaying, isTrue);
  });

  test('a failing play() still surfaces as an error', () async {
    engine.failPlay = true;
    final errors = <String>[];
    final controller = create(onError: errors.add);
    await pumpEventQueue();

    await controller.play();
    await pumpEventQueue();
    expect(controller.hasError, isTrue);
    expect(errors, hasLength(1));
    expect(coordinator.activePlayer(), isNull);

    // The engine going idle afterwards must not hide the error.
    engine.emitStatus(WavePlaybackStatus.idle);
    await pumpEventQueue();
    expect(controller.hasError, isTrue);
  });

  test('starting two players at once leaves only the last one playing',
      () async {
    final engines = List.generate(3, (_) => FakeAudioEngine());
    final players = [for (final e in engines) create(withEngine: e)];
    await pumpEventQueue();

    await players[0].play();
    unawaited(players[1].play());
    unawaited(players[2].play());
    await pumpEventQueue();

    expect(players.map((p) => p.isPlaying), [false, false, true]);
    expect(coordinator.activePlayer(), same(players[2]));
  });

  test('pause() right after play() wins', () async {
    final other = create(withEngine: FakeAudioEngine());
    final controller = create();
    await pumpEventQueue();
    await other.play();

    unawaited(controller.play());
    unawaited(controller.pause());
    await pumpEventQueue();
    expect(controller.isPlaying, isFalse);
    expect(engine.playCallCount, 0);
  });

  test('togglePlayPause() pauses while a playing track rebuffers', () async {
    final controller = create();
    await pumpEventQueue();
    await controller.play();
    await pumpEventQueue();
    engine.emitStatus(WavePlaybackStatus.buffering);
    await pumpEventQueue();

    final pauses = engine.pauseCallCount;
    await controller.togglePlayPause();
    expect(engine.pauseCallCount, pauses + 1);
    expect(controller.state.status, WavePlaybackStatus.paused);
  });

  test('onCompleted can start the next track', () async {
    late final WaveformPlayerController controller;
    controller = create(
      onCompleted: () => unawaited(controller.load(_b, autoPlay: true)),
    );
    await pumpEventQueue();
    await controller.play();
    engine.emitCompleted();
    await pumpEventQueue();

    expect(controller.state.source, _b);
    expect(controller.isPlaying, isTrue);
  });

  test('onCompleted can replay the same track', () async {
    var completions = 0;
    late final WaveformPlayerController controller;
    controller = create(onCompleted: () {
      if (++completions == 1) unawaited(controller.replay());
    });
    await pumpEventQueue();
    await controller.play();
    await pumpEventQueue();
    engine.emitCompleted();
    await pumpEventQueue();

    expect(completions, 1);
    expect(controller.isPlaying, isTrue);
  });

  test('switching tracks without autoPlay stops the previous one', () async {
    final controller = create();
    await pumpEventQueue();
    await controller.play();

    engine.loadDelay = const Duration(milliseconds: 5);
    final loading = controller.load(_b);
    engine
      ..emitStatus(WavePlaybackStatus.playing)
      ..emitPosition(const Duration(seconds: 9));
    await loading;
    await pumpEventQueue();

    expect(engine.pauseCallCount, 1);
    expect(controller.state.status, WavePlaybackStatus.ready);
    expect(controller.position, Duration.zero);
  });

  test('unregistering a playing controller notifies after the current task',
      () async {
    final controller = create();
    await pumpEventQueue();
    await controller.play();

    var notified = 0;
    coordinator
      ..addListener(() => notified++)
      ..unregister(controller);
    expect(notified, 0);
    await pumpEventQueue();
    expect(notified, 1);
  });

  test('equal URL sources with headers share a hash code', () {
    WaveAudioSource make() => WaveAudioSource.url(
          'https://example.com/a.mp3',
          headers: Map.of({'Authorization': 'token', 'X-Id': '1'}),
        );
    expect(make(), make());
    expect(make().hashCode, make().hashCode);
  });

  group('a stalled connection', () {
    testWidgets('is reported and retry resumes there', (tester) async {
      final errors = <String>[];
      final controller = create(onError: errors.add);
      await tester.pump();
      await controller.play();
      engine
        ..emitPosition(const Duration(seconds: 12))
        ..emitStatus(WavePlaybackStatus.buffering);
      await tester.pump();

      await tester.pump(const Duration(seconds: 15));
      // Slow, but still receiving audio.
      engine.emitBuffered(const Duration(seconds: 13));
      await tester.pump();
      await tester.pump(const Duration(seconds: 15));
      expect(controller.hasError, isFalse);

      await tester.pump(const Duration(seconds: 6));
      expect(controller.hasError, isTrue);
      expect(errors, hasLength(1));
      expect(engine.pauseCallCount, 1);

      await controller.retry();
      await tester.pump();
      expect(controller.isPlaying, isTrue);
      expect(engine.seekCalls.last, const Duration(seconds: 12));
      controller.dispose();
    });

    testWidgets('is not reported while paused', (tester) async {
      final controller = create();
      await tester.pump();
      await controller.play();
      engine.emitStatus(WavePlaybackStatus.buffering);
      await tester.pump();
      await controller.pause();
      await tester.pump(const Duration(minutes: 1));
      expect(controller.hasError, isFalse);
      controller.dispose();
    });

    testWidgets('keeps waiting without a timeout', (tester) async {
      final controller = WaveformPlayerController(
        initialSource: _a,
        engine: engine,
        coordinator: coordinator,
        stallTimeout: null,
      );
      await tester.pump();
      await controller.play();
      engine.emitStatus(WavePlaybackStatus.buffering);
      await tester.pump(const Duration(minutes: 1));
      expect(controller.isBuffering, isTrue);
      controller.dispose();
    });
  });
}
