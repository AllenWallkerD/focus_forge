class CityConstants {
  static const int gridSize = 12;
  static const int maxBuildings = gridSize * gridSize; // 64

  /// Max cardinal (N/S/E/W) building neighbors a cell may have.
  /// Keeps buildings from visually boxing each other in while still
  /// allowing organic road connections (straight roads, L-turns).
  static const int maxCardinalNeighbors = 2;

  /// XP required to reach the given level.
  static int xpForLevel(int level) => level * 500;

  static const List<String> buildingTypes = [
    'cottage',
    'house',
    'shop',
    'bakery',
    'park',
    'library',
    'factory',
    'tower',
    'temple',
    'castle',
  ];

  // ── Viewport / zoom ──

  static const double canvasSize = 1200.0;
  static const double maxScale = 5.0;
  static const double defaultMinScale = 0.7;
  static const double initialScaleBoost = 1.15;
  static const double zoomInFactor = 1.4;
  static const double zoomOutFactor = 0.7;

  // Decay rates (health lost per inactive day — for future use)
  static const double decayDay1 = 0.05;
  static const double decayDay2 = 0.15;
  static const int crackHealthThreshold = 70;
  static const int destroyHealthThreshold = 50;

  // ── Building upgrades ──

  static const int maxBuildingLevel = 5;

  /// XP cost to upgrade from level N to N+1. Index = current level.
  static const List<int> upgradeCosts = [0, 50, 120, 250, 500];

  /// Population contributed by a single building at the given level.
  static int populationPerBuilding(int level) => level * 2 + 1;
}
