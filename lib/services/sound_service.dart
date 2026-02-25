import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/utils/app_logger.dart';

class SoundService {
  bool _enabled = true;

  bool get enabled => _enabled;
  void setEnabled(bool value) => _enabled = value;

  final _buttonTap = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  final _timerTick = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  final _timerComplete = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  final _breakStart = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  final _breakEnd = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  final _buildingPlaced = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  final _levelUp = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  final _xpEarned = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  final _streakMilestone = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  final _ambientRain = AudioPlayer()..setPlayerMode(PlayerMode.mediaPlayer);

  Future<void> initialize() async {
    // Pre-set sources so first playback is instant.
    await Future.wait([
      _buttonTap.setSource(AssetSource('sounds/button_tap.wav')),
      _timerTick.setSource(AssetSource('sounds/timer_tick.wav')),
      _timerComplete.setSource(AssetSource('sounds/timer_complete.wav')),
      _breakStart.setSource(AssetSource('sounds/break_start.wav')),
      _breakEnd.setSource(AssetSource('sounds/break_end.wav')),
      _buildingPlaced.setSource(AssetSource('sounds/building_placed.wav')),
      _levelUp.setSource(AssetSource('sounds/level_up.wav')),
      _xpEarned.setSource(AssetSource('sounds/xp_earned.wav')),
      _streakMilestone.setSource(AssetSource('sounds/streak_milestone.wav')),
    ]);
  }

  Future<void> _play(AudioPlayer player) async {
    if (!_enabled) return;
    try {
      await player.stop();
      await player.resume();
    } catch (e, stack) {
      AppLogger.warning('Sound playback failed', e, stack);
    }
  }

  Future<void> playButtonTap() async {
    await _play(_buttonTap);
    await HapticFeedback.lightImpact();
  }

  Future<void> playTimerTick() async {
    await _play(_timerTick);
  }

  Future<void> playTimerComplete() async {
    await _play(_timerComplete);
    await HapticFeedback.heavyImpact();
  }

  Future<void> playBreakStart() async {
    await _play(_breakStart);
    await HapticFeedback.mediumImpact();
  }

  Future<void> playBreakEnd() async {
    await _play(_breakEnd);
    await HapticFeedback.mediumImpact();
  }

  Future<void> playBuildingPlaced() async {
    await _play(_buildingPlaced);
    await HapticFeedback.mediumImpact();
  }

  Future<void> playLevelUp() async {
    await _play(_levelUp);
    await HapticFeedback.heavyImpact();
  }

  Future<void> playXpEarned() async {
    await _play(_xpEarned);
    await HapticFeedback.lightImpact();
  }

  Future<void> playStreakMilestone() async {
    await _play(_streakMilestone);
    await HapticFeedback.heavyImpact();
  }

  Future<void> startAmbientRain() async {
    if (!_enabled) return;
    try {
      await _ambientRain.setReleaseMode(ReleaseMode.loop);
      await _ambientRain.setSource(AssetSource('sounds/ambient_rain.wav'));
      await _ambientRain.setVolume(0.3);
      await _ambientRain.resume();
    } catch (e, stack) {
      AppLogger.warning('Ambient rain failed', e, stack);
    }
  }

  Future<void> stopAmbientRain() async {
    try {
      await _ambientRain.stop();
    } catch (e, stack) {
      AppLogger.warning('Stop ambient rain failed', e, stack);
    }
  }

  void dispose() {
    _buttonTap.dispose();
    _timerTick.dispose();
    _timerComplete.dispose();
    _breakStart.dispose();
    _breakEnd.dispose();
    _buildingPlaced.dispose();
    _levelUp.dispose();
    _xpEarned.dispose();
    _streakMilestone.dispose();
    _ambientRain.dispose();
  }
}

/// Global sound/haptic enabled state.
class SoundEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void toggle() => state = !state;
  void set(bool value) => state = value;
}

final soundEnabledProvider =
    NotifierProvider<SoundEnabledNotifier, bool>(() => SoundEnabledNotifier());

final soundServiceProvider = Provider<SoundService>((ref) {
  final service = SoundService();
  ref.listen(soundEnabledProvider, (_, enabled) {
    service.setEnabled(enabled);
  });
  ref.onDispose(service.dispose);
  return service;
});
