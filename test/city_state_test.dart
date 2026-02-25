import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/features/city/domain/city_notifier.dart';
import 'package:focus_forge/core/constants/city_constants.dart';
import 'package:focus_forge/features/city/domain/building_data.dart';

void main() {
  group('CityState defaults', () {
    test('starts with defaults', () {
      const state = CityState();
      expect(state.name, 'My City');
      expect(state.level, 1);
      expect(state.totalXp, 0);
      expect(state.buildings, isEmpty);
      expect(state.isLoading, true);
      expect(state.fromCache, false);
      expect(state.error, isNull);
    });
  });

  group('CityState.xpForNextLevel', () {
    test('level 1 needs 500 XP', () {
      const state = CityState(level: 1);
      expect(state.xpForNextLevel, 500);
    });

    test('level 5 needs 2500 XP', () {
      const state = CityState(level: 5);
      expect(state.xpForNextLevel, 2500);
    });
  });

  group('CityState.levelProgress', () {
    test('0 XP is 0.0 progress', () {
      const state = CityState(level: 1, totalXp: 0);
      expect(state.levelProgress, 0.0);
    });

    test('250 XP at level 1 is 0.5 progress', () {
      const state = CityState(level: 1, totalXp: 250);
      expect(state.levelProgress, 0.5);
    });

    test('500 XP at level 1 is 1.0 (ready to level up)', () {
      const state = CityState(level: 1, totalXp: 500);
      expect(state.levelProgress, 1.0);
    });
  });

  group('CityState.isGridFull', () {
    test('empty grid is not full', () {
      const state = CityState();
      expect(state.isGridFull, false);
    });

    test('grid with max buildings is full', () {
      final buildings = List.generate(
        CityConstants.maxBuildings,
        (i) => BuildingData(
          type: 'house',
          gridX: i % CityConstants.gridSize,
          gridY: i ~/ CityConstants.gridSize,
        ),
      );
      final state = CityState(buildings: buildings);
      expect(state.isGridFull, true);
    });

    test('grid with one less than max is not full', () {
      final buildings = List.generate(
        CityConstants.maxBuildings - 1,
        (i) => BuildingData(
          type: 'house',
          gridX: i % CityConstants.gridSize,
          gridY: i ~/ CityConstants.gridSize,
        ),
      );
      final state = CityState(buildings: buildings);
      expect(state.isGridFull, false);
    });
  });

  group('CityState.population', () {
    test('empty city has 0 population', () {
      const state = CityState();
      expect(state.population, 0);
    });

    test('level 1 buildings each contribute 3', () {
      final state = CityState(
        buildings: List.generate(
          5,
          (i) => BuildingData(type: 'house', gridX: i, gridY: 0, level: 1),
        ),
      );
      expect(state.population, 15); // 5 * 3
    });

    test('mixed level buildings sum correctly', () {
      const state = CityState(
        buildings: [
          BuildingData(type: 'house', gridX: 0, gridY: 0, level: 1), // 3
          BuildingData(type: 'shop', gridX: 1, gridY: 0, level: 3), // 7
          BuildingData(type: 'castle', gridX: 2, gridY: 0, level: 5), // 11
        ],
      );
      expect(state.population, 21); // 3 + 7 + 11
    });
  });

  group('CityState.copyWith', () {
    test('preserves unchanged fields', () {
      const original = CityState(name: 'Test City', level: 3, totalXp: 1200);
      final copied = original.copyWith(level: 4);
      expect(copied.name, 'Test City');
      expect(copied.level, 4);
      expect(copied.totalXp, 1200);
    });

    test('error can be set to null via copyWith', () {
      const state = CityState(error: 'some error');
      final cleared = state.copyWith(error: null);
      expect(cleared.error, isNull);
    });
  });
}
