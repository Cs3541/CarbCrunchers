import 'package:carb_cruncher/models/nutrition_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'nutrition_day.dart';
import 'nutrition_store.dart';

const double mealShare = 1 / 3;

class NutritionPreferences {
  final String focus;
  final Map<String, double> goals;

  const NutritionPreferences({required this.focus, required this.goals});

  static Future<NutritionPreferences?> load({DateTime? now}) async {
    final date = now ?? DateTime.now();
    final store = NutritionStore();

    final day = (await store.days.doc(dayId(date)).get()).data();
    final fromDay = _parse(day?['focus'], day?['goals']);
    if (fromDay != null) return fromDay;

    final plan =
        (await FirebaseFirestore.instance
                .collection('user_goals')
                .doc(store.days.parent!.id)
                .get())
            .data();
    if (plan == null) return null;

    final monday = DateTime(date.year, date.month, date.day - date.weekday + 1);
    final weeks = plan['weeks'];
    final config =
        (weeks is Map ? weeks[dayId(monday)] : null) ?? plan['defaultGoals'];
    if (config is! Map) return null;

    return _parse(config['focus'], config['values']);
  }

  static NutritionPreferences? _parse(dynamic focus, dynamic values) {
    if (values is! Map) return null;

    final goals = <String, double>{
      for (final entry in values.entries)
        if (entry.key is String && entry.value is num)
          entry.key as String: (entry.value as num).toDouble(),
    };
    if (goals.isEmpty) return null;

    return NutritionPreferences(
      focus: focus == 'More protein' ? 'More protein' : 'Balanced',
      goals: goals,
    );
  }
}

List<String> checkAgainstGoals(Nutrition n, NutritionPreferences prefs) {
  final g = prefs.goals;
  final issues = <String>[];
  String fmt(double v) => v.round().toString();

  final calories = g['Daily calories'];
  if (calories != null && n.calories > calories * mealShare) {
    issues.add(
      '${fmt(n.calories)} cal is more than a third of your '
      '${fmt(calories)} cal daily goal.',
    );
  }

  void checkLimit(
    String name,
    double amount,
    String limitKey,
    String graceKey,
  ) {
    final limit = g[limitKey];
    if (limit == null) return;
    final allowed = limit + (g[graceKey] ?? 0);

    if (amount > allowed) {
      issues.add(
        '${fmt(amount)} g $name is over your daily limit of ${fmt(allowed)} g.',
      );
    } else if (amount > limit * mealShare) {
      issues.add(
        '${fmt(amount)} g $name is more than a third of your '
        '${fmt(limit)} g daily limit.',
      );
    }
  }

  checkLimit('fat', n.fat, 'Daily fat (g)', 'Daily fat grace (g)');
  checkLimit('sugar', n.sugar, 'Daily sugar (g)', 'Daily sugar grace (g)');

  final protein = g['Daily protein (g)'];
  if (prefs.focus == 'More protein' &&
      protein != null &&
      n.protein < protein * mealShare) {
    issues.add(
      '${fmt(n.protein)} g protein is under a third of your '
      '${fmt(protein)} g daily protein goal.',
    );
  }

  return issues;
}
