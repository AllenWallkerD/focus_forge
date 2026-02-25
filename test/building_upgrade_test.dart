import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/core/constants/city_constants.dart';
import 'package:focus_forge/features/city/domain/building_data.dart';

void main() {
  group('BuildingVisual upgrade costs', () {
    test('default upgradeCosts has 5 entries', () {
      final visual = BuildingData.getVisual('cottage');
      expect(visual.upgradeCosts.length, 5);
    });

    test('upgrade cost from level 1 to 2 is 50', () {
      final visual = BuildingData.getVisual('house');
      expect(visual.upgradeCost(1), 50);
    });

    test('upgrade cost from level 2 to 3 is 120', () {
      final visual = BuildingData.getVisual('house');
      expect(visual.upgradeCost(2), 120);
    });

    test('upgrade cost from level 3 to 4 is 250', () {
      final visual = BuildingData.getVisual('shop');
      expect(visual.upgradeCost(3), 250);
    });

    test('upgrade cost from level 4 to 5 is 500', () {
      final visual = BuildingData.getVisual('castle');
      expect(visual.upgradeCost(4), 500);
    });

    test('upgrade cost at max level returns null', () {
      final visual = BuildingData.getVisual('house');
      expect(visual.upgradeCost(5), isNull);
    });

    test('upgrade cost for level 0 returns 0 (initial level)', () {
      final visual = BuildingData.getVisual('house');
      expect(visual.upgradeCost(0), 0);
    });

    test('maxLevel defaults to 5', () {
      final visual = BuildingData.getVisual('cottage');
      expect(visual.maxLevel, 5);
    });
  });

  group('CityConstants upgrade values', () {
    test('maxBuildingLevel is 5', () {
      expect(CityConstants.maxBuildingLevel, 5);
    });

    test('upgradeCosts has 5 entries', () {
      expect(CityConstants.upgradeCosts.length, 5);
    });

    test('upgradeCosts match expected values', () {
      expect(CityConstants.upgradeCosts, [0, 50, 120, 250, 500]);
    });
  });

  group('CityConstants.populationPerBuilding', () {
    test('level 1 gives 3 population', () {
      expect(CityConstants.populationPerBuilding(1), 3);
    });

    test('level 2 gives 5 population', () {
      expect(CityConstants.populationPerBuilding(2), 5);
    });

    test('level 3 gives 7 population', () {
      expect(CityConstants.populationPerBuilding(3), 7);
    });

    test('level 4 gives 9 population', () {
      expect(CityConstants.populationPerBuilding(4), 9);
    });

    test('level 5 gives 11 population', () {
      expect(CityConstants.populationPerBuilding(5), 11);
    });
  });

  group('BuildingData level and copyWith', () {
    test('default level is 1', () {
      const b = BuildingData(type: 'house', gridX: 0, gridY: 0);
      expect(b.level, 1);
    });

    test('copyWith preserves fields', () {
      const b = BuildingData(
        type: 'house',
        gridX: 2,
        gridY: 3,
        health: 80,
        id: 'abc',
        level: 3,
      );
      final upgraded = b.copyWith(level: 4);
      expect(upgraded.level, 4);
      expect(upgraded.type, 'house');
      expect(upgraded.gridX, 2);
      expect(upgraded.gridY, 3);
      expect(upgraded.health, 80);
      expect(upgraded.id, 'abc');
    });
  });
}
