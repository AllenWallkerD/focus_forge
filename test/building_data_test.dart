import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/features/city/domain/building_data.dart';
import 'package:focus_forge/core/constants/city_constants.dart';

void main() {
  group('BuildingData', () {
    test('defaults health to 100', () {
      const b = BuildingData(type: 'house', gridX: 0, gridY: 0);
      expect(b.health, 100);
    });

    test('id defaults to null', () {
      const b = BuildingData(type: 'house', gridX: 0, gridY: 0);
      expect(b.id, isNull);
    });

    test('level defaults to 1', () {
      const b = BuildingData(type: 'house', gridX: 0, gridY: 0);
      expect(b.level, 1);
    });

    test('placedAt defaults to null', () {
      const b = BuildingData(type: 'house', gridX: 0, gridY: 0);
      expect(b.placedAt, isNull);
    });
  });

  group('BuildingData.getVisual', () {
    test('every known building type has a visual', () {
      for (final type in CityConstants.buildingTypes) {
        final visual = BuildingData.getVisual(type);
        expect(visual.label, isNotEmpty);
        expect(visual.minXp, greaterThanOrEqualTo(0));
      }
    });

    test('house visual has correct label', () {
      final visual = BuildingData.getVisual('house');
      expect(visual.label, 'House');
    });

    test('shop visual has correct label', () {
      final visual = BuildingData.getVisual('shop');
      expect(visual.label, 'Shop');
    });

    test('landmark maps to temple visual', () {
      final visual = BuildingData.getVisual('landmark');
      expect(visual.label, 'Temple');
    });

    test('park visual has correct label', () {
      final visual = BuildingData.getVisual('park');
      expect(visual.label, 'Park');
    });

    test('factory visual has correct label', () {
      final visual = BuildingData.getVisual('factory');
      expect(visual.label, 'Factory');
    });

    test('new building types have correct labels', () {
      expect(BuildingData.getVisual('cottage').label, 'Cottage');
      expect(BuildingData.getVisual('bakery').label, 'Bakery');
      expect(BuildingData.getVisual('library').label, 'Library');
      expect(BuildingData.getVisual('tower').label, 'Tower');
      expect(BuildingData.getVisual('temple').label, 'Temple');
      expect(BuildingData.getVisual('castle').label, 'Castle');
    });

    test('unknown type returns fallback visual', () {
      final visual = BuildingData.getVisual('unknown_type');
      expect(visual.label, 'unknown_type');
      expect(visual.minXp, 0);
    });

    test('minXp values match expected tiers', () {
      expect(BuildingData.getVisual('cottage').minXp, 50);
      expect(BuildingData.getVisual('house').minXp, 75);
      expect(BuildingData.getVisual('park').minXp, 30);
      expect(BuildingData.getVisual('bakery').minXp, 100);
      expect(BuildingData.getVisual('shop').minXp, 130);
      expect(BuildingData.getVisual('library').minXp, 150);
      expect(BuildingData.getVisual('factory').minXp, 200);
      expect(BuildingData.getVisual('tower').minXp, 250);
      expect(BuildingData.getVisual('temple').minXp, 300);
      expect(BuildingData.getVisual('castle').minXp, 400);
    });
  });
}
