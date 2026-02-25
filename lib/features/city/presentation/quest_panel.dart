import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';

import 'package:pixelarticons/pixel.dart';
import '../domain/city_notifier.dart';
import '../domain/city_quest.dart';
import '../domain/quest_notifier.dart';

/// Shows a slide-up panel with quest list, progress bars, and claim buttons.
Future<void> showQuestPanel(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _QuestPanel(),
  );
}

class _QuestPanel extends ConsumerWidget {
  const _QuestPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questState = ref.watch(questProvider);
    final city = ref.watch(cityProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final milestone = questState.currentMilestone;
    final nextMilestone = questState.nextMilestone;

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkBg : Colors.white,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Drag handle
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Text(
                      'Quests',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (milestone != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          milestone.title,
                          style: TextStyle(
                            color: AppColors.gold,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Milestone progress
              if (nextMilestone != null)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Next: ${nextMilestone.title}',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textLight,
                            ),
                          ),
                          Text(
                            '${questState.completedCount}/${nextMilestone.requiredQuests}',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textLight,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: (questState.completedCount /
                                  nextMilestone.requiredQuests)
                              .clamp(0.0, 1.0),
                          backgroundColor:
                              AppColors.gold.withValues(alpha: 0.15),
                          valueColor: AlwaysStoppedAnimation(AppColors.gold),
                          minHeight: 5,
                        ),
                      ),
                    ],
                  ),
                ),

              const Divider(height: 1),

              // Quest list
              Expanded(
                child: questState.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        itemCount: CityQuest.all.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final quest = CityQuest.all[index];
                          final completed =
                              questState.isCompleted(quest.id);
                          final claimed = questState.isClaimed(quest.id);
                          final progress = quest.progress(city);
                          final current = quest.evaluate(city);

                          return _QuestCard(
                            quest: quest,
                            current: current,
                            progress: progress,
                            completed: completed,
                            claimed: claimed,
                            onClaim: () => ref
                                .read(questProvider.notifier)
                                .claimQuest(quest.id),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuestCard extends StatelessWidget {
  final CityQuest quest;
  final int current;
  final double progress;
  final bool completed;
  final bool claimed;
  final VoidCallback onClaim;

  const _QuestCard({
    required this.quest,
    required this.current,
    required this.progress,
    required this.completed,
    required this.claimed,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: claimed
            ? (isDark ? AppColors.darkCard : Colors.grey[100])
            : (isDark ? AppColors.darkCard : Colors.white),
        borderRadius: BorderRadius.circular(14),
        border: completed && !claimed
            ? Border.all(
                color: AppColors.gold.withValues(alpha: 0.5),
                width: 1.5,
              )
            : null,
        boxShadow: [
          if (!claimed)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
        ],
      ),
      child: Row(
        children: [
          // Status icon
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: claimed
                  ? Colors.grey.withValues(alpha: 0.2)
                  : completed
                      ? AppColors.gold.withValues(alpha: 0.2)
                      : AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              claimed
                  ? Pixel.check
                  : completed
                      ? Pixel.coin
                      : Pixel.flag,
              color: claimed
                  ? Colors.grey
                  : completed
                      ? AppColors.gold
                      : AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          // Quest info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quest.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: claimed ? AppColors.textLight : null,
                    decoration:
                        claimed ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  quest.description,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textLight,
                  ),
                ),
                const SizedBox(height: 6),
                // Progress bar
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor:
                              AppColors.primary.withValues(alpha: 0.1),
                          valueColor: AlwaysStoppedAnimation(
                            completed ? AppColors.gold : AppColors.primary,
                          ),
                          minHeight: 4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$current/${quest.targetValue}',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Reward / claim button
          if (completed && !claimed)
            GestureDetector(
              onTap: onClaim,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Pixel.coin, color: Colors.black87, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      '+${quest.xpReward}',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (!completed)
            Text(
              '+${quest.xpReward} XP',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textLight,
                fontWeight: FontWeight.w500,
              ),
            ),
          if (claimed)
            Icon(Pixel.check, color: Colors.grey, size: 18),
        ],
      ),
    );
  }
}
