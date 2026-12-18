import 'dart:async';

import 'package:flutter/foundation.dart';

/// Interface implemented by playback controllers registered with
/// [WaveAudioCoordinator].
abstract interface class CoordinatedPlayback {
  /// Whether this player is currently playing audio.
  bool get isPlaying;

  /// Pauses playback when another exclusive player in the same group starts.
  Future<void> pause();

  /// Stops playback and resets position.
  Future<void> stop();
}

/// Coordinates audio playback across multiple `WaveformPlayerController`
/// instances.
///
/// By default, controllers in the same playback group ([defaultGroup]) run in
/// exclusive mode: starting one player automatically pauses any other active
/// player in that group.
///
/// Use [WaveAudioCoordinator.instance] for app-wide coordination, or create a
/// dedicated instance via [WaveAudioCoordinator()] for scoped groups or tests.
class WaveAudioCoordinator extends ChangeNotifier {
  /// Creates an independent [WaveAudioCoordinator] instance.
  WaveAudioCoordinator();

  /// Default group identifier for exclusive playback coordination.
  static const String defaultGroup = 'default';

  /// Global shared coordinator used when no custom coordinator is supplied.
  static final WaveAudioCoordinator instance = WaveAudioCoordinator();

  final Map<String, CoordinatedPlayback> _activeByGroup = {};
  final Set<CoordinatedPlayback> _registered = {};

  /// Returns the currently active player in [group], or `null` if none.
  CoordinatedPlayback? activePlayer([String group = defaultGroup]) =>
      _activeByGroup[group];

  /// Whether any coordinated player is currently marked active.
  bool get hasActivePlayer => _activeByGroup.isNotEmpty;

  /// Registers [player] so it can participate in [pauseAll] and [stopAll].
  void register(CoordinatedPlayback player) {
    _registered.add(player);
  }

  /// Unregisters [player] and clears it from any active group.
  void unregister(CoordinatedPlayback player) {
    _registered.remove(player);
    var changed = false;
    _activeByGroup.removeWhere((_, active) {
      if (identical(active, player)) {
        changed = true;
        return true;
      }
      return false;
    });
    if (changed) {
      notifyListeners();
    }
  }

  /// Requests playback focus for [player] within [group].
  ///
  /// When [exclusive] is `true`, any other currently active player in [group]
  /// is paused first.
  Future<void> requestFocus(
    CoordinatedPlayback player, {
    String group = defaultGroup,
    bool exclusive = true,
  }) async {
    _registered.add(player);

    if (exclusive) {
      final previous = _activeByGroup[group];
      if (previous != null && !identical(previous, player)) {
        try {
          await previous.pause();
        } catch (_) {
          // Ignore errors from a disposed or failing peer player.
        }
      }
      _activeByGroup[group] = player;
      notifyListeners();
    }
  }

  /// Releases playback focus held by [player] in [group].
  void releaseFocus(
    CoordinatedPlayback player, {
    String group = defaultGroup,
  }) {
    if (identical(_activeByGroup[group], player)) {
      _activeByGroup.remove(group);
      notifyListeners();
    }
  }

  /// Pauses all active and registered players managed by this coordinator.
  Future<void> pauseAll() async {
    final targets = <CoordinatedPlayback>{
      ..._activeByGroup.values,
      ..._registered.where((p) => p.isPlaying),
    };
    _activeByGroup.clear();
    for (final player in targets) {
      try {
        await player.pause();
      } catch (_) {
        // Ignore errors from disposed players.
      }
    }
    notifyListeners();
  }

  /// Stops all active and registered players managed by this coordinator.
  Future<void> stopAll() async {
    final targets = <CoordinatedPlayback>{
      ..._activeByGroup.values,
      ..._registered,
    };
    _activeByGroup.clear();
    for (final player in targets) {
      try {
        await player.stop();
      } catch (_) {
        // Ignore errors from disposed players.
      }
    }
    notifyListeners();
  }

  /// Clears all internal tracking without permanently closing the coordinator.
  ///
  /// Safe to call in tests or during app logout.
  void reset() {
    _activeByGroup.clear();
    _registered.clear();
    notifyListeners();
  }
}
