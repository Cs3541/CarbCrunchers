import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/recipe_model.dart';

class PlannedMeal {
  final String id;
  final String mealType; // 'Breakfast', 'Lunch', 'Dinner', 'Snack'
  final List<String> sides;
  final DateTime date;
  final String recipeId;
  final String recipeSource;
  final String? savedRecipeIdentifier;
  final Recipe? recipe;

  PlannedMeal({
    required this.id,
    required this.mealType,
    required this.date,
    required this.recipeId,
    this.sides = const [],
    this.recipeSource = 'recipes',
    this.savedRecipeIdentifier,
    this.recipe,
  });

  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  // Stored meal plan for the logged-in user
  static Future<List<PlannedMeal>> fetchMealsForUser() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    final snapshot = await _firestore
        .collection('meal_plans')
        .where('userId', isEqualTo: userId)
        .get();

    // Fetch saved recipes once if needed instead of inside the loop
    List<Recipe>? cachedSavedRecipes;
    List<PlannedMeal> userMeals = [];

    for (var doc in snapshot.docs) {
      final data = doc.data();
      final recipeId = data['recipeId'] ?? '';
      final recipeSource = data['recipeSource'] ?? 'recipes';
      final savedRecipeIdentifier = data['savedRecipeIdentifier'] as String?;

      Recipe? fetchedRecipe;
      if (recipeId.isNotEmpty) {
        if (recipeSource == 'saved_recipes') {
          cachedSavedRecipes ??= await Recipe.fetchUserRecipes();
          final identifier = savedRecipeIdentifier ?? recipeId;
          for (final savedRecipe in cachedSavedRecipes) {
            if (savedRecipe.userRecipeIdentifier == identifier) {
              fetchedRecipe = savedRecipe;
              break;
            }
          }
        } else {
          final recipeDoc =
              await _firestore.collection('recipes').doc(recipeId).get();

          if (recipeDoc.exists && recipeDoc.data() != null) {
            fetchedRecipe = Recipe.fromMap(
              recipeDoc.id,
              Map<String, dynamic>.from(recipeDoc.data()!),
            );
          }
        }
      }

      userMeals.add(
        PlannedMeal(
          id: doc.id,
          mealType: data['mealType'] ?? 'Meal',
          date: (data['date'] as Timestamp).toDate(),
          recipeId: recipeId,
          sides: List<String>.from(data['sides'] ?? []),
          recipeSource: recipeSource,
          savedRecipeIdentifier: savedRecipeIdentifier,
          recipe: fetchedRecipe,
        ),
      );
    }

    return userMeals;
  }

  // Add a new meal or update/swap an existing one in Firestore
  static Future<void> addOrUpdateMeal({
    String? existingDocId,
    required String mealType,
    required DateTime date,
    required String recipeId,
    List<String> sides = const [],
    String recipeSource = 'recipes',
    String? savedRecipeIdentifier,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final data = <String, dynamic>{
      'userId': userId,
      'mealType': mealType,
      'date': Timestamp.fromDate(date),
      'recipeId': recipeId,
      'sides': sides,
      'recipeSource': recipeSource,
    };
    if (savedRecipeIdentifier != null) {
      data['savedRecipeIdentifier'] = savedRecipeIdentifier;
    }

    if (existingDocId != null && existingDocId.isNotEmpty) {
      await _firestore.collection('meal_plans').doc(existingDocId).update(data);
    } else {
      await _firestore.collection('meal_plans').add(data);
    }
  }

  // Delete a planned meal
  static Future<void> deleteMeal(String mealPlanId) async {
    await _firestore.collection('meal_plans').doc(mealPlanId).delete();
  }
}

class PresetMealItem {
  final int dayOffset; // 0 = Sunday ... 6 = Saturday
  final String mealType;
  final String recipeId;
  final String recipeTitle;
  final List<String> sides;
  final String recipeSource;
  final String? savedRecipeIdentifier;

  PresetMealItem({
    required this.dayOffset,
    required this.mealType,
    required this.recipeId,
    required this.recipeTitle,
    this.sides = const [],
    this.recipeSource = 'recipes',
    this.savedRecipeIdentifier,
  });

