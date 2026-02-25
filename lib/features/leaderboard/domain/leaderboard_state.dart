class LeaderboardEntry {
  final String id;
  final String username;
  final String? avatarUrl;
  final int totalXp;
  final int level;
  final String cityName;
  final int currentStreak;
  final int totalSessions;
  final int totalFocusMinutes;

  const LeaderboardEntry({
    required this.id,
    required this.username,
    this.avatarUrl,
    required this.totalXp,
    required this.level,
    required this.cityName,
    required this.currentStreak,
    required this.totalSessions,
    required this.totalFocusMinutes,
  });
}

class LeaderboardState {
  final List<LeaderboardEntry> entries;
  final bool isLoading;
  final String? error;

  const LeaderboardState({
    this.entries = const [],
    this.isLoading = true,
    this.error,
  });

  LeaderboardState copyWith({
    List<LeaderboardEntry>? entries,
    bool? isLoading,
    String? error,
  }) {
    return LeaderboardState(
      entries: entries ?? this.entries,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}
