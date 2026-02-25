import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/city_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/supabase_service.dart';
import '../domain/building_data.dart';
import '../domain/placement_validator.dart';

class CityLoadResult {
  final String? cityId;
  final String name;
  final int level;
  final int totalXp;
  final List<BuildingData> buildings;
  final bool fromCache;

  const CityLoadResult({
    this.cityId,
    this.name = 'My City',
    this.level = 1,
    this.totalXp = 0,
    this.buildings = const [],
    this.fromCache = false,
  });
}

class CityRepository {
  final SupabaseClient _remote;
  final AppDatabase _local;

  CityRepository(this._remote, this._local);

  /// Load city data. Tries remote first, falls back to local cache.
  Future<CityLoadResult?> loadCity(String userId) async {
    try {
      // Try remote
      final cityData = await _remote
          .from('cities')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (cityData == null) return null;

      final cityId = cityData['id'] as String;

      final buildingsData = await _remote
          .from('buildings')
          .select()
          .eq('city_id', cityId);

      final buildings = (buildingsData as List).map((b) {
        return BuildingData(
          id: b['id'],
          type: b['type'],
          gridX: b['grid_x'],
          gridY: b['grid_y'],
          health: b['health'] ?? 100,
          level: b['level'] ?? 1,
          placedAt: b['placed_at'] != null
              ? DateTime.tryParse(b['placed_at'])
              : null,
        );
      }).toList();

      // Cache locally for offline access
      await _local.cacheCity(CachedCitiesCompanion(
        id: Value(cityId),
        userId: Value(userId),
        name: Value(cityData['name'] ?? 'My City'),
        level: Value(cityData['level'] ?? 1),
        totalXp: Value(cityData['total_xp'] ?? 0),
      ));
      await _local.cacheBuildingsForCity(
        cityId,
        buildings
            .map((b) => CachedBuildingsCompanion(
                  id: Value(b.id ?? ''),
                  cityId: Value(cityId),
                  type: Value(b.type),
                  gridX: Value(b.gridX),
                  gridY: Value(b.gridY),
                  health: Value(b.health),
                  level: Value(b.level),
                  upgradedAt: Value(b.placedAt),
                ))
            .toList(),
      );

      return CityLoadResult(
        cityId: cityId,
        name: cityData['name'] ?? 'My City',
        level: cityData['level'] ?? 1,
        totalXp: cityData['total_xp'] ?? 0,
        buildings: buildings,
      );
    } catch (e, stack) {
      AppLogger.warning('Remote city load failed, using cache', e, stack);
      return _loadFromCache(userId);
    }
  }

  Future<CityLoadResult?> _loadFromCache(String userId) async {
    final cached = await _local.getCachedCity(userId);
    if (cached == null) return null;

    final buildings = await _local.getCachedBuildings(cached.id);
    return CityLoadResult(
      cityId: cached.id,
      name: cached.name,
      level: cached.level,
      totalXp: cached.totalXp,
      buildings: buildings
          .map((b) => BuildingData(
                id: b.id,
                type: b.type,
                gridX: b.gridX,
                gridY: b.gridY,
                health: b.health,
                level: b.level,
                placedAt: b.upgradedAt,
              ))
          .toList(),
      fromCache: true,
    );
  }

  /// Place a building in the user's city.
  /// Returns null if the grid is full, or the building type on success.
  /// Throws on network error.
  Future<String?> placeBuilding({
    required String userId,
    required String type,
  }) async {
    final cityData = await _remote
        .from('cities')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();

    if (cityData == null) return null;

    final cityId = cityData['id'] as String;

    final existingBuildings = await _remote
        .from('buildings')
        .select('grid_x, grid_y')
        .eq('city_id', cityId);

    final occupied = (existingBuildings as List)
        .map((b) => '${b['grid_x']},${b['grid_y']}')
        .toSet();

    // Check if grid is full
    if (occupied.length >= CityConstants.maxBuildings) {
      return null; // Grid full
    }

    final position = PlacementValidator.findEmptySpot(occupied);
    if (position == null) return null;

    await _remote.from('buildings').insert({
      'city_id': cityId,
      'type': type,
      'grid_x': position.$1,
      'grid_y': position.$2,
    });

    return type;
  }

