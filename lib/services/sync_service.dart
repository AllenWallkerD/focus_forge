import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/app_database.dart';
import '../core/utils/app_logger.dart';
import 'supabase_service.dart';

/// Pushes locally-cached, unsynced sessions to Supabase.
class SyncService {
  final AppDatabase _db;
  Timer? _timer;

  SyncService(this._db);

  void startPeriodicSync({Duration interval = const Duration(minutes: 2)}) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => syncAll());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Attempt to push all unsynced sessions to Supabase.
  /// Returns the number of successfully synced sessions.
  Future<int> syncAll() async {
    final unsynced = await _db.getUnsyncedSessions();
    if (unsynced.isEmpty) return 0;

    int synced = 0;
    final client = SupabaseService.client;

    for (final session in unsynced) {
      try {
        await client.from('sessions').insert({
          'user_id': session.userId,
          'type': session.type,
          'duration_minutes': session.durationMinutes,
          'completed': true,
          'xp_earned': session.xpEarned,
          'building_rewarded': session.buildingRewarded,
          'started_at': session.startedAt.toIso8601String(),
          'completed_at': session.completedAt?.toIso8601String(),
        });
        await _db.markSessionSynced(session.id);
        synced++;
      } catch (e, stack) {
        AppLogger.warning('Sync failed for session ${session.id}', e, stack);
        break; // Stop on first failure (likely offline)
      }
    }

    return synced;
  }
}

final syncServiceProvider = Provider<SyncService>((ref) {
  final db = ref.read(appDatabaseProvider);
  final service = SyncService(db);
  service.startPeriodicSync();
  ref.onDispose(() => service.stop());
  return service;
});
