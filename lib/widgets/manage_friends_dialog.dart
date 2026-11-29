import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../Models/profile_recipe_store.dart';

class ManageFriendsDialog extends StatefulWidget {
  const ManageFriendsDialog({
    required this.userId,
    required this.onSendRequest,
    required this.onRemoveFriend,
    super.key,
  });

  final String userId;
  final Future<bool> Function(String uid, String username) onSendRequest;
  final Future<void> Function(String uid, String username) onRemoveFriend;

  @override
  State<ManageFriendsDialog> createState() => _ManageFriendsDialogState();
}

class _ManageFriendsDialogState extends State<ManageFriendsDialog> {
  static const _backgroundColor = Color.fromARGB(255, 247, 231, 206);
  static const _primaryColor = Color(0xFF1F5DA8);
  static const _softBlue = Color(0xFFE6EEF8);
  static const _borderColor = Color(0xFFE7D7C1);

  final _searchController = TextEditingController();
  final _firestore = FirebaseFirestore.instance;
  final _database = FirebaseDatabase.instance;

  late final Future<List<_FriendCandidate>> _recommendations;
  List<_FriendCandidate> _searchResults = [];
  String _searchQuery = '';
  String? _searchError;
  bool _searching = false;
  int _searchGeneration = 0;
  final Set<String> _sendingUids = {};
  final Set<String> _requestedUids = {};

