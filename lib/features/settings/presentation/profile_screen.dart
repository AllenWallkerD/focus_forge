import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';

import 'package:pixelarticons/pixel.dart';
import '../../../shared/providers/debug_mode_provider.dart';
import '../../../shared/providers/app_notification_provider.dart';
import '../../../shared/providers/theme_mode_provider.dart';
import '../../auth/data/auth_repository.dart';
import '../../../services/sound_service.dart';
import '../../city/domain/city_notifier.dart';
import '../../analytics/domain/analytics_notifier.dart';
import '../../analytics/domain/analytics_state.dart';
import '../../streaks/presentation/streak_card.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _signingOut = false;

  Future<void> _handleSignOut() async {
    setState(() => _signingOut = true);
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (e) {
      if (mounted) {
        ref.read(appNotificationProvider.notifier).show(
              'Sign out failed. Please try again.',
              isError: true,
            );
        setState(() => _signingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authRepo = ref.read(authRepositoryProvider);
    final user = authRepo.currentUser;
    final isDebug = ref.watch(debugModeProvider);
    final soundEnabled = ref.watch(soundEnabledProvider);
    final themeMode = ref.watch(themeModeProvider);
    final city = ref.watch(cityProvider);
    final analytics = ref.watch(analyticsProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),

            // Avatar + name
            Center(
              child: CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: const Icon(Pixel.user,
                    size: 40, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                user?.userMetadata?['username'] ?? 'User',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                user?.email ?? '',
                style: TextStyle(color: AppColors.textLight),
              ),
            ),

            const SizedBox(height: 24),

            // Stats grid
            _StatsGrid(city: city, analytics: analytics),

            const SizedBox(height: 16),

            // Streak card
            const StreakCard(),

            const SizedBox(height: 12),

            // Social buttons
            Row(
              children: [
                Expanded(
                  child: _ProfileButton(
                    icon: Pixel.trophy,
                    label: 'Leaderboard',
                    color: AppColors.gold,
                    onTap: () => context.push('/leaderboard'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ProfileButton(
                    icon: Pixel.users,
                    label: 'Friends',
                    color: AppColors.secondary,
                    onTap: () => context.push('/friends'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Developer mode toggle
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Developer Mode',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                subtitle: Text(
                  isDebug
                      ? '3-second timers & debug tools enabled'
                      : 'Normal timer durations',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textLight,
                  ),
                ),
                secondary: Icon(
                  Pixel.bug,
                  color: isDebug ? AppColors.gold : AppColors.textLight,
                ),
                value: isDebug,
                activeTrackColor: AppColors.gold,
                onChanged: (value) {
                  ref.read(debugModeProvider.notifier).set(value);
                },
              ),
            ),

            const SizedBox(height: 10),

            // Sound toggle
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Sound & Haptics',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                subtitle: Text(
                  soundEnabled
                      ? 'Sounds and vibrations enabled'
                      : 'Sounds and vibrations disabled',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textLight,
                  ),
                ),
                secondary: Icon(
                  soundEnabled
                      ? Pixel.volume2
                      : Pixel.volumex,
                  color:
                      soundEnabled ? AppColors.primary : AppColors.textLight,
                ),
                value: soundEnabled,
                activeTrackColor: AppColors.primary,
                onChanged: (value) {
                  ref.read(soundEnabledProvider.notifier).set(value);
                },
              ),
            ),

            const SizedBox(height: 10),

            // Appearance toggle
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Pixel.colorsswatch,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Appearance',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(Pixel.sunalt, size: 18),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(Pixel.sun, size: 18),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Pixel.moon, size: 18),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (selected) {
                        ref.read(themeModeProvider.notifier).set(selected.first);
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Sign out
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _signingOut ? null : _handleSignOut,
                icon: _signingOut
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Pixel.logout),
                label: Text(_signingOut ? 'Signing out...' : 'Log Out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final CityState city;
  final AnalyticsState analytics;

  const _StatsGrid({required this.city, required this.analytics});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _MiniStat(
          icon: Pixel.coin,
          value: '${city.totalXp}',
          label: 'Total XP',
          color: AppColors.gold,
          isDark: isDark,
        ),
        _MiniStat(
          icon: Pixel.trophy,
          value: 'Lv ${city.level}',
          label: 'City Level',
          color: AppColors.primary,
          isDark: isDark,
        ),
        _MiniStat(
          icon: Pixel.hourglass,
          value: '${analytics.totalSessions}',
          label: 'Sessions',
          color: AppColors.secondary,
          isDark: isDark,
        ),
        _MiniStat(
          icon: Pixel.clock,
          value: _formatMinutes(analytics.totalMinutes),
          label: 'Focus Time',
          color: AppColors.accent,
          isDark: isDark,
        ),
        _MiniStat(
          icon: Pixel.buildings,
          value: '${city.buildings.length}',
          label: 'Buildings',
          color: Colors.teal,
          isDark: isDark,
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

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final bool isDark;

  const _MiniStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.of(context).size.width - 48 - 10) / 2;

    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkCard.withValues(alpha: 0.8)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textLight,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ProfileButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkCard.withValues(alpha: 0.8)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
