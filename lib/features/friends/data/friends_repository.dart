import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/supabase_service.dart';
import '../domain/friends_state.dart';

class FriendsRepository {
  final SupabaseClient _remote;

  FriendsRepository(this._remote);

  Future<List<FriendEntry>> loadFriendships(String userId) async {
    // Friendships where I'm the sender
    final sent = await _remote
        .from('friendships')
        .select('id, friend_id, status, profiles!friendships_friend_id_fkey(username, avatar_url), cities!inner(total_xp, level)')
        .eq('user_id', userId);

    // Friendships where I'm the receiver
    final received = await _remote
        .from('friendships')
        .select('id, user_id, status, profiles!friendships_user_id_fkey(username, avatar_url), cities!inner(total_xp, level)')
        .eq('friend_id', userId);

    final entries = <FriendEntry>[];

    for (final row in (sent as List)) {
      final profile = row['profiles'] ?? {};
      final city = row['cities'];
      entries.add(FriendEntry(
        friendshipId: row['id'],
        friendId: row['friend_id'],
        username: profile['username'] ?? 'Unknown',
        avatarUrl: profile['avatar_url'],
        totalXp: city?['total_xp'] ?? 0,
        level: city?['level'] ?? 1,
        status: row['status'] ?? 'pending',
        isSentByMe: true,
      ));
    }

    for (final row in (received as List)) {
      final profile = row['profiles'] ?? {};
      final city = row['cities'];
      entries.add(FriendEntry(
        friendshipId: row['id'],
        friendId: row['user_id'],
        username: profile['username'] ?? 'Unknown',
        avatarUrl: profile['avatar_url'],
        totalXp: city?['total_xp'] ?? 0,
        level: city?['level'] ?? 1,
        status: row['status'] ?? 'pending',
        isSentByMe: false,
      ));
    }

    return entries;
  }

  /// Send a friend request by username.
  /// Returns null on success, error message on failure.
  Future<String?> sendRequest(String userId, String friendUsername) async {
    try {
      // Look up friend's profile by username
      final profile = await _remote
          .from('profiles')
          .select('id')
          .eq('username', friendUsername)
          .maybeSingle();

      if (profile == null) return 'User "$friendUsername" not found.';

      final friendId = profile['id'] as String;
      if (friendId == userId) return 'You cannot add yourself.';

      // Check if friendship already exists
      final existing = await _remote
          .from('friendships')
          .select('id')
          .or('and(user_id.eq.$userId,friend_id.eq.$friendId),and(user_id.eq.$friendId,friend_id.eq.$userId)')
          .maybeSingle();

      if (existing != null) return 'Friend request already exists.';

      await _remote.from('friendships').insert({
        'user_id': userId,
        'friend_id': friendId,
      });

      return null;
    } catch (e, stack) {
      AppLogger.warning('Send friend request failed', e, stack);
      return 'Could not send request. Try again.';
    }
  }

  Future<void> acceptRequest(String friendshipId) async {
    await _remote
        .from('friendships')
        .update({'status': 'accepted'}).eq('id', friendshipId);
  }

  Future<void> removeFriendship(String friendshipId) async {
    await _remote.from('friendships').delete().eq('id', friendshipId);
  }
}

final friendsRepositoryProvider = Provider<FriendsRepository>((ref) {
  return FriendsRepository(SupabaseService.client);
});
