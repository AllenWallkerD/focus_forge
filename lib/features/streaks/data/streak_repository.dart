import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/supabase_service.dart';
import '../domain/streak_state.dart';

class StreakRepository {
  final SupabaseClient _remote;
  final AppDatabase _local;

  StreakRepository(this._remote, this._local);

  /// Load streak data. Remote first, cache fallback.
  Future<StreakState> loadStreak(String userId) async {
    try {
      final data = await _remote
          .from('streaks')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (data == null) {
        return const StreakState(isLoading: false);
      }

      final lastFocusDate = _parseDate(data['last_focus_date']);

      final state = StreakState(
        currentStreak: data['current_streak'] ?? 0,
        longestStreak: data['longest_streak'] ?? 0,
        lastFocusDate: lastFocusDate,
        streakShields: data['streak_shields'] ?? 0,
        isLoading: false,
        isActive: _isStreakActive(lastFocusDate),
      );

      // Cache locally
      await _local.cacheStreak(CachedStreaksCompanion(
        userId: Value(userId),
        currentStreak: Value(state.currentStreak),
        longestStreak: Value(state.longestStreak),
        lastFocusDate: Value(state.lastFocusDate),
        streakShields: Value(state.streakShields),
      ));

      return state;
    } catch (e, stack) {
      AppLogger.warning('Remote streak load failed, using cache', e, stack);
      return _loadFromCache(userId);
    }
  }

  Future<StreakState> _loadFromCache(String userId) async {
    final cached = await _local.getCachedStreak(userId);
    if (cached == null) return const StreakState(isLoading: false);

    return StreakState(
      currentStreak: cached.currentStreak,
      longestStreak: cached.longestStreak,
      lastFocusDate: cached.lastFocusDate,
      streakShields: cached.streakShields,
      isLoading: false,
      isActive: _isStreakActive(cached.lastFocusDate),
    );
  }

  /// Record a focus session for today. Returns the updated streak state.
  Future<StreakState> recordFocus(String userId) async {
    try {
      final data = await _remote
          .from('streaks')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (data == null) return const StreakState(isLoading: false);

      final lastDate = _parseDate(data['last_focus_date']);
      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);

      // Already focused today — no streak change
      if (lastDate != null &&
          lastDate.year == today.year &&
          lastDate.month == today.month &&
          lastDate.day == today.day) {
        return StreakState(
          currentStreak: data['current_streak'] ?? 0,
          longestStreak: data['longest_streak'] ?? 0,
          lastFocusDate: lastDate,
          streakShields: data['streak_shields'] ?? 0,
          isLoading: false,
          isActive: true,
        );
      }

      int currentStreak = data['current_streak'] ?? 0;
      int longestStreak = data['longest_streak'] ?? 0;
      int shields = data['streak_shields'] ?? 0;

      if (lastDate != null) {
        final yesterday = todayDate.subtract(const Duration(days: 1));
        final lastDateNorm = DateTime(lastDate.year, lastDate.month, lastDate.day);

        if (lastDateNorm == yesterday) {
          // Consecutive day — extend streak
          currentStreak++;
        } else {
          // Missed day(s)
          final daysMissed = todayDate.difference(lastDateNorm).inDays - 1;
          if (shields > 0 && daysMissed == 1) {
            // Shield covers one missed day
            shields--;
            currentStreak++;
          } else {
            // Streak broken — restart
            currentStreak = 1;
          }
        }
      } else {
        // First ever focus session
        currentStreak = 1;
      }

      if (currentStreak > longestStreak) {
        longestStreak = currentStreak;
      }

      await _remote.from('streaks').update({
        'current_streak': currentStreak,
        'longest_streak': longestStreak,
        'last_focus_date': todayDate.toIso8601String().split('T').first,
        'streak_shields': shields,
      }).eq('user_id', userId);

      // Update cache
      await _local.cacheStreak(CachedStreaksCompanion(
        userId: Value(userId),
        currentStreak: Value(currentStreak),
        longestStreak: Value(longestStreak),
        lastFocusDate: Value(todayDate),
        streakShields: Value(shields),
      ));

      return StreakState(
        currentStreak: currentStreak,
        longestStreak: longestStreak,
        lastFocusDate: todayDate,
        streakShields: shields,
        isLoading: false,
        isActive: true,
      );
    } catch (e, stack) {
      AppLogger.warning('Streak update failed', e, stack);
      // Return current cached state
      return _loadFromCache(userId);
    }
  }

  DateTime? _parseDate(String? raw) {
    if (raw == null) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      AppLogger.warning('Invalid date from server', 'Could not parse: $raw');
    }
    return parsed;
  }

  bool _isStreakActive(DateTime? lastFocusDate) {
    if (lastFocusDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final lastNorm = DateTime(
        lastFocusDate.year, lastFocusDate.month, lastFocusDate.day);
    return lastNorm == today || lastNorm == yesterday;
  }
}

final streakRepositoryProvider = Provider<StreakRepository>((ref) {
  return StreakRepository(
    SupabaseService.client,
    ref.read(appDatabaseProvider),
  );
});
