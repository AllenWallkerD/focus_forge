import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/streak_repository.dart';
import '../../../shared/providers/session_event_provider.dart';
import '../../../shared/providers/app_notification_provider.dart';
import '../../../services/supabase_service.dart';
import '../../../services/sound_service.dart';
import 'streak_state.dart';

class StreakNotifier extends Notifier<StreakState> {
  @override
  StreakState build() {
    ref.watch(sessionCompletedProvider);
    _loadStreak();
    return const StreakState();
  }

  Future<void> _loadStreak() async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    final repo = ref.read(streakRepositoryProvider);
    final result = await repo.loadStreak(userId);
    state = result;
  }

  /// Called after a session completes to update the streak.
  Future<void> recordFocus() async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    final repo = ref.read(streakRepositoryProvider);
    final oldStreak = state.currentStreak;
    final result = await repo.recordFocus(userId);
    state = result;

    // Notify on streak milestones
    if (result.currentStreak > oldStreak) {
      final notifier = ref.read(appNotificationProvider.notifier);
      if (result.currentStreak == 7) {
        ref.read(soundServiceProvider).playStreakMilestone();
        notifier.show('1 week streak! Keep it going!');
      } else if (result.currentStreak == 30) {
        ref.read(soundServiceProvider).playStreakMilestone();
        notifier.show('30-day streak! You are unstoppable!');
      } else if (result.currentStreak == 100) {
        ref.read(soundServiceProvider).playStreakMilestone();
        notifier.show('100-day streak! Legendary focus!');
      }
    }
  }

  Future<void> refresh() async => _loadStreak();
}

final streakProvider = NotifierProvider<StreakNotifier, StreakState>(() {
  return StreakNotifier();
});
