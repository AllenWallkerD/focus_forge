import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/leaderboard_repository.dart';
import 'leaderboard_state.dart';

class LeaderboardNotifier extends Notifier<LeaderboardState> {
  @override
  LeaderboardState build() {
    _load();
    return const LeaderboardState();
  }

  Future<void> _load() async {
    final repo = ref.read(leaderboardRepositoryProvider);

    try {
      final entries = await repo.loadLeaderboard();
      state = state.copyWith(entries: entries, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not load leaderboard.',
      );
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    await _load();
  }
}

final leaderboardProvider =
    NotifierProvider<LeaderboardNotifier, LeaderboardState>(() {
  return LeaderboardNotifier();
});
