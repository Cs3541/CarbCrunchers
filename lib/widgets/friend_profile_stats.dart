import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../nutrition/nutrition_day.dart';
import '../nutrition/nutrition_store.dart';

class FriendProfileStats extends StatefulWidget {
  const FriendProfileStats({required this.userId, super.key});

  final String userId;

  @override
  State<FriendProfileStats> createState() => _FriendProfileStatsState();
}

class _FriendProfileStatsState extends State<FriendProfileStats> {
  static const _primaryColor = Color(0xFF1F5DA8);
  static const _borderColor = Color(0xFFE7D7C1);

  late final Stream<History> _history = NutritionStore(
    userId: widget.userId,
  ).watch();
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _goals =
      FirebaseFirestore.instance
          .collection('user_goals')
          .doc(widget.userId)
          .snapshots();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StreamBuilder<History>(
          stream: _history,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const _StatsCard(
                title: 'Current streak',
                child: Text("Could not load this friend's streak."),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const LinearProgressIndicator();
            }

            final streak = currentStreak(
              snapshot.data ?? <String, NutritionDay>{},
              DateTime.now(),
            );
            return _StatsCard(
              title: 'Current streak',
              child: Row(
                children: [
                  const Icon(Icons.local_fire_department, color: _primaryColor),
                  const SizedBox(width: 8),
                  Text(
                    '$streak ${streak == 1 ? 'day' : 'days'}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _goals,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const _StatsCard(
                title: "This week's goals",
                child: Text("Could not load this friend's goals."),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const LinearProgressIndicator();
            }

            final data = snapshot.data?.data() ?? <String, dynamic>{};
            final weeks = _asMap(data['weeks']);
            final config = _asMap(
              weeks[_weekKey(DateTime.now())] ?? data['defaultGoals'],
            );
            final values = _asMap(config['values']);
            if (values.isEmpty) {
              return const _StatsCard(
                title: "This week's goals",
                child: Text('No goals have been set for this week.'),
              );
            }

            const goalLabels = <String, String>{
              'Weekly calories': 'Weekly calories',
              'Weekly protein (g)': 'Weekly protein',
              'Daily calories': 'Daily calories',
              'Daily protein (g)': 'Daily protein',
              'Daily carbs (g)': 'Daily carbs',
              'Daily fat (g)': 'Daily fat',
              'Daily sugar (g)': 'Daily sugar',
            };
            final goalRows = goalLabels.entries
                .where((entry) => values[entry.key] is num)
                .map((entry) {
                  final value = values[entry.key] as num;
                  final unit = entry.key.toLowerCase().contains('calories')
                      ? 'kcal'
                      : 'g';
                  return '${entry.value}: ${_formatNumber(value)} $unit';
                })
                .toList();

            return _StatsCard(
              title: "This week's goals",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (config['focus'] is String)
                    Text('Focus: ${config['focus']}'),
                  if (goalRows.isEmpty)
                    const Text('No weekly targets found.')
                  else
                    ...goalRows.map(
                      (goal) => Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(goal),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is! Map) return {};
    return Map<String, dynamic>.from(value);
  }

  static String _weekKey(DateTime date) {
    final monday = DateTime(date.year, date.month, date.day - date.weekday + 1);
    return dayId(monday);
  }

  static String _formatNumber(num value) => value % 1 == 0
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.title, required this.child});

  final String title;
  final Widget child;

  static const _primaryColor = Color(0xFF1F5DA8);
  static const _borderColor = Color(0xFFE7D7C1);

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: _primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
