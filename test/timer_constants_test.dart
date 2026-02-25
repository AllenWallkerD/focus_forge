import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/core/constants/timer_constants.dart';

void main() {
  group('TimerConstants XP rewards', () {
    test('pomodoro gives 50 XP', () {
      expect(TimerConstants.xpForPomodoro(), 50);
    });

    test('custom XP scales with duration', () {
      expect(TimerConstants.xpForCustom(15), 30);
      expect(TimerConstants.xpForCustom(20), 40);
      expect(TimerConstants.xpForCustom(30), 60);
      expect(TimerConstants.xpForCustom(45), 100);
      expect(TimerConstants.xpForCustom(60), 130);
    });

    test('custom XP boundary: 15 min is 30, 16 min is 40', () {
      expect(TimerConstants.xpForCustom(15), 30);
      expect(TimerConstants.xpForCustom(16), 40);
    });

    test('deep work XP scales with duration', () {
      expect(TimerConstants.xpForDeepWork(60), 150);
      expect(TimerConstants.xpForDeepWork(90), 250);
      expect(TimerConstants.xpForDeepWork(120), 400);
    });

    test('deep work XP boundary: 90 min is 250, 91 min is 400', () {
      expect(TimerConstants.xpForDeepWork(90), 250);
      expect(TimerConstants.xpForDeepWork(91), 400);
    });
  });

  group('TimerConstants building rewards', () {
    test('pomodoro always gives cottage', () {
      expect(TimerConstants.buildingForPomodoro(), 'cottage');
    });

    test('custom building scales with duration', () {
      expect(TimerConstants.buildingForCustom(15), 'park');
      expect(TimerConstants.buildingForCustom(20), 'park');
      expect(TimerConstants.buildingForCustom(25), 'house');
      expect(TimerConstants.buildingForCustom(30), 'house');
      expect(TimerConstants.buildingForCustom(45), 'bakery');
      expect(TimerConstants.buildingForCustom(60), 'shop');
    });

    test('deep work building scales with duration', () {
      expect(TimerConstants.buildingForDeepWork(60), 'library');
      expect(TimerConstants.buildingForDeepWork(90), 'tower');
      expect(TimerConstants.buildingForDeepWork(120), 'castle');
    });
  });

  group('TimerConstants values', () {
    test('pomodoro defaults are correct', () {
      expect(TimerConstants.pomodoroMinutes, 25);
      expect(TimerConstants.shortBreakMinutes, 5);
      expect(TimerConstants.longBreakMinutes, 15);
      expect(TimerConstants.pomodorosPerCycle, 4);
    });

    test('debug seconds is 3', () {
      expect(TimerConstants.debugSeconds, 3);
    });

    test('custom durations list is sorted ascending', () {
      for (int i = 1; i < TimerConstants.customDurations.length; i++) {
        expect(TimerConstants.customDurations[i],
            greaterThan(TimerConstants.customDurations[i - 1]));
      }
    });

    test('deep work durations list is sorted ascending', () {
      for (int i = 1; i < TimerConstants.deepWorkDurations.length; i++) {
        expect(TimerConstants.deepWorkDurations[i],
            greaterThan(TimerConstants.deepWorkDurations[i - 1]));
      }
    });
  });
}
