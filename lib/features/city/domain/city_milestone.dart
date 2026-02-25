class CityMilestone {
  final String id;
  final String title;
  final String badge;
  final int requiredQuests;
  final String description;

  const CityMilestone({
    required this.id,
    required this.title,
    required this.badge,
    required this.requiredQuests,
    required this.description,
  });

  static const List<CityMilestone> all = [
    CityMilestone(
      id: 'ms_village',
      title: 'Village',
      badge: 'V',
      requiredQuests: 3,
      description: 'Complete 3 quests',
    ),
    CityMilestone(
      id: 'ms_town',
      title: 'Town',
      badge: 'T',
      requiredQuests: 7,
      description: 'Complete 7 quests',
    ),
    CityMilestone(
      id: 'ms_city',
      title: 'City',
      badge: 'C',
      requiredQuests: 12,
      description: 'Complete 12 quests',
    ),
    CityMilestone(
      id: 'ms_metropolis',
      title: 'Metropolis',
      badge: 'M',
      requiredQuests: 18,
      description: 'Complete 18 quests',
    ),
  ];

  /// Get the current milestone rank for the given number of completed quests.
  static CityMilestone? currentMilestone(int completedQuests) {
    CityMilestone? best;
    for (final ms in all) {
      if (completedQuests >= ms.requiredQuests) {
        best = ms;
      }
    }
    return best;
  }

  /// Get the next milestone to aim for.
  static CityMilestone? nextMilestone(int completedQuests) {
    for (final ms in all) {
      if (completedQuests < ms.requiredQuests) {
        return ms;
      }
    }
    return null;
  }
}