  @override
  void initState() {
    super.initState();
    _recommendations = _loadRecommendations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<_FriendCandidate>> _loadRecommendations() async {
    final snapshots = await Future.wait([
      _database
          .ref('profileImages/${widget.userId}/recipeProfile/logged')
          .get(),
      _database
          .ref('recentMealIndex')
          .orderByChild('newestMealAt')
          .limitToLast(100)
          .get(),
    ]);

    final recentTokens = _readRecentTokens(snapshots[0].value);
    final index = snapshots[1].value;
    if (index is! Map) return [];

    final candidates = <_FriendCandidate>[];
    for (final entry in index.entries) {
      if (entry.key is! String || entry.value is! Map) continue;

      final uid = entry.key as String;
      final record = Map<Object?, Object?>.from(entry.value as Map);
      final username = record['username'];
      final meals = record['meals'];
      if (uid == widget.userId ||
          username is! String ||
          username.isEmpty ||
          meals is! Map) {
        continue;
      }

      var newestMealAt = 0;
      var sharedMeals = 0;
      for (final mealEntry in meals.entries) {
        if (mealEntry.key is! String) continue;
        final loggedAt = _readLoggedAt(mealEntry.value);
        if (loggedAt > newestMealAt) newestMealAt = loggedAt;
        if (recentTokens.contains(mealEntry.key)) sharedMeals++;
      }
      if (newestMealAt == 0) continue;

      candidates.add(
        _FriendCandidate(
          uid: uid,
          username: username,
          sharedMeals: sharedMeals,
          newestMealAt: newestMealAt,
        ),
      );
    }

    candidates.sort((a, b) {
      final sharedMealOrder = b.sharedMeals.compareTo(a.sharedMeals);
      if (sharedMealOrder != 0) return sharedMealOrder;
      final recencyOrder = b.newestMealAt.compareTo(a.newestMealAt);
      if (recencyOrder != 0) return recencyOrder;
      return a.username.compareTo(b.username);
    });

    return candidates.take(100).toList();
  }

  Set<String> _readRecentTokens(Object? value) {
    if (value is! Map) return {};

    final meals = <({String token, int loggedAt})>[];
    for (final entry in value.entries) {
      if (entry.value is! Map) continue;
      final record = Map<Object?, Object?>.from(entry.value as Map);
      final source = record['source'];
      final recipeId = record['recipeId'];
      final loggedAt = _readLoggedAt(record);
      if (source is! String || recipeId is! String) continue;
      if (loggedAt == 0) continue;
      meals.add((
        token: ProfileRecipeStore.recipeMatchToken(source, recipeId),
        loggedAt: loggedAt,
      ));
    }
    meals.sort((a, b) => b.loggedAt.compareTo(a.loggedAt));

    return meals.take(5).map((meal) => meal.token).toSet();
  }

  int _readLoggedAt(Object? value) {
    if (value is! Map) return 0;
    final loggedAt = value['lastLoggedAt'];
    return loggedAt is num ? loggedAt.toInt() : 0;
  }

  Future<void> _searchUsers(String value) async {
    final query = value.trim().toLowerCase();
    final generation = ++_searchGeneration;
    setState(() {
      _searchQuery = query;
      _searchError = null;
      _searchResults = [];
      _searching = query.isNotEmpty;
    });
    if (query.isEmpty) return;

    try {
      final snapshot = await _firestore
          .collection('username_index')
          .where('username', isGreaterThanOrEqualTo: query)
          .where('username', isLessThan: '$query\uf8ff')
          .orderBy('username')
          .limit(20)
          .get();
      if (!mounted || generation != _searchGeneration) return;

      final results = <_FriendCandidate>[];
      for (final document in snapshot.docs) {
        final data = document.data();
        final uid = data['uid'];
        final username = data['username'];
        if (uid is! String ||
            uid.isEmpty ||
            username is! String ||
            username.isEmpty ||
            uid == widget.userId) {
          continue;
        }
        results.add(
          _FriendCandidate(
            uid: uid,
            username: username,
            sharedMeals: 0,
            newestMealAt: 0,
          ),
        );
      }

      setState(() {
        _searchResults = results;
        _searching = false;
      });
    } catch (error) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _searchError = 'Could not search usernames: $error';
        _searching = false;
      });
    }
  }

  Future<void> _sendRequest(_FriendCandidate candidate) async {
    if (_sendingUids.contains(candidate.uid)) return;
    setState(() => _sendingUids.add(candidate.uid));
    try {
      final sent = await widget.onSendRequest(
        candidate.uid,
        candidate.username,
      );
      if (sent && mounted) {
        setState(() => _requestedUids.add(candidate.uid));
      }
    } finally {
      if (mounted) setState(() => _sendingUids.remove(candidate.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);

    return AlertDialog(
      backgroundColor: _backgroundColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _borderColor),
      ),
      title: Row(
        children: [
          const Icon(Icons.people_outline, color: _primaryColor),
          const SizedBox(width: 10),
          Text(
            'Manage friends',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: _primaryColor, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      content: SizedBox(
        width: screenSize.width * 0.8,
        height: screenSize.height * 0.65,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: _searchUsers,
              decoration: InputDecoration(
                hintText: 'Search usernames',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          _searchUsers('');
                        },
                        icon: const Icon(Icons.close),
                      ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: _primaryColor,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<DatabaseEvent>(
                stream: _database.ref('friends/${widget.userId}').onValue,
                builder: (context, friendsSnapshot) {
                  if (friendsSnapshot.hasError) {
                    return const Center(
                      child: Text('Could not load your friends.'),
                    );
                  }
                  if (friendsSnapshot.connectionState ==
                          ConnectionState.waiting &&
                      !friendsSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final friends = _readFriends(
                    friendsSnapshot.data?.snapshot.value,
                  );
                  final friendIds = friends.map((friend) => friend.uid).toSet();

                  return ListView(
                    children: [
                      if (_searchQuery.isEmpty)
                        _buildRecommendations(friendIds)
                      else
                        _buildSearchResults(friendIds),
                      const Divider(height: 24, color: _borderColor),
                      Text(
                        'Your friends',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: _primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (friends.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('You have not added any friends yet.'),
                        )
                      else
                        ...friends.map(_buildFriendRow),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _primaryColor,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }

  Widget _buildRecommendations(Set<String> friendIds) {
    return FutureBuilder<List<_FriendCandidate>>(
      future: _recommendations,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Could not load friend recommendations: ${snapshot.error}',
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final recommendations = (snapshot.data ?? [])
            .where((candidate) => !friendIds.contains(candidate.uid))
            .take(4)
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Recommended friends',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: _primaryColor, fontWeight: FontWeight.bold),
            ),
            if (recommendations.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No new recommendations yet. Keep logging meals to improve your matches.',
                ),
              )
            else
              ...recommendations.map(
                (candidate) => _buildCandidateRow(
                  candidate,
                  requestSent: _requestedUids.contains(candidate.uid),
                  subtitle: candidate.sharedMeals > 0
                      ? 'You both recently logged '
                            '${candidate.sharedMeals} '
                            '${candidate.sharedMeals == 1 ? 'recipe' : 'recipes'}'
                      : 'Recently logged a meal',
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSearchResults(Set<String> friendIds) {
    if (_searchError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(_searchError!),
      );
    }
    if (_searching) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_searchResults.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Text('No usernames found.'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Search results',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: _primaryColor, fontWeight: FontWeight.bold),
        ),
        ..._searchResults.map(
          (candidate) => _buildCandidateRow(
            candidate,
            alreadyFriend: friendIds.contains(candidate.uid),
            requestSent: _requestedUids.contains(candidate.uid),
          ),
        ),
      ],
    );
  }

  Widget _buildCandidateRow(
    _FriendCandidate candidate, {
    String? subtitle,
    bool alreadyFriend = false,
    bool requestSent = false,
  }) {
    final isSending = _sendingUids.contains(candidate.uid);
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _borderColor),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        leading: const CircleAvatar(
          backgroundColor: _softBlue,
          child: Icon(Icons.person_outline, color: _primaryColor),
        ),
        title: Text(candidate.username),
        subtitle: subtitle == null ? null : Text(subtitle),
        trailing: alreadyFriend
            ? const Text('Friends', style: TextStyle(color: _primaryColor))
            : requestSent
            ? const Text('Requested', style: TextStyle(color: _primaryColor))
            : IconButton(
                tooltip: 'Send friend request to ${candidate.username}',
                style: IconButton.styleFrom(
                  backgroundColor: _softBlue,
                  foregroundColor: _primaryColor,
                ),
                onPressed: isSending ? null : () => _sendRequest(candidate),
                icon: isSending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _primaryColor,
                        ),
                      )
                    : const Icon(Icons.person_add_alt_1),
              ),
      ),
    );
  }

  Widget _buildFriendRow(_FriendCandidate friend) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _borderColor),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        leading: const CircleAvatar(
          backgroundColor: _softBlue,
          child: Icon(Icons.person, color: _primaryColor),
        ),
        title: Text(friend.username),
        trailing: IconButton(
          tooltip: 'Remove ${friend.username}',
          onPressed: () => widget.onRemoveFriend(friend.uid, friend.username),
          icon: const Icon(Icons.person_remove_outlined),
          color: Colors.red.shade700,
        ),
      ),
    );
  }

  List<_FriendCandidate> _readFriends(Object? value) {
    if (value is! Map) return [];

    final friends = <_FriendCandidate>[];
    for (final entry in value.entries) {
      if (entry.key is! String || entry.value is! Map) continue;
      final data = Map<Object?, Object?>.from(entry.value as Map);
      final username = data['username'];
      friends.add(
        _FriendCandidate(
          uid: entry.key as String,
          username: username is String ? username : 'Unknown user',
          sharedMeals: 0,
          newestMealAt: 0,
        ),
      );
    }
    friends.sort((a, b) => a.username.compareTo(b.username));
    return friends;
  }
}

class _FriendCandidate {
  const _FriendCandidate({
    required this.uid,
    required this.username,
    required this.sharedMeals,
    required this.newestMealAt,
  });

  final String uid;
  final String username;
  final int sharedMeals;
  final int newestMealAt;
}
