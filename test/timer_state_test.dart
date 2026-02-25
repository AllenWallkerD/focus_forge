import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/features/timer/domain/timer_state.dart';
import 'package:focus_forge/core/constants/timer_constants.dart';

void main() {
  group('TimerState defaults', () {
    test('defaults to pomodoro mode, idle, 25 minutes', () {
      const state = TimerState();
      expect(state.mode, TimerMode.pomodoro);
      expect(state.status, TimerStatus.idle);
      expect(state.durationMinutes, 25);
      expect(state.totalSeconds, 1500);
      expect(state.remainingSeconds, 1500);
      expect(state.pomodoroCount, 0);
      expect(state.isBreak, false);
    });
  });

  group('TimerState.progress', () {
    test('full timer returns 1.0', () {
      const state = TimerState(totalSeconds: 100, remainingSeconds: 100);
      expect(state.progress, 1.0);
    });

    test('halfway through returns 0.5', () {
      const state = TimerState(totalSeconds: 100, remainingSeconds: 50);
      expect(state.progress, 0.5);
    });

    test('finished returns 0.0', () {
      const state = TimerState(totalSeconds: 100, remainingSeconds: 0);
      expect(state.progress, 0.0);
    });

    test('zero total returns 0.0 (no division by zero)', () {
      const state = TimerState(totalSeconds: 0, remainingSeconds: 0);
      expect(state.progress, 0.0);
    });
  });

  group('TimerState.timeDisplay', () {
    test('25:00 for default pomodoro', () {
      const state = TimerState();
      expect(state.timeDisplay, '25:00');
    });

    test('formats single digit seconds with leading zero', () {
      const state = TimerState(remainingSeconds: 65);
      expect(state.timeDisplay, '01:05');
    });

    test('shows 00:00 when finished', () {
      const state = TimerState(remainingSeconds: 0);
      expect(state.timeDisplay, '00:00');
    });

    test('handles large values', () {
      const state = TimerState(remainingSeconds: 7200); // 2 hours
      expect(state.timeDisplay, '120:00');
    });
  });

  group('TimerState.modeLabel', () {
    test('pomodoro work label', () {
      const state = TimerState(mode: TimerMode.pomodoro, isBreak: false);
      expect(state.modeLabel, 'Pomodoro');
    });

    test('pomodoro break label', () {
      const state = TimerState(mode: TimerMode.pomodoro, isBreak: true);
      expect(state.modeLabel, 'Break');
    });

    test('custom label', () {
      const state = TimerState(mode: TimerMode.custom);
      expect(state.modeLabel, 'Custom');
    });

    test('deep work label', () {
      const state = TimerState(mode: TimerMode.deepWork);
      expect(state.modeLabel, 'Deep Work');
    });
  });

  group('TimerState.xpReward', () {
    test('pomodoro gives 50 XP', () {
      const state = TimerState(mode: TimerMode.pomodoro);
      expect(state.xpReward, 50);
    });

    test('break gives 0 XP', () {
      const state = TimerState(mode: TimerMode.pomodoro, isBreak: true);
      expect(state.xpReward, 0);
    });

    test('custom 30min gives 60 XP', () {
      const state = TimerState(mode: TimerMode.custom, durationMinutes: 30);
      expect(state.xpReward, 60);
    });

    test('deep work 90min gives 250 XP', () {
      const state = TimerState(mode: TimerMode.deepWork, durationMinutes: 90);
      expect(state.xpReward, 250);
    });
  });

  group('TimerState.buildingReward', () {
    test('pomodoro gives cottage', () {
      const state = TimerState(mode: TimerMode.pomodoro);
      expect(state.buildingReward, 'cottage');
    });

    test('break gives empty string', () {
      const state = TimerState(mode: TimerMode.pomodoro, isBreak: true);
      expect(state.buildingReward, '');
    });

    test('custom 45min gives bakery', () {
      const state = TimerState(mode: TimerMode.custom, durationMinutes: 45);
      expect(state.buildingReward, 'bakery');
    });

    test('deep work 120min gives castle', () {
      const state =
          TimerState(mode: TimerMode.deepWork, durationMinutes: 120);
      expect(state.buildingReward, 'castle');
    });
  });

  group('TimerState.pomodoroDisplayCount', () {
    test('first pomodoro shows 1', () {
      const state = TimerState(pomodoroCount: 0, isBreak: false);
      expect(state.pomodoroDisplayCount, 1);
    });

    test('during break after 1st shows 1', () {
      const state = TimerState(pomodoroCount: 1, isBreak: true);
      expect(state.pomodoroDisplayCount, 1);
    });

    test('wraps at cycle boundary', () {
      const state = TimerState(
        pomodoroCount: TimerConstants.pomodorosPerCycle,
        isBreak: false,
      );
      expect(state.pomodoroDisplayCount, 1);
    });
  });

  group('TimerState.copyWith', () {
    test('preserves unchanged fields', () {
      const original = TimerState(
        mode: TimerMode.custom,
        status: TimerStatus.running,
        durationMinutes: 30,
      );
      final copied = original.copyWith(status: TimerStatus.paused);
      expect(copied.mode, TimerMode.custom);
      expect(copied.status, TimerStatus.paused);
      expect(copied.durationMinutes, 30);
    });
  });
}
