import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class RecommendationFriend {
  const RecommendationFriend({required this.uid, required this.username});

  final String uid;
  final String username;
}

class RecommendRecipeDialog extends StatelessWidget {
  const RecommendRecipeDialog({required this.userId, super.key});

  final String userId;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Recommend to a friend'),
      content: SizedBox(
        width: 360,
        height: 320,
        child: StreamBuilder<DatabaseEvent>(
          stream: FirebaseDatabase.instance.ref('friends/$userId').onValue,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Could not load your friends.'));
            }
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final value = snapshot.data?.snapshot.value;
            final friends = <RecommendationFriend>[];
            if (value is Map) {
              for (final entry in value.entries) {
                if (entry.key is! String || entry.value is! Map) continue;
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
              (a, b) =>
                  a.username.toLowerCase().compareTo(b.username.toLowerCase()),
            );

            if (friends.isEmpty) {
              return const Center(
                child: Text('Add a friend before recommending a recipe.'),
              );
            }

            return ListView.separated(
              itemCount: friends.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final friend = friends[index];
                return ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),
                  title: Text(friend.username),
                  onTap: () => Navigator.pop(context, friend),
                );
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
