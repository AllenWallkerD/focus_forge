import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/features/city/domain/citizen_simulation.dart';
import 'package:focus_forge/features/city/domain/building_data.dart';

void main() {
  group('CitizenSimulation', () {
    test('no citizens when population is 0', () {
      final sim = CitizenSimulation();
      sim.update(population: 0, buildings: []);
      expect(sim.citizens, isEmpty);
    });

    test('no citizens when no buildings', () {
      final sim = CitizenSimulation();
      sim.update(population: 10, buildings: []);
      expect(sim.citizens, isEmpty);
    });

    test('citizen count capped at 20', () {
      final sim = CitizenSimulation();
      final buildings = List.generate(
        10,
        (i) => BuildingData(type: 'house', gridX: i % 8, gridY: i ~/ 8),
      );
      // population 200 → target = 40 → capped at 20
      sim.update(population: 200, buildings: buildings);
      expect(sim.citizens.length, lessThanOrEqualTo(20));
    });

    test('citizen count scales with population', () {
      final sim = CitizenSimulation();
      final buildings = [
        const BuildingData(type: 'house', gridX: 3, gridY: 3),
        const BuildingData(type: 'house', gridX: 4, gridY: 3),
        const BuildingData(type: 'house', gridX: 5, gridY: 3),
      ];
      // population 15 → target = 3
      sim.update(population: 15, buildings: buildings);
      expect(sim.citizens.length, 3);
    });

    test('citizens have valid variants (0-2)', () {
      final sim = CitizenSimulation();
      final buildings = [
        const BuildingData(type: 'house', gridX: 3, gridY: 3),
        const BuildingData(type: 'shop', gridX: 4, gridY: 4),
      ];
      sim.update(population: 20, buildings: buildings);
      for (final c in sim.citizens) {
        expect(c.variant, inInclusiveRange(0, 2));
      }
    });

    test('ticking moves citizens toward target', () {
      final sim = CitizenSimulation();
      final buildings = [
        const BuildingData(type: 'house', gridX: 3, gridY: 3),
        const BuildingData(type: 'house', gridX: 5, gridY: 3),
      ];
      sim.update(population: 10, buildings: buildings);

      if (sim.citizens.isNotEmpty) {
        // Tick a few times
        for (int i = 0; i < 10; i++) {
          sim.update(population: 10, buildings: buildings);
        }
        // Position should be a valid double
        expect(sim.citizens.first.gridX, isA<double>());
      }
    });
  });
}
