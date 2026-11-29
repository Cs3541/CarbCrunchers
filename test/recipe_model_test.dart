import 'package:carb_cruncher/models/ingredient_model.dart';
import 'package:carb_cruncher/models/nutrition_model.dart';
import 'package:carb_cruncher/models/recipe_model.dart';
import 'package:carb_cruncher/models/step_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recipe snapshots preserve profile display and recipe details', () {
    final recipe = Recipe(
      userId: 'owner-id',
      userRecipeIdentifier: 'owner-idGoldenSoup',
      title: 'Golden Soup',
      description: 'A cozy soup.',
      ingredients: [
        IngredientModel(
          id: 'carrot',
          raw: '2 carrots',
          quantity: 2,
          unit: null,
          name: 'carrots',
        ),
      ],
      steps: [StepModel(text: 'Simmer until tender.')],
      imageURL: 'https://example.com/soup.jpg',
      keywords: ['dinner'],
      cooktime: 30,
      nutrition: Nutrition(
        calories: 250,
        carbs: 20,
        fat: 10,
        fiber: 5,
        protein: 8,
        sodiumMg: 400,
        sugar: 4,
      ),
      servings: 2,
    );

    final restored = Recipe.fromMap('owner-idGoldenSoup', recipe.toMap());

    expect(restored.title, recipe.title);
    expect(restored.userRecipeIdentifier, recipe.userRecipeIdentifier);
    expect(restored.imageURL, recipe.imageURL);
    expect(restored.ingredients.single.raw, '2 carrots');
    expect(restored.steps!.single.text, 'Simmer until tender.');
    expect(restored.nutrition!.calories, 250);
    expect(restored.cooktime, 30);
    expect(restored.servings, 2);
  });
}
