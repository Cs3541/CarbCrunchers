import 'package:carb_cruncher/models/recipe_model.dart';
import 'package:carb_cruncher/views/recipe_page.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class ProfileRecipeHighlights extends StatelessWidget {
  const ProfileRecipeHighlights({
    required this.userId,
    this.isEditable = false,
    this.onChooseFavorite,
    super.key,
  });

  final String userId;
  final bool isEditable;
  final VoidCallback? onChooseFavorite;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DatabaseEvent>(
      stream: FirebaseDatabase.instance
          .ref('profileImages/$userId/recipeProfile')
          .onValue,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Could not load profile recipes.');
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final profileData = snapshot.data?.snapshot.value;
        final profileMap = profileData is Map
            ? Map<Object?, Object?>.from(profileData)
            : <Object?, Object?>{};
        final favorite = _readRecipe(profileMap['favorite']);
        final mostLogged = _readMostLogged(profileMap['logged']);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RecipeHighlightCard(
              title: 'Most made',
              recipe: mostLogged?.recipe,
              subtitle: mostLogged == null
                  ? 'Log a serving to see your most made recipe here.'
                  : 'Logged ${mostLogged.count} '
                        '${mostLogged.count == 1 ? 'time' : 'times'}',
            ),
            const SizedBox(height: 12),
            _RecipeHighlightCard(
              title: 'Favorite recipe',
              recipe: favorite,
              subtitle: favorite == null
                  ? 'No favorite recipe selected.'
                  : null,
              action: isEditable
                  ? TextButton(
                      onPressed: onChooseFavorite,
                      child: Text(favorite == null ? 'Choose' : 'Change'),
                    )
                  : null,
            ),
          ],
        );
      },
    );
  }

  ({Recipe recipe, int count})? _readMostLogged(Object? value) {
    if (value is! Map) return null;

    ({Recipe recipe, int count})? mostLogged;
    for (final record in value.values) {
      if (record is! Map) continue;

      final countValue = record['count'];
      final recipe = _readRecipe(record);
      if (recipe == null || countValue is! num || countValue < 1) continue;

      final count = countValue.toInt();
      if (mostLogged == null || count > mostLogged.count) {
        mostLogged = (recipe: recipe, count: count);
      }
    }

    return mostLogged;
  }

  Recipe? _readRecipe(Object? value) {
    if (value is! Map) return null;

    final recipeId = value['recipeId'];
    final recipeData = value['recipe'];
    if (recipeId is! String || recipeData is! Map) return null;

    return Recipe.fromMap(recipeId, Map<String, dynamic>.from(recipeData));
  }
}

class _RecipeHighlightCard extends StatelessWidget {
  const _RecipeHighlightCard({
    required this.title,
    required this.recipe,
    required this.subtitle,
    this.action,
  });

  final String title;
  final Recipe? recipe;
  final String? subtitle;
  final Widget? action;

  static const _primaryColor = Color(0xFF1F5DA8);

  void _openRecipe(BuildContext context) {
    final selectedRecipe = recipe;
    if (selectedRecipe == null) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecipePage(
          recipe: selectedRecipe,
          showSaveButton: false,
          showAddToMealPlanButton: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: _primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ?action,
              ],
            ),
            if (recipe == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(subtitle ?? ''),
              )
            else
              InkWell(
                onTap: () => _openRecipe(context),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      _RecipeImage(imageUrl: recipe!.imageURL),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              recipe!.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                subtitle!,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: 4),
                            const Text(
                              'View recipe',
                              style: TextStyle(
                                color: _primaryColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: _primaryColor),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecipeImage extends StatelessWidget {
  const _RecipeImage({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 88,
        height: 88,
        child: url == null || url.isEmpty
            ? const _RecipeImagePlaceholder()
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const _RecipeImagePlaceholder(),
              ),
      ),
    );
  }
}

class _RecipeImagePlaceholder extends StatelessWidget {
  const _RecipeImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF3E8D8),
      alignment: Alignment.center,
      child: const Icon(
        Icons.restaurant_outlined,
        size: 36,
        color: Color(0xFF1F5DA8),
      ),
    );
  }
}
