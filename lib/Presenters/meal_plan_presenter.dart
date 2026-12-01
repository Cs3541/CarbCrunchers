import 'dart:async';

import '../models/meal_plan_model.dart';

class MealPlanPresenter {
  DateTime selectedWeekStart = DateTime.now().subtract(
    Duration(days: DateTime.now().weekday % 7),
  );

  List<PlannedMeal> _currentWeekMeals = [];
  List<PlannedMeal> get currentWeekMeals => _currentWeekMeals;

  final StreamController<List<PlannedMeal>> _mealsController =
      StreamController<List<PlannedMeal>>.broadcast();
  Stream<List<PlannedMeal>> get mealsStream => _mealsController.stream;

  final StreamController<List<MealPlanPreset>> _presetsController =
      StreamController<List<MealPlanPreset>>.broadcast();
  Stream<List<MealPlanPreset>> get presetsStream => _presetsController.stream;

  Future<void> fetchMealsForWeek() async {
    final allUserMeals = await PlannedMeal.fetchMealsForUser();

    final weekStart = DateTime(
      selectedWeekStart.year,
      selectedWeekStart.month,
      selectedWeekStart.day,
    );
    final weekEnd = weekStart.add(const Duration(days: 7));

    final weekMeals = allUserMeals.where((meal) {
      return meal.date.isAfter(weekStart.subtract(const Duration(seconds: 1))) &&
          meal.date.isBefore(weekEnd);
    }).toList();

    _currentWeekMeals = weekMeals;
    _mealsController.sink.add(weekMeals);
  }

  Future<void> fetchPresets() async {
    final presets = await MealPlanPreset.fetchPresetsForUser();
    _presetsController.sink.add(presets);
  }

  Future<void> saveCurrentWeekAsPreset(String presetName) async {
    await MealPlanPreset.savePreset(
      name: presetName,
      weekMeals: _currentWeekMeals,
    );
    await fetchPresets();
  }

  Future<void> applyPreset(
    MealPlanPreset preset, {
    bool replaceExisting = true,
  }) async {
    await MealPlanPreset.applyPresetToWeek(
      preset: preset,
      weekStart: selectedWeekStart,
      replaceExisting: replaceExisting,
    );
    await fetchMealsForWeek();
  }

  Future<void> deletePreset(String presetId) async {
    await MealPlanPreset.deletePreset(presetId);
    await fetchPresets();
  }

  Future<void> savePlannedMeal({
    String? existingDocId,
    required String mealType,
    required DateTime date,
    required String recipeId,
    List<String> sides = const [],
    String recipeSource = 'recipes',
    String? savedRecipeIdentifier,
  }) async {
    await PlannedMeal.addOrUpdateMeal(
      existingDocId: existingDocId,
      mealType: mealType,
      date: date,
      recipeId: recipeId,
      sides: sides,
      recipeSource: recipeSource,
      savedRecipeIdentifier: savedRecipeIdentifier,
    );
    await fetchMealsForWeek();
  }

  void changeWeek(int offsetWeeks) {
    selectedWeekStart = selectedWeekStart.add(Duration(days: offsetWeeks * 7));
    fetchMealsForWeek();
  }

  void dispose() {
    _mealsController.close();
    _presetsController.close();
  }
}