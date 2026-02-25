class SessionRecord {
  final String id;
  final String type;
  final int durationMinutes;
  final int xpEarned;
  final String? buildingRewarded;
  final DateTime startedAt;
  final DateTime? completedAt;

  const SessionRecord({
    required this.id,
    required this.type,
    required this.durationMinutes,
    required this.xpEarned,
    this.buildingRewarded,
    required this.startedAt,
    this.completedAt,
  });

  String get typeLabel {
    switch (type) {
      case 'pomodoro':
        return 'Pomodoro';
      case 'custom':
        return 'Custom';
      case 'deep_work':
        return 'Deep Work';
      default:
        return type;
    }
  }
}

class AnalyticsState {
  final List<SessionRecord> sessions;
  final bool isLoading;
  final String? error;

  const AnalyticsState({
    this.sessions = const [],
    this.isLoading = true,
    this.error,
  });

  AnalyticsState copyWith({
    List<SessionRecord>? sessions,
    bool? isLoading,
    String? error,
  }) {
    return AnalyticsState(
      sessions: sessions ?? this.sessions,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  int get totalSessions => sessions.length;
  int get totalXp => sessions.fold(0, (sum, s) => sum + s.xpEarned);
  int get totalMinutes =>
      sessions.fold(0, (sum, s) => sum + s.durationMinutes);

  int get pomodoroCount =>
      sessions.where((s) => s.type == 'pomodoro').length;
  int get customCount =>
      sessions.where((s) => s.type == 'custom').length;
  int get deepWorkCount =>
      sessions.where((s) => s.type == 'deep_work').length;

  /// Sessions from the last 7 days, grouped by day index (0 = today).
  Map<int, int> get weeklyMinutes {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = <int, int>{};

    for (int i = 0; i < 7; i++) {
      result[i] = 0;
    }

    for (final s in sessions) {
      final sessionDay =
          DateTime(s.startedAt.year, s.startedAt.month, s.startedAt.day);
      final daysAgo = today.difference(sessionDay).inDays;
      if (daysAgo >= 0 && daysAgo < 7) {
        result[daysAgo] = (result[daysAgo] ?? 0) + s.durationMinutes;
      }
    }

    return result;
  }
}
