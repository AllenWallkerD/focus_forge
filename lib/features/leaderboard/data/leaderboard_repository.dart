import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/supabase_service.dart';
import '../domain/leaderboard_state.dart';

class LeaderboardRepository {
  final SupabaseClient _remote;

  LeaderboardRepository(this._remote);

  Future<List<LeaderboardEntry>> loadLeaderboard() async {
    try {
      final data = await _remote
          .from('leaderboard')
          .select()
          .order('total_xp', ascending: false)
          .limit(50);

      return (data as List).map((row) {
        return LeaderboardEntry(
          id: row['id'],
          username: row['username'] ?? 'Anonymous',
          avatarUrl: row['avatar_url'],
          totalXp: row['total_xp'] ?? 0,
          level: row['level'] ?? 1,
          cityName: row['city_name'] ?? 'City',
          currentStreak: row['current_streak'] ?? 0,
          totalSessions: (row['total_sessions'] as num?)?.toInt() ?? 0,
          totalFocusMinutes: (row['total_focus_minutes'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    } catch (e, stack) {
      AppLogger.warning('Leaderboard load failed', e, stack);
      rethrow;
    }
  }
}

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>((ref) {
  return LeaderboardRepository(SupabaseService.client);
});
