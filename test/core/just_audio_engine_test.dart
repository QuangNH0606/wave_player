import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:wave_player/wave_player.dart';

import '../helpers/fake_just_audio_platform.dart';

const _a = WaveAudioSource.url('https://example.com/a.mp3', waveform: [0.5]);
const _b = WaveAudioSource.url('https://example.com/b.mp3', waveform: [0.5]);

/// Runs the controller on the real just_audio code; only its native side is
/// replaced.
void main() {
  late FakeJustAudioPlatform platform;
  late WaveAudioCoordinator coordinator;
  late List<String> errors;

  setUp(() {
    platform = FakeJustAudioPlatform.install();
    coordinator = WaveAudioCoordinator();
    errors = [];
  });

  (WaveformPlayerController, ja.AudioPlayer) create({
    WaveAudioSource? source,
    void Function()? onCompleted,
  }) {
    final player = ja.AudioPlayer(handleInterruptions: false);
    final controller = WaveformPlayerController(
      initialSource: source,
      engine: JustAudioEngine(player: player),
      coordinator: coordinator,
      onCompleted: onCompleted,
      onError: errors.add,
    );
    addTearDown(controller.dispose);
    return (controller, player);
  }

  Future<void> settle([int milliseconds = 120]) =>
      Future<void>.delayed(Duration(milliseconds: milliseconds));

  test('a failure during playback is reported and retry resumes there',
      () async {
    final (controller, player) = create();
    await controller.load(_a);
    await controller.seek(const Duration(seconds: 30));
    await controller.play();
    await settle();

    platform.players.last.fail();
    await settle();
    expect(controller.hasError, isTrue);
    expect(errors, hasLength(1));
    expect(player.playing, isFalse);
    expect(controller.position.inSeconds, 30);

    await controller.togglePlayPause();
    await settle();
    expect(controller.isPlaying, isTrue);
    expect(player.playing, isTrue);
    expect(player.processingState, ja.ProcessingState.ready);
    expect(player.position.inSeconds, 30);
  });

  test('loading the next track on completion does not start it', () async {
    late final WaveformPlayerController controller;
    final ja.AudioPlayer player;
    (controller, player) =
        create(onCompleted: () => unawaited(controller.load(_b)));
    await controller.load(_a);
    await controller.play();
    await settle();

    platform.players.last.complete();
    await settle(300);
    expect(controller.state.source, _b);
    expect(controller.state.status, WavePlaybackStatus.ready);
    expect(player.playing, isFalse);
  });

  test('pause immediately followed by play ends up playing', () async {
    final (controller, player) = create();
    await controller.load(_a);
    await controller.play();
    await settle();

    unawaited(controller.pause());
    unawaited(controller.play());
    await settle(300);
    expect(player.playing, isTrue);
    expect(controller.isPlaying, isTrue);
  });

  test('stop rewinds to the start without flashing a buffering state',
      () async {
    final (controller, player) = create();
    await controller.load(_a);
    await controller.seek(const Duration(seconds: 30));
    await controller.play();
    await settle();

    final statuses = <WavePlaybackStatus>{};
    controller.addListener(() => statuses.add(controller.state.status));
    await controller.stop();
    await settle();
    expect(controller.state.status, WavePlaybackStatus.ready);
    expect(controller.position, Duration.zero);
    expect(statuses, isNot(contains(WavePlaybackStatus.buffering)));

    await controller.play();
    await settle();
    expect(player.position.inSeconds, 0);
    expect(controller.position.inSeconds, 0);
  });

  group('while loading', () {
    test('play starts once the source is ready', () async {
      final (controller, player) = create(source: _a);
      await controller.play();
      await settle();
      expect(controller.isPlaying, isTrue);
      expect(player.playing, isTrue);
    });

    test('pause cancels autoPlay', () async {
      platform.loadGate = Completer<void>();
      final (controller, player) = create();
      final loading = controller.load(_a, autoPlay: true);
      await settle();
      await controller.pause();
      platform.loadGate!.complete();
      await loading;
      await settle();
      expect(controller.state.status, WavePlaybackStatus.ready);
      expect(player.playing, isFalse);
    });

    test('stopAll cancels autoPlay without an error', () async {
      platform.loadGate = Completer<void>();
      final (controller, player) = create();
      final loading = controller.load(_a, autoPlay: true);
      await settle();
      await coordinator.stopAll();
      platform.loadGate!.complete();
      await loading;
      await settle();
      expect(controller.state.status, WavePlaybackStatus.ready);
      expect(errors, isEmpty);
      expect(player.playing, isFalse);
    });

    test('seek is applied once the source is ready', () async {
      platform.loadGate = Completer<void>();
      final (controller, player) = create();
      final loading = controller.load(_a);
      await settle();
      await controller.seek(const Duration(seconds: 30));
      platform.loadGate!.complete();
      await loading;
      await settle();
      expect(controller.position.inSeconds, 30);
      expect(player.position.inSeconds, 30);
    });

    test('a failed load remembers that play was requested', () async {
      platform.failNextLoad = true;
      final (controller, _) = create(source: _a);
      await controller.play();
      await settle();
      expect(controller.hasError, isTrue);
      expect(errors, hasLength(1));

      await controller.retry();
      await settle();
      expect(controller.isPlaying, isTrue);
    });
  });

  test('a player resumed by the system takes playback focus back', () async {
    final (a, playerA) = create();
    final (b, playerB) = create();
    await a.load(_a);
    await b.load(_b);
    await a.play();
    await settle();

    // just_audio pauses and resumes by itself around a phone call.
    unawaited(playerA.pause());
    await settle();
    expect(a.isPlaying, isFalse);
    unawaited(playerA.play());
    await settle();
    expect(coordinator.activePlayer(), same(a));

    await b.play();
    await settle();
    expect(playerA.playing, isFalse);
    expect(playerB.playing, isTrue);
  });
}
