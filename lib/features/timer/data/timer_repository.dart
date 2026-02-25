import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/supabase_service.dart';

class TimerRepository {
  final SupabaseClient _remote;
  final AppDatabase _local;

  TimerRepository(this._remote, this._local);

  /// Save a completed session.
  /// Always writes to local DB first, then tries Supabase.
  /// Returns true if remote sync succeeded.
  Future<bool> saveSession({
    required String userId,
    required String type,
    required int durationMinutes,
    required int xpEarned,
    required String buildingRewarded,
    required DateTime startedAt,
  }) async {
    final localId =
        '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';

    // Always save locally first
    await _local.insertSession(CachedSessionsCompanion(
      id: Value(localId),
      userId: Value(userId),
      type: Value(type),
      durationMinutes: Value(durationMinutes),
      xpEarned: Value(xpEarned),
      buildingRewarded: Value(buildingRewarded),
      startedAt: Value(startedAt),
      completedAt: Value(DateTime.now()),
      synced: const Value(false),
    ));

    // Try remote sync
    try {
      await _remote.from('sessions').insert({
        'user_id': userId,
        'type': type,
        'duration_minutes': durationMinutes,
        'completed': true,
        'xp_earned': xpEarned,
        'building_rewarded': buildingRewarded,
        'started_at': startedAt.toIso8601String(),
        'completed_at': DateTime.now().toIso8601String(),
      });
      await _local.markSessionSynced(localId);
      return true;
    } catch (e, stack) {
      AppLogger.warning('Remote session sync failed', e, stack);
      return false; // Will be synced later
    }
  }

  /// Add XP to the user's city. Fails silently if offline.
  Future<bool> addXp(String userId, int xp) async {
    try {
      await _remote.rpc('add_xp', params: {
        'p_user_id': userId,
        'p_xp': xp,
      });
      return true;
    } catch (e, stack) {
      AppLogger.warning('Failed to add XP remotely', e, stack);
      return false;
    }
  }
}

final timerRepositoryProvider = Provider<TimerRepository>((ref) {
  return TimerRepository(
    SupabaseService.client,
    ref.read(appDatabaseProvider),
  );
});
