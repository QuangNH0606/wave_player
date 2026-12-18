import 'package:flutter_test/flutter_test.dart';
import 'package:wave_player/wave_player.dart';

import '../helpers/fake_audio_engine.dart';

void main() {
  group('WaveAudioCoordinator', () {
    late WaveAudioCoordinator coordinator;

    setUp(() {
      coordinator = WaveAudioCoordinator();
    });

    test('pauses previous active player in the same exclusive group', () async {
      final engineA = FakeAudioEngine();
      final engineB = FakeAudioEngine();
      final a = WaveformPlayerController(
        initialSource: const WaveAudioSource.url('https://example.com/a.mp3'),
        engine: engineA,
        coordinator: coordinator,
      );
      final b = WaveformPlayerController(
        initialSource: const WaveAudioSource.url('https://example.com/b.mp3'),
        engine: engineB,
        coordinator: coordinator,
      );
      await pumpEventQueue();

      await a.play();
      expect(a.isPlaying, isTrue);
      expect(coordinator.activePlayer(), same(a));

      await b.play();
      expect(b.isPlaying, isTrue);
      expect(a.isPlaying, isFalse);
      expect(engineA.pauseCallCount, greaterThanOrEqualTo(1));
      expect(coordinator.activePlayer(), same(b));

      a.dispose();
      b.dispose();
      await engineA.dispose();
      await engineB.dispose();
    });

    test('allows simultaneous playback across distinct groups', () async {
      final engineA = FakeAudioEngine();
      final engineB = FakeAudioEngine();
      final a = WaveformPlayerController(
        initialSource: const WaveAudioSource.url('https://example.com/a.mp3'),
        playbackGroup: 'music',
        engine: engineA,
        coordinator: coordinator,
      );
      final b = WaveformPlayerController(
        initialSource: const WaveAudioSource.url('https://example.com/b.mp3'),
        playbackGroup: 'sfx',
        engine: engineB,
        coordinator: coordinator,
      );
      await pumpEventQueue();

      await a.play();
      await b.play();
      expect(a.isPlaying, isTrue);
      expect(b.isPlaying, isTrue);

      await coordinator.pauseAll();
      expect(a.isPlaying, isFalse);
      expect(b.isPlaying, isFalse);

      coordinator.reset();
      expect(coordinator.hasActivePlayer, isFalse);

      // Coordinator remains usable after reset().
      await a.play();
      expect(a.isPlaying, isTrue);

      a.dispose();
      b.dispose();
      await engineA.dispose();
      await engineB.dispose();
    });
  });

  group('WaveformPlayerController', () {
    late WaveAudioCoordinator coordinator;

    setUp(() {
      coordinator = WaveAudioCoordinator();
    });

    test('loads source with precomputed waveform and supports autoPlay',
        () async {
      final engine = FakeAudioEngine(
        loadDuration: const Duration(seconds: 90),
      );
      final playingEvents = <bool>[];
      final controller = WaveformPlayerController(
        initialSource: const WaveAudioSource.url(
          'https://example.com/track.mp3',
          waveform: [0.2, 0.8, 0.5],
        ),
        autoPlay: true,
        engine: engine,
        coordinator: coordinator,
        onPlayingChanged: playingEvents.add,
      );

      // Precomputed peaks are available synchronously without extraction wait.
      expect(controller.waveform, equals([0.2, 0.8, 0.5]));
      await pumpEventQueue();

      expect(controller.isPlaying, isTrue);
      expect(controller.duration, const Duration(seconds: 90));
      expect(playingEvents, contains(true));

      controller.dispose();
      await engine.dispose();
    });

    test('handles completion cleanly, fires onCompleted, and releases focus',
        () async {
      final engine = FakeAudioEngine(loadDuration: const Duration(seconds: 10));
      var completedCount = 0;
      final controller = WaveformPlayerController(
        initialSource: const WaveAudioSource.url('https://example.com/end.mp3'),
        engine: engine,
        coordinator: coordinator,
        onCompleted: () => completedCount++,
      );
      await pumpEventQueue();

      await controller.play();
      expect(controller.isPlaying, isTrue);

      engine.emitCompleted();
      await pumpEventQueue();

      expect(completedCount, 1);
      expect(controller.isPlaying, isFalse);
      expect(controller.position, Duration.zero);
      expect(coordinator.activePlayer(), isNull);

      controller.dispose();
      await engine.dispose();
    });

    test('guards against stale async load race conditions', () async {
      final engine = FakeAudioEngine(
        loadDelay: const Duration(milliseconds: 25),
        loadDuration: const Duration(seconds: 30),
      );
      final controller = WaveformPlayerController(
        engine: engine,
        coordinator: coordinator,
      );

      final first = controller.load(
        const WaveAudioSource.url('https://example.com/old.mp3'),
      );
      final second = controller.load(
        const WaveAudioSource.url('https://example.com/new.mp3'),
      );
      await Future.wait([first, second]);

      expect(
        controller.state.source,
        const WaveAudioSource.url('https://example.com/new.mp3'),
      );
      expect(controller.state.status, WavePlaybackStatus.ready);

      controller.dispose();
      await engine.dispose();
    });

    test('recovers cleanly from error via retry()', () async {
      final engine = FakeAudioEngine(failNextLoad: true);
      final errors = <String>[];
      final controller = WaveformPlayerController(
        initialSource:
            const WaveAudioSource.url('https://example.com/flaky.mp3'),
        engine: engine,
        coordinator: coordinator,
        onError: errors.add,
      );
      await pumpEventQueue();

      expect(controller.hasError, isTrue);
      expect(errors, hasLength(1));

      await controller.retry();
      expect(controller.hasError, isFalse);
      expect(controller.state.status, WavePlaybackStatus.ready);

      controller.dispose();
      await engine.dispose();
    });

    test('scrubbing suppresses engine position ticks until endScrub()',
        () async {
      final engine =
          FakeAudioEngine(loadDuration: const Duration(seconds: 100));
      final controller = WaveformPlayerController(
        initialSource:
            const WaveAudioSource.url('https://example.com/scrub.mp3'),
        engine: engine,
        coordinator: coordinator,
      );
      await pumpEventQueue();

      controller.beginScrub();
      controller.updateScrub(const Duration(seconds: 40));
      engine.emitPosition(const Duration(seconds: 5));
      await pumpEventQueue();
      expect(controller.position, const Duration(seconds: 40));

      await controller.endScrub(const Duration(seconds: 50));
      expect(controller.position, const Duration(seconds: 50));
      expect(engine.seekCalls.last, const Duration(seconds: 50));

      await controller.setSpeed(1.5);
      await controller.setVolume(0.5);
      await controller.setLoopMode(WaveLoopMode.one);
      expect(controller.speed, 1.5);
      expect(controller.volume, 0.5);
      expect(controller.loopMode, WaveLoopMode.one);

      await controller.seekBy(const Duration(seconds: 10));
      expect(controller.position, const Duration(seconds: 60));

      await controller.stop();
      expect(controller.position, Duration.zero);

      controller.dispose();
      await engine.dispose();
    });

    test(
        'CompositeWaveformExtractor completes cold cache and coalesces concurrent calls',
        () async {
      final extractor = CompositeWaveformExtractor(cache: WaveformCache());
      const source = WaveAudioSource.url('https://example.com/midnight.mp3');

      final results = await Future.wait([
        extractor.extract(source, targetSamples: 64),
        extractor.extract(source, targetSamples: 64),
      ]).timeout(const Duration(seconds: 3));

      expect(results[0], hasLength(64));
      expect(results[1], hasLength(64));
      expect(results[0], equals(results[1]));
    });

    test('falls back to deterministic waveform when custom extractor throws',
        () async {
      final engine = FakeAudioEngine();
      final controller = WaveformPlayerController(
        engine: engine,
        extractor: _ThrowingExtractor(),
        coordinator: coordinator,
      );

      await controller.load(
        const WaveAudioSource.url('https://example.com/fallback.mp3'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(controller.state.isExtractingWaveform, isFalse);
      expect(controller.waveform, isNotEmpty);

      controller.dispose();
      await engine.dispose();
    });
  });
}

class _ThrowingExtractor implements WaveformExtractor {
  @override
  Future<List<double>?> extract(
    WaveAudioSource source, {
    int targetSamples = CompositeWaveformExtractor.defaultSampleCount,
  }) async {
    throw StateError('Simulated extractor failure');
  }
}
