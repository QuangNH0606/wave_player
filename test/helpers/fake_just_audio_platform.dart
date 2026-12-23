import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Native side of just_audio, so tests can run its real Dart code.
///
/// The order of events and replies follows just_audio's Android player.
class FakeJustAudioPlatform extends JustAudioPlatform
    with MockPlatformInterfaceMixin {
  /// Installs a fresh platform for the current test.
  static FakeJustAudioPlatform install() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.ryanheise.audio_session'),
      (_) async => null,
    );
    final platform = FakeJustAudioPlatform();
    JustAudioPlatform.instance = platform;
    return platform;
  }

  final List<FakeNativePlayer> players = [];

  /// When set, loading waits for this to complete.
  Completer<void>? loadGate;

  /// Makes the next load fail.
  bool failNextLoad = false;

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    final player = FakeNativePlayer(request.id, this);
    players.add(player);
    return player;
  }

  @override
  Future<DisposePlayerResponse> disposePlayer(
    DisposePlayerRequest request,
  ) async =>
      DisposePlayerResponse();

  @override
  Future<DisposeAllPlayersResponse> disposeAllPlayers(
    DisposeAllPlayersRequest request,
  ) async =>
      DisposeAllPlayersResponse();
}

/// One native player created by [FakeJustAudioPlatform].
class FakeNativePlayer extends AudioPlayerPlatform {
  FakeNativePlayer(super.id, this._platform);

  static const Duration duration = Duration(seconds: 60);

  final FakeJustAudioPlatform _platform;
  final _events = StreamController<PlaybackEventMessage>();
  var _state = ProcessingStateMessage.idle;
  Duration _position = Duration.zero;
  Completer<void>? _playing;

  void _emit({int? errorCode, String? errorMessage}) {
    _events.add(
      PlaybackEventMessage(
        processingState: _state,
        updateTime: DateTime.now(),
        updatePosition: _position,
        bufferedPosition: _position,
        duration: duration,
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
        errorCode: errorCode,
        errorMessage: errorMessage,
      ),
    );
  }

  void _finishPlaying() {
    if (_playing?.isCompleted == false) _playing!.complete();
  }

  /// Plays the track to its end.
  void complete() {
    _position = duration;
    _state = ProcessingStateMessage.completed;
    _emit();
    _finishPlaying();
  }

  /// Breaks playback the way a dropped connection does.
  void fail() {
    _position = Duration.zero;
    _state = ProcessingStateMessage.idle;
    _events.addError(PlatformException(code: '0', message: 'network lost'));
    _emit(errorCode: 0, errorMessage: 'network lost');
  }

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  @override
  Stream<PlayerDataMessage> get playerDataMessageStream => const Stream.empty();

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    _state = ProcessingStateMessage.loading;
    _emit();
    await _platform.loadGate?.future;
    if (_platform.failNextLoad) {
      _platform.failNextLoad = false;
      throw PlatformException(code: '0', message: 'cannot load');
    }
    _position = request.initialPosition ?? Duration.zero;
    _state = ProcessingStateMessage.ready;
    _emit();
    await _reply();
    return LoadResponse(duration: duration);
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async {
    _playing = Completer<void>();
    await _playing!.future;
    return PlayResponse();
  }

  @override
  Future<PauseResponse> pause(PauseRequest request) async {
    _finishPlaying();
    await _reply(30);
    return PauseResponse();
  }

  @override
  Future<SeekResponse> seek(SeekRequest request) async {
    _position = request.position ?? Duration.zero;
    _state = ProcessingStateMessage.buffering;
    _emit();
    await _reply();
    _state = ProcessingStateMessage.ready;
    _emit();
    await _reply();
    return SeekResponse();
  }

  Future<void> _reply([int milliseconds = 2]) =>
      Future<void>.delayed(Duration(milliseconds: milliseconds));

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async =>
      SetVolumeResponse();

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async =>
      SetSpeedResponse();

  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async =>
      SetPitchResponse();

  @override
  Future<SetSkipSilenceResponse> setSkipSilence(
    SetSkipSilenceRequest request,
  ) async =>
      SetSkipSilenceResponse();

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async =>
      SetLoopModeResponse();

  @override
  Future<SetShuffleModeResponse> setShuffleMode(
    SetShuffleModeRequest request,
  ) async =>
      SetShuffleModeResponse();

  @override
  Future<SetShuffleOrderResponse> setShuffleOrder(
    SetShuffleOrderRequest request,
  ) async =>
      SetShuffleOrderResponse();

  @override
  Future<SetAndroidAudioAttributesResponse> setAndroidAudioAttributes(
    SetAndroidAudioAttributesRequest request,
  ) async =>
      SetAndroidAudioAttributesResponse();

  @override
  Future<DisposeResponse> dispose(DisposeRequest request) async =>
      DisposeResponse();
}
