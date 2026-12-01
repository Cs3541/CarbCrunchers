import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:carb_cruncher/models/recipe_model.dart';
import 'package:carb_cruncher/models/recipe_recommendation_store.dart';

import 'recipe_page.dart';

class RecipeRecommendationsScreen extends StatefulWidget {
  const RecipeRecommendationsScreen({super.key});

  @override
  State<RecipeRecommendationsScreen> createState() =>
      _RecipeRecommendationsScreenState();
}

class _RecipeRecommendationsScreenState
    extends State<RecipeRecommendationsScreen> {
  static const _backgroundColor = Color.fromARGB(255, 247, 231, 206);
  static const _primaryColor = Color(0xFF1F5DA8);
  static final _store = RecipeRecommendationStore();
  final Set<String> _savingIds = {};
  final Set<String> _removingIds = {};

  Future<void> _saveRecipe(RecipeRecommendation recommendation) async {
    if (_savingIds.contains(recommendation.id) ||
        _removingIds.contains(recommendation.id)) {
      return;
    }

    if (FirebaseAuth.instance.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to save recipes.')),
      );
      return;
    }

    setState(() => _savingIds.add(recommendation.id));
    try {
      await Recipe.addUserRecipe(recommendation.recipe);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${recommendation.recipe.title} saved to My Recipes.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save recipe: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingIds.remove(recommendation.id));
    }
  }

  Future<void> _removeRecommendation(
    String userId,
    RecipeRecommendation recommendation,
  ) async {
    if (_savingIds.contains(recommendation.id) ||
        _removingIds.contains(recommendation.id)) {
      return;
    }

    setState(() => _removingIds.add(recommendation.id));
    try {
      await _store.remove(userId, recommendation.id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not remove recommendation: $error'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _removingIds.remove(recommendation.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text('Recommended Recipes'),
        backgroundColor: _backgroundColor,
      ),
      body: user == null
          ? const Center(child: Text('Please sign in to view recommendations.'))
          : StreamBuilder(
              stream: _store.watchIncoming(user.uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Could not load recommended recipes.'),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final recommendations = RecipeRecommendation.fromValue(
                  snapshot.data?.snapshot.value,
                );
                if (recommendations.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.menu_book_outlined,
                            size: 72,
                            color: _primaryColor,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No recommendations yet',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Recipes your friends recommend will appear here.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: recommendations.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final recommendation = recommendations[index];
                    final recipe = recommendation.recipe;
                    final isSaving = _savingIds.contains(recommendation.id);
                    final isRemoving = _removingIds.contains(
                      recommendation.id,
                    );
                    final isProcessing = isSaving || isRemoving;
                    return Card(
                      color: Colors.white,
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: const EdgeInsets.all(12),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                width: 64,
                                height: 64,
                                child:
                                    recipe.imageURL == null ||
                                        recipe.imageURL!.isEmpty
                                    ? const ColoredBox(
                                        color: Color(0xFFE5E5E5),
                                        child: Icon(Icons.restaurant),
                                      )
                                    : Image.network(
                                        recipe.imageURL!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            const ColoredBox(
                                              color: Color(0xFFE5E5E5),
                                              child: Icon(Icons.restaurant),
                                            ),
                                      ),
                              ),
                            ),
                            title: Text(
                              recipe.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              'Recommended by ${recommendation.senderUsername}',
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RecipePage(recipe: recipe),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(
                              right: 8,
                              bottom: 4,
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.end,
                              spacing: 4,
                              children: [
                                TextButton.icon(
                                  onPressed: isProcessing
                                      ? null
                                      : () => _saveRecipe(recommendation),
                                  icon: isSaving
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.bookmark_add_outlined,
                                        ),
                                  label: Text(
                                    isSaving ? 'Saving...' : 'Save to My Recipes',
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: isProcessing
                                      ? null
                                      : () => _removeRecommendation(
                                          user.uid,
                                          recommendation,
                                        ),
                                  icon: isRemoving
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.delete_outline),
                                  label: Text(
                                    isRemoving ? 'Deleting...' : 'Delete',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
