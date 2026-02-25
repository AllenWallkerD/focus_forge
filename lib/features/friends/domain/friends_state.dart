class FriendEntry {
  final String friendshipId;
  final String friendId;
  final String username;
  final String? avatarUrl;
  final int totalXp;
  final int level;
  final String status; // 'pending' or 'accepted'
  final bool isSentByMe;

  const FriendEntry({
    required this.friendshipId,
    required this.friendId,
    required this.username,
    this.avatarUrl,
    required this.totalXp,
    required this.level,
    required this.status,
    required this.isSentByMe,
  });
}

class FriendsState {
  final List<FriendEntry> friends;
  final List<FriendEntry> pendingReceived;
  final List<FriendEntry> pendingSent;
  final bool isLoading;
  final String? error;

  const FriendsState({
    this.friends = const [],
    this.pendingReceived = const [],
    this.pendingSent = const [],
    this.isLoading = true,
    this.error,
  });

  FriendsState copyWith({
    List<FriendEntry>? friends,
    List<FriendEntry>? pendingReceived,
    List<FriendEntry>? pendingSent,
    bool? isLoading,
    String? error,
  }) {
    return FriendsState(
      friends: friends ?? this.friends,
      pendingReceived: pendingReceived ?? this.pendingReceived,
      pendingSent: pendingSent ?? this.pendingSent,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}
