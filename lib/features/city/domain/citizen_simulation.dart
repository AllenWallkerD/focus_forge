import 'dart:math';
import '../../../core/constants/city_constants.dart';
import 'building_data.dart';

class Citizen {
  double gridX;
  double gridY;
  int targetX;
  int targetY;
  int variant; // 0, 1, or 2 — sprite variant
  double speed;

  Citizen({
    required this.gridX,
    required this.gridY,
    required this.targetX,
    required this.targetY,
    required this.variant,
    this.speed = 0.02,
  });
}

class CitizenSimulation {
  static const int maxCitizens = 20;

  final List<Citizen> citizens = [];
  final Random _rng = Random();

  /// Rebuild citizens list based on current population and buildings.
  void update({
    required int population,
    required List<BuildingData> buildings,
  }) {
    final targetCount = (population / 5).clamp(0, maxCitizens).toInt();

    // Build set of road cells (cells adjacent to buildings but not on buildings)
    final buildingCells = <(int, int)>{};
    for (final b in buildings) {
      buildingCells.add((b.gridX, b.gridY));
    }

    final roadCells = <(int, int)>[];
    for (final b in buildings) {
      for (final (dx, dy) in _cardinalDirs) {
        final nx = b.gridX + dx;
        final ny = b.gridY + dy;
        if (nx >= 0 &&
            nx < CityConstants.gridSize &&
            ny >= 0 &&
            ny < CityConstants.gridSize &&
            !buildingCells.contains((nx, ny))) {
          if (!roadCells.contains((nx, ny))) {
            roadCells.add((nx, ny));
          }
        }
      }
    }

    if (roadCells.isEmpty) {
      citizens.clear();
      return;
    }

    // Add or remove citizens to match target count
    while (citizens.length < targetCount && roadCells.isNotEmpty) {
      final start = roadCells[_rng.nextInt(roadCells.length)];
      final target = roadCells[_rng.nextInt(roadCells.length)];
      citizens.add(Citizen(
        gridX: start.$1.toDouble(),
        gridY: start.$2.toDouble(),
        targetX: target.$1,
        targetY: target.$2,
        variant: _rng.nextInt(3),
        speed: 0.015 + _rng.nextDouble() * 0.015,
      ));
    }
    while (citizens.length > targetCount) {
      citizens.removeLast();
    }

    // Tick each citizen toward target
    for (final c in citizens) {
      final dx = c.targetX - c.gridX;
      final dy = c.targetY - c.gridY;
      final dist = sqrt(dx * dx + dy * dy);

      if (dist < 0.1) {
        // Arrived — pick new target
        final newTarget = roadCells[_rng.nextInt(roadCells.length)];
        c.targetX = newTarget.$1;
        c.targetY = newTarget.$2;
      } else {
        // Move toward target
        c.gridX += (dx / dist) * c.speed;
        c.gridY += (dy / dist) * c.speed;
      }
    }
  }

  static const _cardinalDirs = [(1, 0), (-1, 0), (0, 1), (0, -1)];
}
