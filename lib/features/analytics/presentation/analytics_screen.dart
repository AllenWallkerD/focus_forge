import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';

import 'package:pixelarticons/pixel.dart';
import '../domain/analytics_notifier.dart';
import '../domain/analytics_state.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(analyticsProvider);

    if (analytics.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(analyticsProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 8),
              const Text(
                'Analytics',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // Stats row
              _StatsRow(analytics: analytics),
              const SizedBox(height: 20),

              // Weekly chart
              _WeeklyChart(weeklyMinutes: analytics.weeklyMinutes),
              const SizedBox(height: 20),

              // Session type breakdown
              _TypeBreakdown(analytics: analytics),
              const SizedBox(height: 20),

              // Recent sessions
              Text(
                'Recent Sessions',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),

              if (analytics.sessions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      'No sessions yet. Start a timer!',
                      style: TextStyle(color: AppColors.textLight),
                    ),
                  ),
                )
              else
                ...analytics.sessions.take(50).map(
                      (s) => _SessionTile(session: s),
                    ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final AnalyticsState analytics;

  const _StatsRow({required this.analytics});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(
          icon: Pixel.hourglass,
          label: 'Sessions',
          value: '${analytics.totalSessions}',
          color: AppColors.primary,
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Pixel.clock,
          label: 'Focus Time',
          value: _formatMinutes(analytics.totalMinutes),
          color: AppColors.secondary,
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Pixel.coin,
          label: 'Total XP',
          value: '${analytics.totalXp}',
          color: AppColors.gold,
        ),
      ],
    );
  }

  String _formatMinutes(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m > 0 ? '${h}h ${m}m' : '${h}h';
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkCard.withValues(alpha: 0.8)
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: color.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  final Map<int, int> weeklyMinutes;

  const _WeeklyChart({required this.weeklyMinutes});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxMinutes = weeklyMinutes.values
        .fold<int>(0, (a, b) => a > b ? a : b)
        .clamp(1, double.maxFinite.toInt());

    final dayLabels = _getDayLabels();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkCard.withValues(alpha: 0.8)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This Week',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                // i=0 is 6 days ago, i=6 is today
                final daysAgo = 6 - i;
                final minutes = weeklyMinutes[daysAgo] ?? 0;
                final fraction = minutes / maxMinutes;
                final isToday = daysAgo == 0;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (minutes > 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${minutes}m',
                              style: TextStyle(
                                fontSize: 9,
                                color: AppColors.textLight,
                              ),
                            ),
                          ),
                        Container(
                          height: (fraction * 80).clamp(4.0, 80.0),
                          decoration: BoxDecoration(
                            color: isToday
                                ? AppColors.primary
                                : AppColors.primary.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          dayLabels[i],
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                isToday ? FontWeight.w600 : FontWeight.normal,
                            color: isToday
                                ? AppColors.textDark
                                : AppColors.textLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _getDayLabels() {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final today = DateTime.now().weekday; // 1=Mon, 7=Sun
    return List.generate(7, (i) {
      final daysAgo = 6 - i;
      final dayIndex = ((today - 1) - daysAgo) % 7;
      return names[dayIndex < 0 ? dayIndex + 7 : dayIndex];
    });
  }
}

class _TypeBreakdown extends StatelessWidget {
  final AnalyticsState analytics;

  const _TypeBreakdown({required this.analytics});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final total = analytics.totalSessions.clamp(1, double.maxFinite.toInt());

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkCard.withValues(alpha: 0.8)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Session Types',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          // Stacked bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  if (analytics.pomodoroCount > 0)
                    Flexible(
                      flex: analytics.pomodoroCount,
                      child: Container(color: AppColors.primary),
                    ),
                  if (analytics.customCount > 0)
                    Flexible(
                      flex: analytics.customCount,
                      child: Container(color: AppColors.secondary),
                    ),
                  if (analytics.deepWorkCount > 0)
                    Flexible(
                      flex: analytics.deepWorkCount,
                      child: Container(color: AppColors.gold),
                    ),
                  if (analytics.totalSessions == 0)
                    Expanded(
                      child: Container(
                        color: Colors.grey.withValues(alpha: 0.2),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _TypeLabel(
                color: AppColors.primary,
                label: 'Pomodoro',
                count: analytics.pomodoroCount,
                percent: (analytics.pomodoroCount / total * 100).round(),
              ),
              const SizedBox(width: 16),
              _TypeLabel(
                color: AppColors.secondary,
                label: 'Custom',
                count: analytics.customCount,
                percent: (analytics.customCount / total * 100).round(),
              ),
              const SizedBox(width: 16),
              _TypeLabel(
                color: AppColors.gold,
                label: 'Deep Work',
                count: analytics.deepWorkCount,
                percent: (analytics.deepWorkCount / total * 100).round(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TypeLabel extends StatelessWidget {
  final Color color;
  final String label;
  final int count;
  final int percent;

  const _TypeLabel({
    required this.color,
    required this.label,
    required this.count,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$label $count ($percent%)',
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textLight,
          ),
        ),
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  final SessionRecord session;

  const _SessionTile({required this.session});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final color = switch (session.type) {
      'pomodoro' => AppColors.primary,
      'custom' => AppColors.secondary,
      'deep_work' => AppColors.gold,
      _ => AppColors.textLight,
    };

    final icon = switch (session.type) {
      'pomodoro' => Pixel.hourglass,
      'custom' => Pixel.clock,
      'deep_work' => Pixel.zap,
      _ => Pixel.hourglass,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkCard.withValues(alpha: 0.6)
            : Colors.grey.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.typeLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
                Text(
                  _formatDate(session.startedAt),
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textLight,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${session.durationMinutes}m',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Pixel.coin, color: AppColors.gold, size: 12),
                  const SizedBox(width: 2),
                  Text(
                    '+${session.xpEarned}',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sessionDay = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(sessionDay).inDays;

    final time =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

    if (diff == 0) return 'Today at $time';
    if (diff == 1) return 'Yesterday at $time';
    if (diff < 7) return '${diff}d ago at $time';

    return '${dt.day}/${dt.month}/${dt.year} at $time';
  }
}
