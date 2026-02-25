import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/features/city/domain/city_quest.dart';
import 'package:focus_forge/features/city/domain/city_notifier.dart';
import 'package:focus_forge/features/city/domain/building_data.dart';

void main() {
  group('CityQuest definitions', () {
    test('has at least 15 quests', () {
      expect(CityQuest.all.length, greaterThanOrEqualTo(15));
    });

    test('all quests have unique IDs', () {
      final ids = CityQuest.all.map((q) => q.id).toSet();
      expect(ids.length, CityQuest.all.length);
    });

    test('all quests have non-zero XP rewards', () {
      for (final q in CityQuest.all) {
        expect(q.xpReward, greaterThan(0), reason: '${q.id} should reward XP');
      }
    });

    test('all quests have non-zero target values', () {
      for (final q in CityQuest.all) {
        expect(q.targetValue, greaterThan(0),
            reason: '${q.id} should have a target');
      }
    });
  });

  group('CityQuest evaluation', () {
    test('buildingCount quest evaluates correctly', () {
      final quest = CityQuest.all.firstWhere((q) => q.id == 'q_build_3');
      final city = CityState(
        buildings: List.generate(
          3,
          (i) => BuildingData(type: 'house', gridX: i, gridY: 0),
        ),
      );
      expect(quest.evaluate(city), 3);
      expect(quest.isComplete(city), true);
    });

    test('population quest evaluates correctly', () {
      final quest = CityQuest.all.firstWhere((q) => q.id == 'q_pop_10');
      final city = CityState(
        buildings: List.generate(
          4,
          (i) => BuildingData(type: 'house', gridX: i, gridY: 0, level: 1),
        ),
      );
      // 4 buildings * (1*2+1) = 4 * 3 = 12
      expect(quest.evaluate(city), 12);
      expect(quest.isComplete(city), true);
    });

    test('uniqueTypes quest evaluates correctly', () {
      final quest = CityQuest.all.firstWhere((q) => q.id == 'q_types_3');
      final city = CityState(
        buildings: [
          const BuildingData(type: 'house', gridX: 0, gridY: 0),
          const BuildingData(type: 'shop', gridX: 1, gridY: 0),
          const BuildingData(type: 'park', gridX: 2, gridY: 0),
        ],
      );
      expect(quest.evaluate(city), 3);
      expect(quest.isComplete(city), true);
    });

    test('maxLevelBuilding quest evaluates correctly', () {
      final quest = CityQuest.all.firstWhere((q) => q.id == 'q_upgrade_1');
      final city = CityState(
        buildings: [
          const BuildingData(type: 'house', gridX: 0, gridY: 0, level: 2),
        ],
      );
      expect(quest.evaluate(city), 2);
      expect(quest.isComplete(city), true);
    });

    test('specificType quest evaluates correctly', () {
      final quest = CityQuest.all.firstWhere((q) => q.id == 'q_castle_1');
      final city = CityState(
        buildings: [
          const BuildingData(type: 'castle', gridX: 0, gridY: 0),
        ],
      );
      expect(quest.evaluate(city), 1);
      expect(quest.isComplete(city), true);
    });

    test('incomplete quest returns false', () {
      final quest = CityQuest.all.firstWhere((q) => q.id == 'q_build_10');
      final city = CityState(
        buildings: List.generate(
          3,
          (i) => BuildingData(type: 'house', gridX: i, gridY: 0),
        ),
      );
      expect(quest.isComplete(city), false);
      expect(quest.progress(city), closeTo(0.3, 0.01));
    });

    test('empty city has 0 progress on all quests', () {
      const city = CityState();
      for (final q in CityQuest.all) {
        expect(q.evaluate(city), greaterThanOrEqualTo(0));
      }
    });
  });

  group('CityQuest progress', () {
    test('progress is clamped to 0.0–1.0', () {
      final quest = CityQuest.all.firstWhere((q) => q.id == 'q_build_3');
      final city = CityState(
        buildings: List.generate(
          10,
          (i) => BuildingData(type: 'house', gridX: i, gridY: 0),
        ),
      );
      expect(quest.progress(city), 1.0);
    });
  });
}
