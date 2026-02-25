import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';

import 'package:pixelarticons/pixel.dart';
import '../../../services/supabase_service.dart';
import '../domain/leaderboard_notifier.dart';
import '../domain/leaderboard_state.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lb = ref.watch(leaderboardProvider);
    final currentUserId = SupabaseService.client.auth.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard'),
        actions: [
          IconButton(
            icon: const Icon(Pixel.reload),
            onPressed: () => ref.read(leaderboardProvider.notifier).refresh(),
          ),
        ],
      ),
      body: lb.isLoading
          ? const Center(child: CircularProgressIndicator())
          : lb.error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Pixel.cloud,
                          size: 48, color: AppColors.textLight),
                      const SizedBox(height: 12),
                      Text(lb.error!,
                          style: TextStyle(color: AppColors.textLight)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () =>
                            ref.read(leaderboardProvider.notifier).refresh(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : lb.entries.isEmpty
                  ? Center(
                      child: Text(
                        'No players yet. Be the first!',
                        style: TextStyle(color: AppColors.textLight),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () =>
                          ref.read(leaderboardProvider.notifier).refresh(),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        itemCount: lb.entries.length,
                        itemBuilder: (context, index) {
                          return _LeaderboardTile(
                            entry: lb.entries[index],
                            rank: index + 1,
                            isCurrentUser:
                                lb.entries[index].id == currentUserId,
                          );
                        },
                      ),
                    ),
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final int rank;
  final bool isCurrentUser;

  const _LeaderboardTile({
    required this.entry,
    required this.rank,
    required this.isCurrentUser,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final medalColor = switch (rank) {
      1 => const Color(0xFFFFD700),
      2 => const Color(0xFFC0C0C0),
      3 => const Color(0xFFCD7F32),
      _ => null,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? AppColors.primary.withValues(alpha: 0.1)
            : isDark
                ? AppColors.darkCard.withValues(alpha: 0.6)
                : Colors.grey.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: isCurrentUser
            ? Border.all(color: AppColors.primary.withValues(alpha: 0.4))
            : null,
      ),
      child: Row(
        children: [
          // Rank
          SizedBox(
            width: 36,
            child: medalColor != null
                ? Icon(Pixel.trophy, color: medalColor, size: 24)
                : Text(
                    '#$rank',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textLight,
                    ),
                  ),
          ),
          const SizedBox(width: 10),

          // Avatar
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            child: Text(
              entry.username.isNotEmpty
                  ? entry.username[0].toUpperCase()
                  : '?',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Name + city
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.username,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: isCurrentUser ? AppColors.primary : null,
                  ),
                ),
                Text(
                  'Lv ${entry.level} • ${entry.cityName}',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textLight,
                  ),
                ),
              ],
            ),
          ),

          // Stats
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Pixel.coin, color: AppColors.gold, size: 14),
                  const SizedBox(width: 2),
                  Text(
                    '${entry.totalXp}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
              if (entry.currentStreak > 0)
                Text(
                  '${entry.currentStreak}d streak',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textLight,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
