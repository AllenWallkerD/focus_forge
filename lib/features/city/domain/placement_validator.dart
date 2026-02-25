import '../../../core/constants/city_constants.dart';

/// Shared building placement validation used by both city_repository
/// (auto-placement) and city_edit_notifier (manual drag-and-drop).
class PlacementValidator {
  static const cardinalDirs = [(1, 0), (-1, 0), (0, 1), (0, -1)];

  /// Check that placing a building at (x, y) won't give it or any
  /// existing cardinal neighbor more than [CityConstants.maxCardinalNeighbors].
  static bool isValid(int x, int y, Set<String> occupied) {
    int newCount = 0;
    for (final (dx, dy) in cardinalDirs) {
      if (occupied.contains('${x + dx},${y + dy}')) newCount++;
    }
    if (newCount > CityConstants.maxCardinalNeighbors) return false;

    for (final (dx, dy) in cardinalDirs) {
      final nx = x + dx;
      final ny = y + dy;
      if (!occupied.contains('$nx,$ny')) continue;

      int count = 1;
      for (final (dx2, dy2) in cardinalDirs) {
        final nnx = nx + dx2;
        final nny = ny + dy2;
        if (nnx == x && nny == y) continue;
        if (occupied.contains('$nnx,$nny')) count++;
      }
      if (count > CityConstants.maxCardinalNeighbors) return false;
    }

    return true;
  }

  /// Find the nearest empty spot from the grid center using spiral search.
  static (int, int)? findEmptySpot(Set<String> occupied) {
    const gridSize = CityConstants.gridSize;
    const center = gridSize ~/ 2;

    for (int r = 0; r < gridSize; r++) {
      for (int dx = -r; dx <= r; dx++) {
        for (int dy = -r; dy <= r; dy++) {
          if (r > 0 && dx.abs() != r && dy.abs() != r) continue;

          final x = center + dx;
          final y = center + dy;

          if (x >= 0 && x < gridSize && y >= 0 && y < gridSize) {
            if (!occupied.contains('$x,$y') && isValid(x, y, occupied)) {
              return (x, y);
            }
          }
        }
      }
    }

    return null;
  }
}
