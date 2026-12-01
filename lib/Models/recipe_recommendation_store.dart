import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import 'package:carb_cruncher/models/recipe_model.dart';

class RecipeRecommendation {
  const RecipeRecommendation({
    required this.id,
    required this.senderUid,
    required this.senderUsername,
    required this.recipe,
    required this.sentAt,
  });

  final String id;
  final String senderUid;
  final String senderUsername;
  final Recipe recipe;
  final int? sentAt;

  static List<RecipeRecommendation> fromValue(Object? value) {
    if (value is! Map) return [];

    final recommendations = <RecipeRecommendation>[];
    for (final entry in value.entries) {
      if (entry.key is! String || entry.value is! Map) continue;

      final data = Map<Object?, Object?>.from(entry.value as Map);
      final senderUid = data['senderUid'];
      final senderUsername = data['senderUsername'];
      final recipeId = data['recipeId'];
      final recipeData = data['recipe'];
      if (senderUid is! String ||
          senderUsername is! String ||
          recipeId is! String ||
          recipeData is! Map) {
        continue;
      }

      recommendations.add(
        RecipeRecommendation(
          id: entry.key as String,
          senderUid: senderUid,
          senderUsername: senderUsername,
          recipe: Recipe.fromMap(
            recipeId,
            Map<String, dynamic>.from(recipeData),
          ),
          sentAt: data['sentAt'] is num
              ? (data['sentAt'] as num).toInt()
              : null,
        ),
      );
    }

    recommendations.sort((a, b) => (b.sentAt ?? 0).compareTo(a.sentAt ?? 0));
    return recommendations;
  }
}

class RecipeRecommendationStore {
  RecipeRecommendationStore({FirebaseAuth? auth, FirebaseDatabase? database})
    : _auth = auth ?? FirebaseAuth.instance,
      _database = database ?? FirebaseDatabase.instance;

  final FirebaseAuth _auth;
  final FirebaseDatabase _database;

  Stream<DatabaseEvent> watchIncoming(String userId) =>
      _database.ref('recipeRecommendations/$userId').onValue;

  Future<void> sendToFriend({
    required String recipientUid,
    required Recipe recipe,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to recommend recipes.');
    if (user.uid == recipientUid) {
      throw ArgumentError('You cannot recommend a recipe to yourself.');
    }

    final reference = _database
        .ref('recipeRecommendations/$recipientUid')
        .push();
    final recommendationId = reference.key;
    if (recommendationId == null) {
      throw StateError('Could not create a recipe recommendation.');
    }

    final username = user.displayName?.trim();
    await reference.set({
      'senderUid': user.uid,
      'senderUsername': username == null || username.isEmpty
          ? 'Unknown user'
          : username,
      'recipeId': recipe.userId ?? recipe.userRecipeIdentifier ?? recipe.title,
      'recipe': recipe.toMap(),
      'sentAt': ServerValue.timestamp,
    });
  }

  Future<void> remove(String userId, String recommendationId) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != userId) {
      throw StateError('Sign in to manage your recipe recommendations.');
    }

    await _database
        .ref('recipeRecommendations/$userId/$recommendationId')
        .remove();
  }
}
