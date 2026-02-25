class StreakState {
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastFocusDate;
  final int streakShields;
  final bool isLoading;
  final bool isActive;

  const StreakState({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastFocusDate,
    this.streakShields = 0,
    this.isLoading = true,
    this.isActive = false,
  });

  StreakState copyWith({
    int? currentStreak,
    int? longestStreak,
    DateTime? lastFocusDate,
    int? streakShields,
    bool? isLoading,
    bool? isActive,
  }) {
    return StreakState(
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastFocusDate: lastFocusDate ?? this.lastFocusDate,
      streakShields: streakShields ?? this.streakShields,
      isLoading: isLoading ?? this.isLoading,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Whether the user has already focused today.
  bool get focusedToday {
    if (lastFocusDate == null) return false;
    final now = DateTime.now();
    return lastFocusDate!.year == now.year &&
        lastFocusDate!.month == now.month &&
        lastFocusDate!.day == now.day;
  }
}
