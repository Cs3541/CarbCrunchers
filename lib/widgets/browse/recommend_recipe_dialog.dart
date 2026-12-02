import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class RecommendationFriend {
  const RecommendationFriend({required this.uid, required this.username});

  final String uid;
  final String username;
}

class RecommendRecipeDialog extends StatelessWidget {
  const RecommendRecipeDialog({required this.userId, super.key});

  static const _backgroundColor = Color.fromARGB(255, 247, 231, 206);
  static const _primaryColor = Color(0xFF1F5DA8);
  static const _softBlue = Color(0xFFE6EEF8);
  static const _borderColor = Color(0xFFE7D7C1);

  final String userId;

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
          const Icon(Icons.menu_book_outlined, color: _primaryColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Recommend to a friend',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: _primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: screenSize.width * 0.8,
        height: screenSize.height * 0.5,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Choose a friend to share this recipe with.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<DatabaseEvent>(
                stream: FirebaseDatabase.instance
                    .ref('friends/$userId')
                    .onValue,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Could not load your friends.'),
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: _primaryColor),
                    );
                  }

                  final value = snapshot.data?.snapshot.value;
                  final friends = <RecommendationFriend>[];
                  if (value is Map) {
                    for (final entry in value.entries) {
                      if (entry.key is! String || entry.value is! Map) {
                        continue;
                      }
                      final friendData = Map<Object?, Object?>.from(
                        entry.value as Map,
                      );
                      final username = friendData['username'];
                      friends.add(
                        RecommendationFriend(
                          uid: entry.key as String,
                          username: username is String && username.isNotEmpty
                              ? username
                              : 'Unknown user',
                        ),
                      );
                    }
                  }
                  friends.sort(
                    (a, b) => a.username.toLowerCase().compareTo(
                      b.username.toLowerCase(),
                    ),
                  );

                  if (friends.isEmpty) {
                    return const Center(
                      child: Text(
                        'Add a friend before recommending a recipe.',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: friends.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final friend = friends[index];
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: _borderColor),
                        ),
                        tileColor: Colors.white,
                        leading: const CircleAvatar(
                          backgroundColor: _softBlue,
                          child: Icon(
                            Icons.person_outline,
                            color: _primaryColor,
                          ),
                        ),
                        title: Text(
                          friend.username,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: _primaryColor,
                        ),
                        onTap: () => Navigator.pop(context, friend),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: _primaryColor,
            side: const BorderSide(color: _primaryColor),
          ),
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
