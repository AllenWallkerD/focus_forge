import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/city_constants.dart';
import '../../../services/sound_service.dart';
import '../../../services/supabase_service.dart';
import '../../../shared/providers/app_notification_provider.dart';
import '../data/city_repository.dart';
import 'building_data.dart';
import 'city_notifier.dart';

class BuildingUpgradeNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Attempt to upgrade the building with the given [buildingId].
  /// Checks XP, calls repo, plays sound, and refreshes city state.
  Future<bool> upgradeBuilding(String buildingId) async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return false;

    final city = ref.read(cityProvider);

    // Find the building
    final building = city.buildings.cast<BuildingData?>().firstWhere(
          (b) => b?.id == buildingId,
          orElse: () => null,
        );
    if (building == null) return false;

    // Check max level
    if (building.level >= CityConstants.maxBuildingLevel) {
      ref.read(appNotificationProvider.notifier).show(
            'This building is already at max level!',
          );
      return false;
    }

    // Get upgrade cost
    final visual = BuildingData.getVisual(building.type);
    final cost = visual.upgradeCost(building.level);
    if (cost == null) return false;

    // Check XP
    if (city.totalXp < cost) {
      ref.read(appNotificationProvider.notifier).show(
            'Not enough XP! Need $cost, have ${city.totalXp}.',
            isError: true,
          );
      return false;
    }

    state = const AsyncLoading();

    final repo = ref.read(cityRepositoryProvider);
    final newLevel = await repo.upgradeBuilding(
      userId: userId,
      buildingId: buildingId,
      currentLevel: building.level,
      xpCost: cost,
    );

    if (newLevel != null) {
      state = const AsyncData(null);
      ref.read(soundServiceProvider).playXpEarned();
      ref.read(appNotificationProvider.notifier).show(
            '${visual.label} upgraded to level $newLevel!',
          );
      // Refresh the city to pick up new XP/level values
      await ref.read(cityProvider.notifier).refresh();
      return true;
    } else {
      state = const AsyncData(null);
      ref.read(appNotificationProvider.notifier).show(
            'Upgrade failed. Please try again.',
            isError: true,
          );
      return false;
    }
  }
}

final buildingUpgradeProvider =
    NotifierProvider<BuildingUpgradeNotifier, AsyncValue<void>>(
  () => BuildingUpgradeNotifier(),
);
