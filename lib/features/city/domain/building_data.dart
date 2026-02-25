import 'package:flutter/material.dart';
import 'package:pixelarticons/pixel.dart';
import '../../../core/theme/app_colors.dart';

class BuildingData {
  final String type;
  final int gridX;
  final int gridY;
  final int health;
  final String? id;
  final int level;
  final DateTime? placedAt;

  const BuildingData({
    required this.type,
    required this.gridX,
    required this.gridY,
    this.health = 100,
    this.id,
    this.level = 1,
    this.placedAt,
  });

  BuildingData copyWith({
    String? type,
    int? gridX,
    int? gridY,
    int? health,
    String? id,
    int? level,
    DateTime? placedAt,
  }) {
    return BuildingData(
      type: type ?? this.type,
      gridX: gridX ?? this.gridX,
      gridY: gridY ?? this.gridY,
      health: health ?? this.health,
      id: id ?? this.id,
      level: level ?? this.level,
      placedAt: placedAt ?? this.placedAt,
    );
  }

  static BuildingVisual getVisual(String type) {
    switch (type) {
      case 'cottage':
        return BuildingVisual(
          color: const Color(0xFFD2B48C),
          icon: Pixel.home,
          label: 'Cottage',
          minXp: 50,
        );
      case 'house':
        return BuildingVisual(
          color: const Color(0xFFA5D6A7),
          icon: Pixel.home,
          label: 'House',
          minXp: 75,
        );
      case 'shop':
        return BuildingVisual(
          color: const Color(0xFF64B5F6),
          icon: Pixel.store,
          label: 'Shop',
          minXp: 130,
        );
      case 'bakery':
        return BuildingVisual(
          color: const Color(0xFFFFB74D),
          icon: Pixel.cake,
          label: 'Bakery',
          minXp: 100,
        );
      case 'park':
        return BuildingVisual(
          color: const Color(0xFF66BB6A),
          icon: Pixel.sun,
          label: 'Park',
          minXp: 30,
        );
      case 'library':
        return BuildingVisual(
          color: const Color(0xFFAB82C8),
          icon: Pixel.bookopen,
          label: 'Library',
          minXp: 150,
        );
      case 'factory':
        return BuildingVisual(
          color: const Color(0xFF90A4AE),
          icon: Pixel.building,
          label: 'Factory',
          minXp: 200,
        );
      case 'tower':
        return BuildingVisual(
          color: const Color(0xFF829BC3),
          icon: Pixel.radiotower,
          label: 'Tower',
          minXp: 250,
        );
      case 'temple':
      case 'landmark':
        return BuildingVisual(
          color: const Color(0xFFFFD54F),
          icon: Pixel.buildingcommunity,
          label: 'Temple',
          minXp: 300,
        );
      case 'castle':
        return BuildingVisual(
          color: const Color(0xFF9C78BE),
          icon: Pixel.buildingskyscraper,
          label: 'Castle',
          minXp: 400,
        );
      default:
        return BuildingVisual(
          color: AppColors.primary,
          icon: Pixel.home,
          label: type,
          minXp: 0,
        );
    }
  }
}

class BuildingVisual {
  final Color color;
  final IconData icon;
  final String label;
  final int minXp;
  final int maxLevel;
  final List<int> upgradeCosts;

  const BuildingVisual({
    required this.color,
    required this.icon,
    required this.label,
    required this.minXp,
    this.maxLevel = 5,
    this.upgradeCosts = const [0, 50, 120, 250, 500],
  });

  /// Cost to upgrade from [currentLevel] to the next level.
  /// Returns null if already at max level.
  int? upgradeCost(int currentLevel) {
    if (currentLevel >= maxLevel) return null;
    if (currentLevel < 0 || currentLevel >= upgradeCosts.length) return null;
    return upgradeCosts[currentLevel];
  }
}
