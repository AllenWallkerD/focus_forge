import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/city_constants.dart';
import '../../../core/theme/app_colors.dart';

import 'package:pixelarticons/pixel.dart';
import '../domain/building_data.dart';
import '../domain/building_upgrade_notifier.dart';
import '../domain/city_notifier.dart';

/// Shows a modal bottom sheet with building details, level stars,
/// health bar, and an upgrade button.
Future<void> showBuildingDetailSheet(
  BuildContext context,
  BuildingData building,
) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BuildingDetailSheet(building: building),
  );
}

class _BuildingDetailSheet extends ConsumerWidget {
  final BuildingData building;

  const _BuildingDetailSheet({required this.building});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final city = ref.watch(cityProvider);
    final upgradeState = ref.watch(buildingUpgradeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Find the latest version of this building from city state
    final current = city.buildings.cast<BuildingData?>().firstWhere(
          (b) => b?.id == building.id,
          orElse: () => building,
        ) ?? building;

    final visual = BuildingData.getVisual(current.type);
    final isMaxLevel = current.level >= CityConstants.maxBuildingLevel;
    final upgradeCost = visual.upgradeCost(current.level);
    final canAfford = upgradeCost != null && city.totalXp >= upgradeCost;
    final isUpgrading = upgradeState is AsyncLoading;
    final population = CityConstants.populationPerBuilding(current.level);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Building icon + name
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: visual.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(visual.icon, color: visual.color, size: 36),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visual.label,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Position (${current.gridX}, ${current.gridY})',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Level stars
          Row(
            children: [
              Text(
                'Level ${current.level}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              ...List.generate(CityConstants.maxBuildingLevel, (i) {
                final filled = i < current.level;
                return Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Icon(
                    filled ? Pixel.coin : Pixel.circle,
                    color: filled ? AppColors.gold : Colors.grey,
                    size: 22,
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 16),

          // Stats row
          Row(
            children: [
              _StatChip(
                icon: Pixel.heart,
                label: '${current.health}%',
                color: current.health > 50 ? Colors.green : Colors.red,
              ),
              const SizedBox(width: 12),
              _StatChip(
                icon: Pixel.users,
                label: '$population',
                color: AppColors.primary,
              ),
              if (current.placedAt != null) ...[
                const SizedBox(width: 12),
                _StatChip(
                  icon: Pixel.calendar,
                  label: _formatDate(current.placedAt!),
                  color: AppColors.textLight,
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // Health bar
          _HealthBar(health: current.health),
          const SizedBox(height: 24),

          // Upgrade button
          if (!isMaxLevel)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: canAfford && !isUpgrading
                    ? () async {
                        final success = await ref
                            .read(buildingUpgradeProvider.notifier)
                            .upgradeBuilding(current.id!);
                        if (success && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: canAfford
                      ? AppColors.gold
                      : Colors.grey.withValues(alpha: 0.3),
                  foregroundColor: Colors.black87,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isUpgrading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Pixel.arrowup, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Upgrade to Level ${current.level + 1}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Pixel.coin, color: AppColors.gold, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '$upgradeCost XP',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          if (isMaxLevel)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Pixel.trophy,
                      color: AppColors.gold, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Max Level Reached!',
                    style: TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthBar extends StatelessWidget {
  final int health;

  const _HealthBar({required this.health});

  @override
  Widget build(BuildContext context) {
    final color = health > 70
        ? Colors.green
        : health > 50
            ? Colors.orange
            : Colors.red;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Health',
              style: TextStyle(fontSize: 13, color: AppColors.textLight),
            ),
            Text(
              '$health%',
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: health / 100,
            backgroundColor: color.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}
