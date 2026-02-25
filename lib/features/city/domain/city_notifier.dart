import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/city_constants.dart';
import '../data/city_repository.dart';
import '../../streaks/data/streak_repository.dart';
import '../../../shared/providers/session_event_provider.dart';
import '../../../shared/providers/app_notification_provider.dart';
import '../../../services/supabase_service.dart';
import '../../../services/sound_service.dart';
import 'building_data.dart';

class CityState {
  final String name;
  final int level;
  final int totalXp;
  final List<BuildingData> buildings;
  final bool isLoading;
  final bool fromCache;
  final String? error;

  const CityState({
    this.name = 'My City',
    this.level = 1,
    this.totalXp = 0,
    this.buildings = const [],
    this.isLoading = true,
    this.fromCache = false,
    this.error,
  });

  CityState copyWith({
    String? name,
    int? level,
    int? totalXp,
    List<BuildingData>? buildings,
    bool? isLoading,
    bool? fromCache,
    String? error,
  }) {
    return CityState(
      name: name ?? this.name,
      level: level ?? this.level,
      totalXp: totalXp ?? this.totalXp,
      buildings: buildings ?? this.buildings,
      isLoading: isLoading ?? this.isLoading,
      fromCache: fromCache ?? this.fromCache,
      error: error,
    );
  }

  int get xpForNextLevel => CityConstants.xpForLevel(level);
  double get levelProgress => totalXp / xpForNextLevel;
  bool get isGridFull => buildings.length >= CityConstants.maxBuildings;

  int get population => buildings.fold(
        0,
        (sum, b) => sum + CityConstants.populationPerBuilding(b.level),
      );
}

class CityNotifier extends Notifier<CityState> {
  @override
  CityState build() {
    ref.listen(sessionCompletedProvider, (_, __) => _loadCity());
    _loadCity();
    return const CityState();
  }

  Future<void> _loadCity() async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    final repo = ref.read(cityRepositoryProvider);

    try {
      // Read state.level AFTER the first await so build() has returned
      // and Riverpod state is initialized.
      final result = await repo.loadCity(userId);
      final previousLevel = state.level;
      if (result == null) {
        state = state.copyWith(isLoading: false);
        return;
      }

      // Apply building decay based on inactivity
      var buildings = result.buildings;
      if (!result.fromCache && result.cityId != null) {
        final streakRepo = ref.read(streakRepositoryProvider);
        final streak = await streakRepo.loadStreak(userId);
        buildings = await repo.applyDecay(
          userId: userId,
          cityId: result.cityId!,
          buildings: buildings,
          lastFocusDate: streak.lastFocusDate,
        );

        final destroyed = result.buildings.length - buildings.length;
        if (destroyed > 0) {
          ref.read(appNotificationProvider.notifier).show(
                '$destroyed building${destroyed > 1 ? 's' : ''} crumbled from neglect!',
                isError: true,
              );
        }
      }

      state = state.copyWith(
        name: result.name,
        level: result.level,
        totalXp: result.totalXp,
        buildings: buildings,
        isLoading: false,
        fromCache: result.fromCache,
      );

      if (result.level > previousLevel && previousLevel > 0) {
        ref.read(soundServiceProvider).playLevelUp();
        ref.read(appNotificationProvider.notifier).show(
              'City leveled up to ${result.level}!',
            );
      }

      if (result.fromCache) {
        ref.read(appNotificationProvider.notifier).show(
              'Showing cached city. Connect to the internet to sync.',
              isError: true,
            );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not load city.',
      );
      ref.read(appNotificationProvider.notifier).show(
            'Could not load city data.',
            isError: true,
          );
    }
  }

  Future<void> refresh() async {
    await _loadCity();
  }
}

final cityProvider = NotifierProvider<CityNotifier, CityState>(() {
  return CityNotifier();
});
