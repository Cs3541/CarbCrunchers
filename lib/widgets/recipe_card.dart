import 'package:flutter/material.dart';

import '../models/recipe_model.dart';
import '../views/recipe_page.dart';

class RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onRecommend;

  const RecipeCard({
    super.key,
    required this.recipe,
    this.onEdit,
    this.onDelete,
    this.onRecommend,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 300, // every card in the row is this wide
      child: Card(
        clipBehavior: Clip.antiAlias, // crops the image to the rounded corners
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RecipePage(recipe: recipe),
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: onRecommend == null ? 110 : 96,
                width: double.infinity,
                child: recipe.imageURL == null
                    ? _placeholder()
                    : Image.network(
                        recipe.imageURL!,
                        fit: BoxFit.cover, // fill the box, crop the edges
                        errorBuilder: (_, _, _) => _placeholder(),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    Text(
                      recipe.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Carbs per serving: ${recipe.nutrition?.carbs ?? 'N/A'}g',
                      style: const TextStyle(fontSize: 14),
                    ),
                    if (onEdit != null ||
                        onDelete != null ||
                        onRecommend != null)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (onRecommend != null)
                            IconButton(
                              tooltip: 'Recommend recipe',
                              visualDensity: VisualDensity.compact,
                              onPressed: onRecommend,
                              icon: const Icon(Icons.send_outlined),
                            ),
                          if (onEdit != null)
                            IconButton(
                              tooltip: 'Edit recipe',
                              onPressed: onEdit,
                              icon: const Icon(Icons.edit_outlined),
                            ),
                          if (onDelete != null)
                            IconButton(
                              tooltip: 'Delete recipe',
                              onPressed: onDelete,
                              icon: const Icon(Icons.delete_outline),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
    color: Colors.grey.shade300,
    alignment: Alignment.center,
    child: const Icon(Icons.restaurant, color: Colors.grey),
  );
}
