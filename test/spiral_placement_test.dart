import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/core/constants/city_constants.dart';

/// Re-implements the static _findEmptySpot + _isValidPlacement logic for
/// testing (they're private in CityRepository, so we mirror the algorithm).

const _cardinalDirs = [(1, 0), (-1, 0), (0, 1), (0, -1)];

bool _isValidPlacement(int x, int y, Set<String> occupied) {
  int newCount = 0;
  for (final (dx, dy) in _cardinalDirs) {
    if (occupied.contains('${x + dx},${y + dy}')) newCount++;
  }
  if (newCount > CityConstants.maxCardinalNeighbors) return false;

  for (final (dx, dy) in _cardinalDirs) {
    final nx = x + dx;
    final ny = y + dy;
    if (!occupied.contains('$nx,$ny')) continue;

    int count = 1;
    for (final (dx2, dy2) in _cardinalDirs) {
      final nnx = nx + dx2;
      final nny = ny + dy2;
      if (nnx == x && nny == y) continue;
      if (occupied.contains('$nnx,$nny')) count++;
    }
    if (count > CityConstants.maxCardinalNeighbors) return false;
  }

  return true;
}

(int, int)? findEmptySpot(Set<String> occupied) {
  const gridSize = CityConstants.gridSize;
  const center = gridSize ~/ 2;

  for (int r = 0; r < gridSize; r++) {
    for (int dx = -r; dx <= r; dx++) {
      for (int dy = -r; dy <= r; dy++) {
        if (r > 0 && dx.abs() != r && dy.abs() != r) continue;

        final x = center + dx;
        final y = center + dy;

        if (x >= 0 && x < gridSize && y >= 0 && y < gridSize) {
          if (!occupied.contains('$x,$y') &&
              _isValidPlacement(x, y, occupied)) {
            return (x, y);
          }
        }
      }
    }
  }

  return null;
}

void main() {
  group('Spiral placement algorithm', () {
    test('first building goes to center', () {
      const center = CityConstants.gridSize ~/ 2;
      final result = findEmptySpot({});
      expect(result, (center, center));
    });

    test('second building goes adjacent to center', () {
      const center = CityConstants.gridSize ~/ 2;
      final result = findEmptySpot({'$center,$center'});
      expect(result, isNotNull);
      final (x, y) = result!;
      // Should be within 1 step of center
      expect((x - center).abs(), lessThanOrEqualTo(1));
      expect((y - center).abs(), lessThanOrEqualTo(1));
    });

    test('places buildings outward from center', () {
      const center = CityConstants.gridSize ~/ 2;
      final occupied = <String>{};
      final positions = <(int, int)>[];

      for (int i = 0; i < 10; i++) {
        final spot = findEmptySpot(occupied);
        expect(spot, isNotNull);
        occupied.add('${spot!.$1},${spot.$2}');
        positions.add(spot);
      }

      // First placement should be closer to center than later ones
      double distFromCenter((int, int) p) {
        return ((p.$1 - center).abs() + (p.$2 - center).abs()).toDouble();
      }

      // Average distance of first 3 should be less than last 3
      final earlyAvg =
          positions.take(3).map(distFromCenter).reduce((a, b) => a + b) / 3;
      final lateAvg = positions
          .skip(7)
          .take(3)
          .map(distFromCenter)
          .reduce((a, b) => a + b) / 3;
      expect(earlyAvg, lessThanOrEqualTo(lateAvg));
    });

    test('returns null when no valid position exists', () {
      // Fill every cell — no empty spots at all
      final occupied = <String>{};
      for (int x = 0; x < CityConstants.gridSize; x++) {
        for (int y = 0; y < CityConstants.gridSize; y++) {
          occupied.add('$x,$y');
        }
      }
      expect(findEmptySpot(occupied), isNull);
    });

    test('all positions stay within grid bounds', () {
      final occupied = <String>{};
      int placed = 0;
      for (int i = 0; i < CityConstants.maxBuildings; i++) {
        final spot = findEmptySpot(occupied);
        if (spot == null) break;
        expect(spot.$1, greaterThanOrEqualTo(0));
        expect(spot.$1, lessThan(CityConstants.gridSize));
        expect(spot.$2, greaterThanOrEqualTo(0));
        expect(spot.$2, lessThan(CityConstants.gridSize));
        occupied.add('${spot.$1},${spot.$2}');
        placed++;
      }
      // With spacing constraints some cells may be unreachable
      expect(placed, greaterThan(0));
    });

    test('never returns an already-occupied spot', () {
      final occupied = <String>{};
      for (int i = 0; i < CityConstants.maxBuildings; i++) {
        final spot = findEmptySpot(occupied);
        if (spot == null) break;
        final key = '${spot.$1},${spot.$2}';
        expect(occupied.contains(key), false,
            reason: 'Returned occupied spot $key on iteration $i');
        occupied.add(key);
      }
    });

    test('no building exceeds maxCardinalNeighbors', () {
      final occupied = <String>{};
      for (int i = 0; i < CityConstants.maxBuildings; i++) {
        final spot = findEmptySpot(occupied);
        if (spot == null) break;
        occupied.add('${spot.$1},${spot.$2}');
      }

      // Verify every placed building has at most maxCardinalNeighbors
      for (final key in occupied) {
        final parts = key.split(',');
        final x = int.parse(parts[0]);
        final y = int.parse(parts[1]);
        int neighbors = 0;
        for (final (dx, dy) in _cardinalDirs) {
          if (occupied.contains('${x + dx},${y + dy}')) neighbors++;
        }
        expect(neighbors, lessThanOrEqualTo(CityConstants.maxCardinalNeighbors),
            reason: 'Building at ($x,$y) has $neighbors cardinal neighbors');
      }
    });

    test('places a reasonable number of buildings', () {
      final occupied = <String>{};
      int placed = 0;
      for (int i = 0; i < CityConstants.maxBuildings; i++) {
        final spot = findEmptySpot(occupied);
        if (spot == null) break;
        occupied.add('${spot.$1},${spot.$2}');
        placed++;
      }
      // With max 2 cardinal neighbors we should still fit a good number
      expect(placed, greaterThanOrEqualTo(20));
    });
  });
}
