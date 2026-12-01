import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:carb_cruncher/models/recipe_recommendation_store.dart';
import 'package:carb_cruncher/views/recipe_recommendations_screen.dart';

class IncomingRecipeRecommendations extends StatelessWidget {
  const IncomingRecipeRecommendations({super.key});

  static const _primaryColor = Color(0xFF1F5DA8);
  static final _store = RecipeRecommendationStore();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder(
      stream: _store.watchIncoming(user.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint(
            'Could not load recipe recommendations: ${snapshot.error}',
          );
          return const SizedBox.shrink();
        }

        final recommendations = RecipeRecommendation.fromValue(
          snapshot.data?.snapshot.value,
        );
        if (recommendations.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const RecipeRecommendationsScreen(),
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.menu_book_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      recommendations.length == 1
                          ? '${recommendations.first.senderUsername} recommended a recipe.'
                          : 'You have ${recommendations.length} recommended recipes.',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.white,
                    child: Text(
                      '${recommendations.length}',
                      style: const TextStyle(
                        color: _primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
