import '../../../core/constants/timer_constants.dart';

enum TimerMode { pomodoro, custom, deepWork }

enum TimerStatus { idle, running, paused, finished }

class TimerState {
  final TimerMode mode;
  final TimerStatus status;
  final int durationMinutes;
  final int totalSeconds;
  final int remainingSeconds;
  final int pomodoroCount;
  final bool isBreak;

  const TimerState({
    this.mode = TimerMode.pomodoro,
    this.status = TimerStatus.idle,
    this.durationMinutes = TimerConstants.pomodoroMinutes,
    this.totalSeconds = TimerConstants.pomodoroMinutes * 60,
    this.remainingSeconds = TimerConstants.pomodoroMinutes * 60,
    this.pomodoroCount = 0,
    this.isBreak = false,
  });

  TimerState copyWith({
    TimerMode? mode,
    TimerStatus? status,
    int? durationMinutes,
    int? totalSeconds,
    int? remainingSeconds,
    int? pomodoroCount,
    bool? isBreak,
  }) {
    return TimerState(
      mode: mode ?? this.mode,
      status: status ?? this.status,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      pomodoroCount: pomodoroCount ?? this.pomodoroCount,
      isBreak: isBreak ?? this.isBreak,
    );
  }

  double get progress =>
      totalSeconds > 0 ? remainingSeconds / totalSeconds : 0;

  String get timeDisplay {
    final m = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get modeLabel {
    switch (mode) {
      case TimerMode.pomodoro:
        return isBreak ? 'Break' : 'Pomodoro';
      case TimerMode.custom:
        return 'Custom';
      case TimerMode.deepWork:
        return 'Deep Work';
    }
  }

  int get xpReward {
    if (isBreak) return 0;
    switch (mode) {
      case TimerMode.pomodoro:
        return TimerConstants.xpForPomodoro();
      case TimerMode.custom:
        return TimerConstants.xpForCustom(durationMinutes);
      case TimerMode.deepWork:
        return TimerConstants.xpForDeepWork(durationMinutes);
    }
  }

  String get buildingReward {
    if (isBreak) return '';
    switch (mode) {
      case TimerMode.pomodoro:
        return TimerConstants.buildingForPomodoro();
      case TimerMode.custom:
        return TimerConstants.buildingForCustom(durationMinutes);
      case TimerMode.deepWork:
        return TimerConstants.buildingForDeepWork(durationMinutes);
    }
  }

  int get pomodoroDisplayCount =>
      (pomodoroCount % TimerConstants.pomodorosPerCycle) + (isBreak ? 0 : 1);
}