  /// Apply health decay to buildings based on days since last focus.
  /// Returns updated building list. Removes buildings below destroy threshold.
  Future<List<BuildingData>> applyDecay({
    required String userId,
    required String cityId,
    required List<BuildingData> buildings,
    required DateTime? lastFocusDate,
  }) async {
    if (lastFocusDate == null || buildings.isEmpty) return buildings;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastDay = DateTime(
        lastFocusDate.year, lastFocusDate.month, lastFocusDate.day);
    final daysInactive = today.difference(lastDay).inDays;

    if (daysInactive <= 0) return buildings; // Focused today, no decay

    // Calculate total decay percent
    double decayPercent = 0;
    if (daysInactive >= 1) {
      decayPercent += CityConstants.decayDay1 * 100; // 5% for first day
    }
    if (daysInactive >= 2) {
      decayPercent += CityConstants.decayDay2 * 100 * (daysInactive - 1); // 15% per additional day
    }

    final updatedBuildings = <BuildingData>[];
    final toRemove = <String>[];

    for (final b in buildings) {
      final newHealth = (b.health - decayPercent.round()).clamp(0, 100);
      if (newHealth <= CityConstants.destroyHealthThreshold) {
        if (b.id != null) toRemove.add(b.id!);
      } else {
        updatedBuildings.add(BuildingData(
          id: b.id,
          type: b.type,
          gridX: b.gridX,
          gridY: b.gridY,
          health: newHealth,
          level: b.level,
          placedAt: b.placedAt,
        ));
      }
    }

    // Push health updates remotely (best-effort)
    try {
      for (final b in updatedBuildings) {
        if (b.id != null) {
          await _remote
              .from('buildings')
              .update({'health': b.health}).eq('id', b.id!);
        }
      }
      for (final id in toRemove) {
        await _remote.from('buildings').delete().eq('id', id);
      }
    } catch (e, stack) {
      AppLogger.warning('Decay sync failed', e, stack);
    }

    return updatedBuildings;
  }

  /// Upgrade a building to the next level.
  /// Deducts XP from the city and increments the building level.
  /// Returns the new building level on success, null on failure.
  Future<int?> upgradeBuilding({
    required String userId,
    required String buildingId,
    required int currentLevel,
    required int xpCost,
  }) async {
    if (currentLevel >= CityConstants.maxBuildingLevel) return null;

    final newLevel = currentLevel + 1;

    try {
      // Deduct XP via RPC (reuses the add_xp function with negative value)
      await _remote.rpc('add_xp', params: {
        'p_user_id': userId,
        'p_xp': -xpCost,
      });

      // Upgrade building
      await _remote.from('buildings').update({
        'level': newLevel,
        'upgraded_at': DateTime.now().toIso8601String(),
      }).eq('id', buildingId);

      return newLevel;
    } catch (e, stack) {
      AppLogger.warning('Building upgrade failed', e, stack);
      return null;
    }
  }

  /// Update building positions in batch (for drag rearrange).
  Future<bool> updateBuildingPositions(
    List<BuildingData> buildings,
  ) async {
    try {
      for (final b in buildings) {
        if (b.id == null) continue;
        await _remote.from('buildings').update({
          'grid_x': b.gridX,
          'grid_y': b.gridY,
        }).eq('id', b.id!);
      }
      return true;
    } catch (e, stack) {
      AppLogger.warning('Position update failed', e, stack);
      return false;
    }
  }

}

final cityRepositoryProvider = Provider<CityRepository>((ref) {
  return CityRepository(
    SupabaseService.client,
    ref.read(appDatabaseProvider),
  );
});
