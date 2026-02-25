import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/features/streaks/domain/streak_state.dart';

void main() {
  group('StreakState defaults', () {
    test('starts with zeroes and loading', () {
      const state = StreakState();
      expect(state.currentStreak, 0);
      expect(state.longestStreak, 0);
      expect(state.lastFocusDate, isNull);
      expect(state.streakShields, 0);
      expect(state.isLoading, true);
      expect(state.isActive, false);
    });
  });

  group('StreakState.focusedToday', () {
    test('returns false when lastFocusDate is null', () {
      const state = StreakState(lastFocusDate: null);
      expect(state.focusedToday, false);
    });

    test('returns true when lastFocusDate is today', () {
      final now = DateTime.now();
      final state = StreakState(lastFocusDate: now);
      expect(state.focusedToday, true);
    });

    test('returns true for earlier today', () {
      final now = DateTime.now();
      final earlier = DateTime(now.year, now.month, now.day, 1, 0);
      final state = StreakState(lastFocusDate: earlier);
      expect(state.focusedToday, true);
    });

    test('returns false for yesterday', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final state = StreakState(lastFocusDate: yesterday);
      expect(state.focusedToday, false);
    });
  });

  group('StreakState.copyWith', () {
    test('preserves unchanged fields', () {
      final state = StreakState(
        currentStreak: 5,
        longestStreak: 10,
        lastFocusDate: DateTime(2025, 1, 1),
        streakShields: 2,
      );
      final copied = state.copyWith(currentStreak: 6);
      expect(copied.currentStreak, 6);
      expect(copied.longestStreak, 10);
      expect(copied.streakShields, 2);
    });
  });
}
