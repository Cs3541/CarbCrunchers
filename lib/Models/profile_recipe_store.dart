import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/recipe_model.dart';

class ProfileRecipeStore {
  final _database = FirebaseDatabase.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> recordLogged(Recipe recipe) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in to track logged recipes.');
    }

    final recipeRecord = _recipeRecord(recipe);
    final recipeKey = base64Url
        .encode(
          utf8.encode('${recipeRecord['source']}:${recipeRecord['recipeId']}'),
        )
        .replaceAll('=', '');
    final matchToken = recipeMatchToken(
      recipeRecord['source']! as String,
      recipeRecord['recipeId']! as String,
    );
    final loggedAt = DateTime.now().millisecondsSinceEpoch;
    final reference = _database.ref(
      'profileImages/${user.uid}/recipeProfile/logged/$recipeKey',
    );

    final result = await reference.runTransaction((currentData) {
      final currentRecord = currentData is Map
          ? Map<Object?, Object?>.from(currentData)
          : <Object?, Object?>{};
      final currentCount = currentRecord['count'];

      return Transaction.success({
        ...recipeRecord,
        'count': (currentCount is num ? currentCount.toInt() : 0) + 1,
        'lastLoggedAt': loggedAt,
      });
    });

    if (!result.committed) {
      throw StateError('Could not save this logged recipe.');
    }

    final username = user.displayName?.trim().toLowerCase() ?? '';
    final indexReference = _database.ref('recentMealIndex/${user.uid}');
    final indexResult = await indexReference.runTransaction((currentData) {
      final currentIndex = currentData is Map
          ? Map<Object?, Object?>.from(currentData)
          : <Object?, Object?>{};
      final currentMeals = currentIndex['meals'];
      final meals = currentMeals is Map
          ? Map<String, Object?>.from(currentMeals)
          : <String, Object?>{};
      meals[matchToken] = {'lastLoggedAt': loggedAt};

      final recentMeals = meals.entries.toList()
        ..sort((a, b) {
          final aLoggedAt = _readLoggedAt(a.value);
          final bLoggedAt = _readLoggedAt(b.value);
          return bLoggedAt.compareTo(aLoggedAt);
        });
      for (final meal in recentMeals.skip(10)) {
        meals.remove(meal.key);
      }

      return Transaction.success({
        'username': username,
        'newestMealAt': loggedAt,
        'meals': meals,
      });
    });

    if (!indexResult.committed) {
      throw StateError('Could not update recent meal recommendations.');
    }
  }

  static String recipeMatchToken(String source, String recipeId) {
    final value = '$source:$recipeId';
    const mask = 0xffffffff;
    var firstHash = 0x811c9dc5;
    var secondHash = 0x9e3779b9;
    for (final codeUnit in value.codeUnits) {
      firstHash = ((firstHash ^ codeUnit) * 0x01000193) & mask;
      secondHash = ((secondHash ^ codeUnit) * 0x85ebca6b) & mask;
    }

    return '${firstHash.toRadixString(16).padLeft(8, '0')}'
        '${secondHash.toRadixString(16).padLeft(8, '0')}';
  }

  static int _readLoggedAt(Object? value) {
    if (value is! Map) return 0;
    final loggedAt = value['lastLoggedAt'];
    return loggedAt is num ? loggedAt.toInt() : 0;
  }

  Future<void> setFavorite(String userId, Recipe recipe) {
    return _database
        .ref('profileImages/$userId/recipeProfile/favorite')
        .set(_recipeRecord(recipe));
  }

  Map<String, Object?> _recipeRecord(Recipe recipe) {
    final isSavedRecipe = recipe.userRecipeIdentifier?.isNotEmpty ?? false;
    return {
      'source': isSavedRecipe ? 'saved_recipes' : 'recipes',
      'recipeId': isSavedRecipe
          ? recipe.userRecipeIdentifier
          : recipe.userId ?? recipe.title,
      'recipe': recipe.toMap(),
    };
  }
}
