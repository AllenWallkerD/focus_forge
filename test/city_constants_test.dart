import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/core/constants/city_constants.dart';

void main() {
  group('CityConstants', () {
    test('grid is 12x12', () {
      expect(CityConstants.gridSize, 12);
      expect(CityConstants.maxBuildings, 144);
    });

    test('XP for level scales linearly', () {
      expect(CityConstants.xpForLevel(1), 500);
      expect(CityConstants.xpForLevel(2), 1000);
      expect(CityConstants.xpForLevel(5), 2500);
      expect(CityConstants.xpForLevel(10), 5000);
    });

    test('building types contains all expected types', () {
      expect(CityConstants.buildingTypes, contains('cottage'));
      expect(CityConstants.buildingTypes, contains('house'));
      expect(CityConstants.buildingTypes, contains('shop'));
      expect(CityConstants.buildingTypes, contains('bakery'));
      expect(CityConstants.buildingTypes, contains('park'));
      expect(CityConstants.buildingTypes, contains('library'));
      expect(CityConstants.buildingTypes, contains('factory'));
      expect(CityConstants.buildingTypes, contains('tower'));
      expect(CityConstants.buildingTypes, contains('temple'));
      expect(CityConstants.buildingTypes, contains('castle'));
      expect(CityConstants.buildingTypes.length, 10);
    });

    test('decay constants are reasonable', () {
      expect(CityConstants.decayDay1, 0.05);
      expect(CityConstants.decayDay2, 0.15);
      expect(CityConstants.crackHealthThreshold, 70);
      expect(CityConstants.destroyHealthThreshold, 50);
      expect(CityConstants.destroyHealthThreshold,
          lessThan(CityConstants.crackHealthThreshold));
    });
  });
}
