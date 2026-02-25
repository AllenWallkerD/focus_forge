import 'city_notifier.dart';

enum QuestType {
  buildingCount,
  population,
  uniqueTypes,
  maxLevelBuilding,
  totalLevel,
  specificType,
}

class CityQuest {
  final String id;
  final String title;
  final String description;
  final int targetValue;
  final QuestType type;
  final int xpReward;
  final String? specificBuildingType;

  const CityQuest({
    required this.id,
    required this.title,
    required this.description,
    required this.targetValue,
    required this.type,
    required this.xpReward,
    this.specificBuildingType,
  });

  /// Evaluate current progress toward this quest.
  int evaluate(CityState city) {
    switch (type) {
      case QuestType.buildingCount:
        return city.buildings.length;
      case QuestType.population:
        return city.population;
      case QuestType.uniqueTypes:
        return city.buildings.map((b) => b.type).toSet().length;
      case QuestType.maxLevelBuilding:
        if (city.buildings.isEmpty) return 0;
        return city.buildings.map((b) => b.level).reduce(
              (a, b) => a > b ? a : b,
            );
      case QuestType.totalLevel:
        return city.buildings.fold(0, (sum, b) => sum + b.level);
      case QuestType.specificType:
        return city.buildings
            .where((b) => b.type == specificBuildingType)
            .length;
    }
  }

  bool isComplete(CityState city) => evaluate(city) >= targetValue;

  double progress(CityState city) =>
      (evaluate(city) / targetValue).clamp(0.0, 1.0);

  static const List<CityQuest> all = [
    // ── Tier 1: Beginner ──
    CityQuest(
      id: 'q_build_3',
      title: 'First Steps',
      description: 'Place 3 buildings in your city',
      targetValue: 3,
      type: QuestType.buildingCount,
      xpReward: 30,
    ),
    CityQuest(
      id: 'q_pop_10',
      title: 'Small Gathering',
      description: 'Reach a population of 10',
      targetValue: 10,
      type: QuestType.population,
      xpReward: 40,
    ),
    CityQuest(
      id: 'q_types_3',
      title: 'Variety Pack',
      description: 'Have 3 different building types',
      targetValue: 3,
      type: QuestType.uniqueTypes,
      xpReward: 35,
    ),

    // ── Tier 2: Growing ──
    CityQuest(
      id: 'q_build_5',
      title: 'Growing Town',
      description: 'Place 5 buildings',
      targetValue: 5,
      type: QuestType.buildingCount,
      xpReward: 50,
    ),
    CityQuest(
      id: 'q_upgrade_1',
      title: 'First Upgrade',
      description: 'Upgrade any building to level 2',
      targetValue: 2,
      type: QuestType.maxLevelBuilding,
      xpReward: 60,
    ),
    CityQuest(
      id: 'q_pop_25',
      title: 'Community',
      description: 'Reach a population of 25',
      targetValue: 25,
      type: QuestType.population,
      xpReward: 55,
    ),

    // ── Tier 3: Developing ──
    CityQuest(
      id: 'q_build_10',
      title: 'Town Center',
      description: 'Place 10 buildings',
      targetValue: 10,
      type: QuestType.buildingCount,
      xpReward: 75,
    ),
    CityQuest(
      id: 'q_types_5',
      title: 'Diverse District',
      description: 'Have 5 different building types',
      targetValue: 5,
      type: QuestType.uniqueTypes,
      xpReward: 70,
    ),
    CityQuest(
      id: 'q_pop_50',
      title: 'Bustling Burg',
      description: 'Reach a population of 50',
      targetValue: 50,
      type: QuestType.population,
      xpReward: 80,
    ),
    CityQuest(
      id: 'q_upgrade_3',
      title: 'Master Builder',
      description: 'Upgrade any building to level 3',
      targetValue: 3,
      type: QuestType.maxLevelBuilding,
      xpReward: 85,
    ),

    // ── Tier 4: Advanced ──
    CityQuest(
      id: 'q_build_20',
      title: 'Urban Expansion',
      description: 'Place 20 buildings',
      targetValue: 20,
      type: QuestType.buildingCount,
      xpReward: 100,
    ),
    CityQuest(
      id: 'q_pop_100',
      title: 'Centurion',
      description: 'Reach a population of 100',
      targetValue: 100,
      type: QuestType.population,
      xpReward: 120,
    ),
    CityQuest(
      id: 'q_upgrade_5',
      title: 'Maxed Out',
      description: 'Max out a building to level 5',
      targetValue: 5,
      type: QuestType.maxLevelBuilding,
      xpReward: 150,
    ),
    CityQuest(
      id: 'q_types_8',
      title: 'Full Spectrum',
      description: 'Have 8 different building types',
      targetValue: 8,
      type: QuestType.uniqueTypes,
      xpReward: 100,
    ),

    // ── Tier 5: Expert ──
    CityQuest(
      id: 'q_build_40',
      title: 'Sprawling City',
      description: 'Place 40 buildings',
      targetValue: 40,
      type: QuestType.buildingCount,
      xpReward: 150,
    ),
    CityQuest(
      id: 'q_pop_200',
      title: 'Metropolis',
      description: 'Reach a population of 200',
      targetValue: 200,
      type: QuestType.population,
      xpReward: 200,
    ),
    CityQuest(
      id: 'q_total_level_50',
      title: 'Level Master',
      description: 'Accumulate 50 total building levels',
      targetValue: 50,
      type: QuestType.totalLevel,
      xpReward: 180,
    ),
    CityQuest(
      id: 'q_castle_1',
      title: 'Royal Decree',
      description: 'Build a castle',
      targetValue: 1,
      type: QuestType.specificType,
      xpReward: 100,
      specificBuildingType: 'castle',
    ),
    CityQuest(
      id: 'q_types_10',
      title: 'Complete Collection',
      description: 'Have all 10 building types',
      targetValue: 10,
      type: QuestType.uniqueTypes,
      xpReward: 200,
    ),
    CityQuest(
      id: 'q_build_64',
      title: 'Grid Master',
      description: 'Fill every cell in your city grid',
      targetValue: 64,
      type: QuestType.buildingCount,
      xpReward: 300,
    ),
  ];
}
