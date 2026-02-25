import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/app_logger.dart';
import '../data/friends_repository.dart';
import '../../../shared/providers/app_notification_provider.dart';
import '../../../services/supabase_service.dart';
import 'friends_state.dart';

class FriendsNotifier extends Notifier<FriendsState> {
  @override
  FriendsState build() {
    _load();
    return const FriendsState();
  }

  Future<void> _load() async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    final repo = ref.read(friendsRepositoryProvider);

    try {
      final entries = await repo.loadFriendships(userId);

      state = state.copyWith(
        friends:
            entries.where((e) => e.status == 'accepted').toList(),
        pendingReceived: entries
            .where((e) => e.status == 'pending' && !e.isSentByMe)
            .toList(),
        pendingSent: entries
            .where((e) => e.status == 'pending' && e.isSentByMe)
            .toList(),
        isLoading: false,
      );
    } catch (e, stack) {
      AppLogger.warning('Failed to load friends', e, stack);
      state = state.copyWith(
        isLoading: false,
        error: 'Could not load friends.',
      );
    }
  }

  Future<void> sendRequest(String username) async {
    final userId = SupabaseService.client.auth.currentUser?.id;
    if (userId == null) return;

    final repo = ref.read(friendsRepositoryProvider);
    final notifier = ref.read(appNotificationProvider.notifier);

    final error = await repo.sendRequest(userId, username);
    if (error != null) {
      notifier.show(error, isError: true);
    } else {
      notifier.show('Friend request sent to $username!');
      await _load();
    }
  }

  Future<void> acceptRequest(String friendshipId) async {
    final repo = ref.read(friendsRepositoryProvider);
    await repo.acceptRequest(friendshipId);
    ref.read(appNotificationProvider.notifier).show('Friend request accepted!');
    await _load();
  }

  Future<void> removeFriendship(String friendshipId) async {
    final repo = ref.read(friendsRepositoryProvider);
    await repo.removeFriendship(friendshipId);
    await _load();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    await _load();
  }
}

final friendsProvider =
    NotifierProvider<FriendsNotifier, FriendsState>(() {
  return FriendsNotifier();
});
