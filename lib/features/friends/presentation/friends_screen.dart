import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';

import 'package:pixelarticons/pixel.dart';
import '../domain/friends_notifier.dart';
import '../domain/friends_state.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> {
  final _usernameController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  void _sendRequest() {
    final username = _usernameController.text.trim();
    if (username.isEmpty) return;
    ref.read(friendsProvider.notifier).sendRequest(username);
    _usernameController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final friends = ref.watch(friendsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Friends'),
        actions: [
          IconButton(
            icon: const Icon(Pixel.reload),
            onPressed: () => ref.read(friendsProvider.notifier).refresh(),
          ),
        ],
      ),
      body: friends.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Add friend
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _usernameController,
                        decoration: InputDecoration(
                          hintText: 'Add by username...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                        onSubmitted: (_) => _sendRequest(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filled(
                      onPressed: _sendRequest,
                      icon: const Icon(Pixel.userplus),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                      ),
                    ),
                  ],
                ),

                // Pending received
                if (friends.pendingReceived.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Friend Requests',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...friends.pendingReceived.map(
                    (e) => _PendingTile(
                      entry: e,
                      onAccept: () => ref
                          .read(friendsProvider.notifier)
                          .acceptRequest(e.friendshipId),
                      onDecline: () => ref
                          .read(friendsProvider.notifier)
                          .removeFriendship(e.friendshipId),
                    ),
                  ),
                ],

                // Pending sent
                if (friends.pendingSent.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Sent Requests',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppColors.textLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...friends.pendingSent.map(
                    (e) => _FriendTile(
                      entry: e,
                      trailing: Text(
                        'Pending',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textLight),
                      ),
                    ),
                  ),
                ],

                // Friends list
                const SizedBox(height: 20),
                Text(
                  'Friends (${friends.friends.length})',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),

                if (friends.friends.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'No friends yet. Add someone above!',
                        style: TextStyle(color: AppColors.textLight),
                      ),
                    ),
                  )
                else
                  ...friends.friends.map(
                    (e) => _FriendTile(
                      entry: e,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Pixel.coin, color: AppColors.gold, size: 14),
                          const SizedBox(width: 2),
                          Text(
                            '${e.totalXp}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.gold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  final FriendEntry entry;
  final Widget? trailing;

  const _FriendTile({required this.entry, this.trailing});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkCard.withValues(alpha: 0.6)
            : Colors.grey.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.secondary.withValues(alpha: 0.15),
            child: Text(
              entry.username.isNotEmpty
                  ? entry.username[0].toUpperCase()
                  : '?',
              style: TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.username,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Lv ${entry.level}',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textLight,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _PendingTile extends StatelessWidget {
  final FriendEntry entry;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _PendingTile({
    required this.entry,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkCard.withValues(alpha: 0.6)
            : AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            child: Text(
              entry.username.isNotEmpty
                  ? entry.username[0].toUpperCase()
                  : '?',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              entry.username,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            icon: Icon(Pixel.check, color: Colors.green.shade600),
            onPressed: onAccept,
            tooltip: 'Accept',
          ),
          IconButton(
            icon: Icon(Pixel.close, color: Colors.red.shade400),
            onPressed: onDecline,
            tooltip: 'Decline',
          ),
        ],
      ),
    );
  }
}
