import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/supabase_service.dart';
import '../domain/analytics_state.dart';

class AnalyticsRepository {
  final SupabaseClient _remote;
  final AppDatabase _local;

  AnalyticsRepository(this._remote, this._local);

  /// Load all completed sessions. Remote first, local fallback.
  Future<List<SessionRecord>> loadSessions(String userId) async {
    try {
      final data = await _remote
          .from('sessions')
          .select()
          .eq('user_id', userId)
          .eq('completed', true)
          .order('started_at', ascending: false)
          .limit(200);

      return (data as List).map((row) {
        return SessionRecord(
          id: row['id'] ?? '',
          type: row['type'] ?? 'pomodoro',
          durationMinutes: row['duration_minutes'] ?? 0,
          xpEarned: row['xp_earned'] ?? 0,
          buildingRewarded: row['building_rewarded'],
          startedAt: DateTime.tryParse(row['started_at'] ?? '') ?? DateTime.now(),
          completedAt: row['completed_at'] != null
              ? DateTime.tryParse(row['completed_at'])
              : null,
        );
      }).toList();
    } catch (e, stack) {
      AppLogger.warning('Remote sessions load failed, using cache', e, stack);
      return _loadFromCache(userId);
    }
  }

  Future<List<SessionRecord>> _loadFromCache(String userId) async {
    final all = await (
      _local.select(_local.cachedSessions)
        ..where((s) => s.userId.equals(userId))
        ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
        ..limit(200)
    ).get();

    return all.map((row) {
      return SessionRecord(
        id: row.id,
        type: row.type,
        durationMinutes: row.durationMinutes,
        xpEarned: row.xpEarned,
        buildingRewarded: row.buildingRewarded,
        startedAt: row.startedAt,
        completedAt: row.completedAt,
      );
    }).toList();
  }
}

final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  return AnalyticsRepository(
    SupabaseService.client,
    ref.read(appDatabaseProvider),
  );
});
