import 'package:carb_cruncher/models/recipe_recommendation_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('incoming recommendation records restore recipe and sender details', () {
    final recommendations = RecipeRecommendation.fromValue({
      'recommendation-1': {
        'senderUid': 'friend-1',
        'senderUsername': 'Alex',
        'recipeId': 'recipe-1',
        'sentAt': 123,
        'recipe': {
          'title': 'Roasted vegetables',
          'Description': 'A simple side dish.',
          'ingredients': [],
          'steps': [],
          'keywords': ['dinner'],
        },
      },
      'invalid-record': {'senderUid': 'missing-recipe'},
    });

    expect(recommendations, hasLength(1));
    expect(recommendations.single.id, 'recommendation-1');
    expect(recommendations.single.senderUsername, 'Alex');
    expect(recommendations.single.sentAt, 123);
    expect(recommendations.single.recipe.userId, 'recipe-1');
    expect(recommendations.single.recipe.title, 'Roasted vegetables');
  });
}
