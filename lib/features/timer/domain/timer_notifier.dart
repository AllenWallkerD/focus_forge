import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'timer_state.dart';
import '../../../core/constants/timer_constants.dart';
import '../../../core/utils/app_logger.dart';
import '../data/timer_repository.dart';
import '../../city/data/city_repository.dart';
import '../../streaks/domain/streak_notifier.dart';
import '../../../shared/providers/debug_mode_provider.dart';
import '../../../shared/providers/session_event_provider.dart';
import '../../../shared/providers/app_notification_provider.dart';
import '../../../services/supabase_service.dart';
import '../../../services/sound_service.dart';
import '../../../services/notification_service.dart';

class TimerNotifier extends Notifier<TimerState> {
  Timer? _timer;
  DateTime? _sessionStartedAt;
  bool _autoPaused = false;
  DateTime? _breakEndTime;

  bool get isAutoPaused => _autoPaused;

  bool get _isDebug => ref.read(debugModeProvider);

  @override
  TimerState build() => const TimerState();

  void setMode(TimerMode mode) {
    stop();
    final minutes = _defaultMinutes(mode);
    final seconds = _isDebug ? TimerConstants.debugSeconds : minutes * 60;
    state = TimerState(
      mode: mode,
      durationMinutes: minutes,
      totalSeconds: seconds,
      remainingSeconds: seconds,
    );
  }

  int _defaultMinutes(TimerMode mode) {
    switch (mode) {
      case TimerMode.pomodoro:
        return TimerConstants.pomodoroMinutes;
      case TimerMode.custom:
        return TimerConstants.defaultCustomMinutes;
      case TimerMode.deepWork:
        return TimerConstants.defaultDeepWorkMinutes;
    }
  }

  void setCustomDuration(int minutes) {
    if (state.status != TimerStatus.idle) return;
    final seconds = _isDebug ? TimerConstants.debugSeconds : minutes * 60;
    state = state.copyWith(
      durationMinutes: minutes,
      totalSeconds: seconds,
      remainingSeconds: seconds,
    );
  }

  void setDeepWorkDuration(int minutes) {
    if (state.status != TimerStatus.idle) return;
    final seconds = _isDebug ? TimerConstants.debugSeconds : minutes * 60;
    state = state.copyWith(
      durationMinutes: minutes,
      totalSeconds: seconds,
      remainingSeconds: seconds,
    );
  }

