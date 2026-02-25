import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/features/city/domain/city_milestone.dart';

void main() {
  group('CityMilestone definitions', () {
    test('has 4 milestones', () {
      expect(CityMilestone.all.length, 4);
    });

    test('milestones are ordered by requiredQuests', () {
      for (int i = 1; i < CityMilestone.all.length; i++) {
        expect(
          CityMilestone.all[i].requiredQuests,
          greaterThan(CityMilestone.all[i - 1].requiredQuests),
        );
      }
    });

    test('all milestones have unique IDs', () {
      final ids = CityMilestone.all.map((m) => m.id).toSet();
      expect(ids.length, CityMilestone.all.length);
    });
  });

  group('CityMilestone.currentMilestone', () {
    test('0 quests returns null', () {
      expect(CityMilestone.currentMilestone(0), isNull);
    });

    test('3 quests returns Village', () {
      final ms = CityMilestone.currentMilestone(3);
      expect(ms?.title, 'Village');
    });

    test('7 quests returns Town', () {
      final ms = CityMilestone.currentMilestone(7);
      expect(ms?.title, 'Town');
    });

    test('12 quests returns City', () {
      final ms = CityMilestone.currentMilestone(12);
      expect(ms?.title, 'City');
    });

    test('18 quests returns Metropolis', () {
      final ms = CityMilestone.currentMilestone(18);
      expect(ms?.title, 'Metropolis');
    });

    test('5 quests returns Village (highest achieved)', () {
      final ms = CityMilestone.currentMilestone(5);
      expect(ms?.title, 'Village');
    });
  });

  group('CityMilestone.nextMilestone', () {
    test('0 quests next is Village', () {
      final ms = CityMilestone.nextMilestone(0);
      expect(ms?.title, 'Village');
    });

    test('3 quests next is Town', () {
      final ms = CityMilestone.nextMilestone(3);
      expect(ms?.title, 'Town');
    });

    test('18+ quests next is null', () {
      expect(CityMilestone.nextMilestone(20), isNull);
    });
  });
}
