import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/sound_service.dart';
import '../../../services/supabase_service.dart';
import '../../../shared/providers/app_notification_provider.dart';
import 'city_milestone.dart';
import 'city_notifier.dart';
import 'city_quest.dart';

class QuestProgress {
  final String questId;
  final bool completed;
  final bool claimed;

  const QuestProgress({
    required this.questId,
    this.completed = false,
    this.claimed = false,
  });
}

class QuestState {
  final List<QuestProgress> progress;
  final bool isLoading;

  const QuestState({
    this.progress = const [],
    this.isLoading = true,
  });

  QuestState copyWith({
    List<QuestProgress>? progress,
    bool? isLoading,
  }) {
    return QuestState(
      progress: progress ?? this.progress,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  bool isCompleted(String questId) =>
      progress.any((p) => p.questId == questId && p.completed);

  bool isClaimed(String questId) =>
      progress.any((p) => p.questId == questId && p.claimed);

  int get completedCount => progress.where((p) => p.completed).length;

  int get claimedCount => progress.where((p) => p.claimed).length;

  CityMilestone? get currentMilestone =>
      CityMilestone.currentMilestone(completedCount);

  CityMilestone? get nextMilestone =>
      CityMilestone.nextMilestone(completedCount);
}

class QuestNotifier extends Notifier<QuestState> {
  @override
  QuestState build() {
    // Watch cityProvider so quests auto-evaluate when city changes
    final city = ref.watch(cityProvider);
    if (!city.isLoading) {
      _loadAndEvaluate();
    }
    return const QuestState();
  }

  Future<void> _loadAndEvaluate() async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final db = ref.read(appDatabaseProvider);

      // Load from local cache first
      final cached = await db.getCachedQuests(userId);
      final progressList = cached.map((q) => QuestProgress(
            questId: q.questId,
            completed: q.completed,
            claimed: q.claimed,
          )).toList();

      // Add any quests not yet in cache
      final knownIds = progressList.map((p) => p.questId).toSet();
      for (final quest in CityQuest.all) {
        if (!knownIds.contains(quest.id)) {
          progressList.add(QuestProgress(questId: quest.id));
        }
      }

      // Auto-evaluate uncompleted quests against current city state
      final city = ref.read(cityProvider);
      final updated = <QuestProgress>[];
      var newlyCompleted = 0;

      for (final p in progressList) {
        if (p.completed) {
          updated.add(p);
          continue;
        }

        final quest = CityQuest.all.cast<CityQuest?>().firstWhere(
              (q) => q?.id == p.questId,
              orElse: () => null,
            );

        if (quest != null && quest.isComplete(city)) {
          updated.add(QuestProgress(
            questId: p.questId,
            completed: true,
            claimed: false,
          ));
          newlyCompleted++;

          // Save completion to cache
          await db.cacheQuest(CachedQuestsCompanion(
            userId: Value(userId),
            questId: Value(p.questId),
            completed: const Value(true),
            claimed: const Value(false),
          ));
        } else {
          updated.add(p);
        }
      }

      if (newlyCompleted > 0) {
        ref.read(appNotificationProvider.notifier).show(
              '$newlyCompleted quest${newlyCompleted > 1 ? 's' : ''} completed!',
            );
      }

      state = QuestState(progress: updated, isLoading: false);
    } catch (e, stack) {
      AppLogger.warning('Quest evaluation failed', e, stack);
      state = state.copyWith(isLoading: false);
    }
  }

  /// Claim the XP reward for a completed quest.
  Future<bool> claimQuest(String questId) async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return false;

    if (!state.isCompleted(questId) || state.isClaimed(questId)) {
      return false;
    }

    final quest = CityQuest.all.cast<CityQuest?>().firstWhere(
          (q) => q?.id == questId,
          orElse: () => null,
        );
    if (quest == null) return false;

    try {
      // Award XP via Supabase RPC
      await SupabaseService.client.rpc('add_xp', params: {
        'p_user_id': userId,
        'p_xp': quest.xpReward,
      });

      // Update local cache
      final db = ref.read(appDatabaseProvider);
      await db.cacheQuest(CachedQuestsCompanion(
        userId: Value(userId),
        questId: Value(questId),
        completed: const Value(true),
        claimed: const Value(true),
      ));

      // Update state
      final updated = state.progress.map((p) {
        if (p.questId == questId) {
          return QuestProgress(
            questId: p.questId,
            completed: true,
            claimed: true,
          );
        }
        return p;
      }).toList();

      state = state.copyWith(progress: updated);

      ref.read(soundServiceProvider).playXpEarned();
      ref.read(appNotificationProvider.notifier).show(
            '+${quest.xpReward} XP from "${quest.title}"!',
          );

      // Refresh city to show updated XP
      await ref.read(cityProvider.notifier).refresh();
      return true;
    } catch (e, stack) {
      AppLogger.warning('Quest claim failed', e, stack);
      ref.read(appNotificationProvider.notifier).show(
            'Could not claim quest reward.',
            isError: true,
          );
      return false;
    }
  }
}

final questProvider =
    NotifierProvider<QuestNotifier, QuestState>(() => QuestNotifier());