  void start() {
    if (state.status == TimerStatus.running) return;

    _sessionStartedAt ??= DateTime.now();
    state = state.copyWith(status: TimerStatus.running);

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.remainingSeconds <= 1) {
        _timer?.cancel();
        state = state.copyWith(
          remainingSeconds: 0,
          status: TimerStatus.finished,
        );
        _onComplete();
      } else {
        final remaining = state.remainingSeconds - 1;
        state = state.copyWith(remainingSeconds: remaining);
        if (!state.isBreak && remaining <= 5 && remaining > 0) {
          ref.read(soundServiceProvider).playTimerTick();
        }
      }
    });
  }

  void pause() {
    _timer?.cancel();
    _autoPaused = false;
    state = state.copyWith(status: TimerStatus.paused);
  }

  void stop() {
    _timer?.cancel();
    _sessionStartedAt = null;
    _autoPaused = false;
    _breakEndTime = null;
    final seconds =
        _isDebug ? TimerConstants.debugSeconds : state.durationMinutes * 60;
    state = state.copyWith(
      status: TimerStatus.idle,
      totalSeconds: seconds,
      remainingSeconds: seconds,
      isBreak: false,
    );
  }

  void autoPause() {
    if (state.status != TimerStatus.running) return;
    if (state.isBreak) return;
    _timer?.cancel();
    _autoPaused = true;
    state = state.copyWith(status: TimerStatus.paused);
  }

  void autoResume() {
    if (!_autoPaused) return;
    if (state.status != TimerStatus.paused) return;
    _autoPaused = false;
    start();
  }

  void onBreakBackgrounded(NotificationService notifications) {
    if (state.status != TimerStatus.running || !state.isBreak) return;
    _breakEndTime = DateTime.now().add(
      Duration(seconds: state.remainingSeconds),
    );
    _timer?.cancel();
    notifications.scheduleBreakEnd(
      Duration(seconds: state.remainingSeconds),
    );
  }

  void onBreakResumed(NotificationService notifications) {
    if (_breakEndTime == null) return;
    notifications.cancelBreakEnd();

    final now = DateTime.now();
    if (now.isAfter(_breakEndTime!) || now.isAtSameMomentAs(_breakEndTime!)) {
      // Break elapsed while backgrounded — complete it.
      _breakEndTime = null;
      state = state.copyWith(
        remainingSeconds: 0,
        status: TimerStatus.finished,
      );
      _onComplete();
    } else {
      // Adjust remaining and restart.
      final remaining = _breakEndTime!.difference(now).inSeconds;
      _breakEndTime = null;
      state = state.copyWith(remainingSeconds: remaining);
      start();
    }
  }

  Future<void> debugCompleteSession() async {
    _sessionStartedAt = DateTime.now();
    state = state.copyWith(
      remainingSeconds: 0,
      status: TimerStatus.finished,
      isBreak: false,
    );
    await _saveSession();
    final seconds =
        _isDebug ? TimerConstants.debugSeconds : state.durationMinutes * 60;
    state = TimerState(
      mode: state.mode,
      status: TimerStatus.idle,
      durationMinutes: state.durationMinutes,
      totalSeconds: seconds,
      remainingSeconds: seconds,
      pomodoroCount: state.pomodoroCount + 1,
    );
    _sessionStartedAt = null;
  }

  Future<void> _onComplete() async {
    final sound = ref.read(soundServiceProvider);

    if (state.isBreak) {
      sound.playBreakEnd();
      final resetCounter =
          state.pomodoroCount % TimerConstants.pomodorosPerCycle == 0;
      final newCount = resetCounter ? 0 : state.pomodoroCount;
      final seconds = _isDebug
          ? TimerConstants.debugSeconds
          : TimerConstants.pomodoroMinutes * 60;
      state = TimerState(
        mode: TimerMode.pomodoro,
        status: TimerStatus.idle,
        durationMinutes: TimerConstants.pomodoroMinutes,
        totalSeconds: seconds,
        remainingSeconds: seconds,
        pomodoroCount: newCount,
        isBreak: false,
      );
      _sessionStartedAt = null;
      return;
    }

    sound.playTimerComplete();
    await _saveSession();

    if (state.mode == TimerMode.pomodoro) {
      final newCount = state.pomodoroCount + 1;
      final isLongBreak =
          newCount % TimerConstants.pomodorosPerCycle == 0;
      final breakMinutes = isLongBreak
          ? TimerConstants.longBreakMinutes
          : TimerConstants.shortBreakMinutes;
      final breakSeconds =
          _isDebug ? TimerConstants.debugSeconds : breakMinutes * 60;
      state = TimerState(
        mode: TimerMode.pomodoro,
        status: TimerStatus.idle,
        durationMinutes: breakMinutes,
        totalSeconds: breakSeconds,
        remainingSeconds: breakSeconds,
        pomodoroCount: newCount,
        isBreak: true,
      );
      sound.playBreakStart();
    } else {
      final seconds = _isDebug
          ? TimerConstants.debugSeconds
          : state.durationMinutes * 60;
      state = state.copyWith(
        status: TimerStatus.idle,
        totalSeconds: seconds,
        remainingSeconds: seconds,
      );
    }

    _sessionStartedAt = null;
  }

  Future<void> _saveSession() async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    // Capture before any async gap — stop() or _onComplete() may null it.
    final startedAt = _sessionStartedAt ?? DateTime.now();

    final timerRepo = ref.read(timerRepositoryProvider);
    final cityRepo = ref.read(cityRepositoryProvider);
    final notifier = ref.read(appNotificationProvider.notifier);

    String sessionType;
    switch (state.mode) {
      case TimerMode.pomodoro:
        sessionType = 'pomodoro';
        break;
      case TimerMode.custom:
        sessionType = 'custom';
        break;
      case TimerMode.deepWork:
        sessionType = 'deep_work';
        break;
    }

    final xp = state.xpReward;
    final building = state.buildingReward;

    final remoteSaved = await timerRepo.saveSession(
      userId: userId,
      type: sessionType,
      durationMinutes: state.durationMinutes,
      xpEarned: xp,
      buildingRewarded: building,
      startedAt: startedAt,
    );

    if (remoteSaved) {
      await timerRepo.addXp(userId, xp);
      ref.read(soundServiceProvider).playXpEarned();

      try {
        final placed =
            await cityRepo.placeBuilding(userId: userId, type: building);
        if (placed != null) {
          ref.read(soundServiceProvider).playBuildingPlaced();
          notifier.show('+$xp XP! New $building placed in your city.');
        } else {
          notifier.show(
            '+$xp XP! But your city grid is full — no room for a new building.',
            isError: true,
          );
        }
      } catch (e, stack) {
        AppLogger.warning('Building placement failed', e, stack);
        notifier.show(
          '+$xp XP earned! Building will appear when you\'re back online.',
        );
      }

      ref.read(sessionCompletedProvider.notifier).increment();
      ref.read(streakProvider.notifier).recordFocus();
    } else {
      notifier.show(
        'Session saved locally. It will sync when you\'re back online.',
        isError: true,
      );
    }
  }
}

final timerProvider = NotifierProvider<TimerNotifier, TimerState>(() {
  return TimerNotifier();
});
