class TimerConstants {
  // Pomodoro
  static const int pomodoroMinutes = 25;
  static const int shortBreakMinutes = 5;
  static const int longBreakMinutes = 15;
  static const int pomodorosPerCycle = 4;

  // Available custom durations (minutes)
  static const List<int> customDurations = [15, 20, 30, 45, 60];

  // Available deep work durations (minutes)
  static const List<int> deepWorkDurations = [60, 90, 120];

  // Default durations per mode (minutes)
  static const int defaultCustomMinutes = 30;
  static const int defaultDeepWorkMinutes = 60;

  // Debug
  static const int debugSeconds = 3;

  // XP rewards
  static int xpForPomodoro() => 50;

  static int xpForCustom(int minutes) {
    if (minutes <= 15) return 30;
    if (minutes <= 20) return 40;
    if (minutes <= 30) return 60;
    if (minutes <= 45) return 100;
    return 130;
  }

  static int xpForDeepWork(int minutes) {
    if (minutes <= 60) return 150;
    if (minutes <= 90) return 250;
    return 400;
  }

  // Building rewards
  static String buildingForPomodoro() => 'cottage';

  static String buildingForCustom(int minutes) {
    if (minutes <= 20) return 'park';
    if (minutes <= 30) return 'house';
    if (minutes <= 45) return 'bakery';
    return 'shop';
  }

  static String buildingForDeepWork(int minutes) {
    if (minutes <= 60) return 'library';
    if (minutes <= 90) return 'tower';
    return 'castle';
  }
}
