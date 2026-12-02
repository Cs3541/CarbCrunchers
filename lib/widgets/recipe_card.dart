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

  bool get _hasActions =>
      onEdit != null || onDelete != null || onRecommend != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = recipe.description?.trim() ?? '';
    final carbs = recipe.nutrition?.carbs;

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
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image, with cook time shown as a badge on top of it
              SizedBox(
                height: _hasActions ? 96 : 110,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    recipe.imageURL == null
                        ? _placeholder()
                        : Image.network(
                            recipe.imageURL!,
                            fit: BoxFit.cover, // fill the box, crop the edges
                            errorBuilder: (_, _, _) => _placeholder(),
                          ),
                    if (recipe.cooktime != null)
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: _ImageBadge(
                          icon: Icons.timer_outlined,
                          label: _formatTime(recipe.cooktime!),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title: one line, cut off with "…" if too long
                    Text(
                      recipe.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    // Description: up to two lines
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],

                    const SizedBox(height: 8),

                    // Quick facts
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _InfoItem(
                          icon: Icons.grain,
                          label: carbs != null
                              ? '${_formatNumber(carbs)}g carbs/serving'
                              : 'Carbs N/A',
                          highlight: true,
                        ),
                        if (recipe.servings != null)
                          _InfoItem(
                            icon: Icons.people_outline,
                            label:
                                '${recipe.servings} ${recipe.servings == 1 ? 'serving' : 'servings'}',
                          ),
                        if (recipe.ingredients.isNotEmpty)
                          _InfoItem(
                            icon: Icons.shopping_basket_outlined,
                            label:
                                '${recipe.ingredients.length} ${recipe.ingredients.length == 1 ? 'ingredient' : 'ingredients'}',
                          ),
                        if (recipe.steps != null && recipe.steps!.isNotEmpty)
                          _InfoItem(
                            icon: Icons.format_list_numbered,
                            label:
                                '${recipe.steps!.length} ${recipe.steps!.length == 1 ? 'step' : 'steps'}',
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              if (_hasActions)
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
                        visualDensity: VisualDensity.compact,
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    if (onDelete != null)
                      IconButton(
                        tooltip: 'Delete recipe',
                        visualDensity: VisualDensity.compact,
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline),
                      ),
                  ],
                )
              else
                const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }

  /// 45 -> "45 min", 90 -> "1 h 30 min", 120 -> "2 h"
  static String _formatTime(int minutes) {
    if (minutes < 60) return '$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h h' : '$h h $m min';
  }

  /// 12.0 -> "12", 12.345 -> "12.3"
  static String _formatNumber(num value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }

  Widget _placeholder() => Container(
    color: Colors.grey.shade300,
    alignment: Alignment.center,
    child: const Icon(Icons.restaurant, color: Colors.grey),
  );
}

/// Small icon + text pair used in the quick-facts row.
class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const _InfoItem({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = highlight
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: highlight ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}

/// Dark rounded label that sits on top of the image.
class _ImageBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ImageBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