  Map<String, dynamic> toMap() => {
        'dayOffset': dayOffset,
        'mealType': mealType,
        'recipeId': recipeId,
        'recipeTitle': recipeTitle,
        'sides': sides,
        'recipeSource': recipeSource,
        if (savedRecipeIdentifier != null)
          'savedRecipeIdentifier': savedRecipeIdentifier,
      };

  factory PresetMealItem.fromMap(Map<String, dynamic> map) => PresetMealItem(
        dayOffset: (map['dayOffset'] ?? 0) as int,
        mealType: (map['mealType'] ?? 'Meal').toString(),
        recipeId: (map['recipeId'] ?? '').toString(),
        recipeTitle: (map['recipeTitle'] ?? 'Recipe').toString(),
        sides: List<String>.from(map['sides'] ?? []),
        recipeSource: (map['recipeSource'] ?? 'recipes').toString(),
        savedRecipeIdentifier: map['savedRecipeIdentifier'] as String?,
      );
}

class MealPlanPreset {
  final String id;
  final String name;
  final List<PresetMealItem> meals;

  MealPlanPreset({
    required this.id,
    required this.name,
    required this.meals,
  });

  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static Future<List<MealPlanPreset>> fetchPresetsForUser() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    final snapshot = await _firestore
        .collection('meal_plan_presets')
        .where('userId', isEqualTo: userId)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final rawMeals = (data['meals'] as List<dynamic>? ?? []);
      return MealPlanPreset(
        id: doc.id,
        name: (data['name'] ?? 'Unnamed Preset').toString(),
        meals: rawMeals
            .map((m) => PresetMealItem.fromMap(Map<String, dynamic>.from(m)))
            .toList(),
      );
    }).toList();
  }

  static Future<void> savePreset({
    required String name,
    required List<PlannedMeal> weekMeals,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final items = weekMeals.map((meal) {
      return PresetMealItem(
        dayOffset: meal.date.weekday % 7, // Sunday = 0 .. Saturday = 6
        mealType: meal.mealType,
        recipeId: meal.recipeId,
        recipeTitle: meal.recipe?.title ?? 'Recipe',
        sides: meal.sides,
        recipeSource: meal.recipeSource,
        savedRecipeIdentifier: meal.savedRecipeIdentifier,
      ).toMap();
    }).toList();

    await _firestore.collection('meal_plan_presets').add({
      'userId': userId,
      'name': name.trim(),
      'meals': items,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> applyPresetToWeek({
    required MealPlanPreset preset,
    required DateTime weekStart,
    bool replaceExisting = true,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final normalizedStart =
        DateTime(weekStart.year, weekStart.month, weekStart.day, 12);
    final batch = _firestore.batch();

    if (replaceExisting) {
      final startBoundary =
          DateTime(weekStart.year, weekStart.month, weekStart.day);
      final endBoundary = startBoundary.add(const Duration(days: 7));

      final existingSnapshot = await _firestore
          .collection('meal_plans')
          .where('userId', isEqualTo: userId)
          .get();

      for (final doc in existingSnapshot.docs) {
        final mealDate = (doc.data()['date'] as Timestamp).toDate();
        if (!mealDate.isBefore(startBoundary) &&
            mealDate.isBefore(endBoundary)) {
          batch.delete(doc.reference);
        }
      }
    }

    for (final item in preset.meals) {
      final targetDate = normalizedStart.add(Duration(days: item.dayOffset));
      final newDocRef = _firestore.collection('meal_plans').doc();

      final data = <String, dynamic>{
        'userId': userId,
        'mealType': item.mealType,
        'date': Timestamp.fromDate(targetDate),
        'recipeId': item.recipeId,
        'sides': item.sides,
        'recipeSource': item.recipeSource,
      };
      if (item.savedRecipeIdentifier != null) {
        data['savedRecipeIdentifier'] = item.savedRecipeIdentifier;
      }

      batch.set(newDocRef, data);
    }

    await batch.commit();
  }

  static Future<void> deletePreset(String presetId) async {
    await _firestore.collection('meal_plan_presets').doc(presetId).delete();
  }
}