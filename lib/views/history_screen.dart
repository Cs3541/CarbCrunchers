import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../nutrition/day_history_view.dart';
import '../nutrition/nutrition_day.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.history});

  final History? history;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

enum _HistoryPeriod { week, month, year }

class _HistoryScreenState extends State<HistoryScreen> {
  static const _backgroundColor = Color.fromARGB(255, 247, 231, 206);
  static const _primaryColor = Color(0xFF1F5DA8);

  _HistoryPeriod _period = _HistoryPeriod.week;

  static const _nutrients = ['Protein', 'Carbs', 'Fat', 'Sugar', 'Calories'];
  String _nutrient = 'Protein';

  DateTime _start(DateTime today) => switch (_period) {
    _HistoryPeriod.week => DateTime(today.year, today.month, today.day - 6),
    _HistoryPeriod.month => DateTime(today.year, today.month, today.day - 29),
    _HistoryPeriod.year => DateTime(today.year, today.month - 11),
  };

  String _formatDate(DateTime date) {
    if (_period == _HistoryPeriod.year) {
      const monthNames = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return monthNames[date.month - 1];
    }

    return '${date.month}/${date.day}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text('History'),
        backgroundColor: _backgroundColor,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SegmentedButton<_HistoryPeriod>(
            key: const ValueKey('history-range-selector'),
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                return states.contains(WidgetState.selected)
                    ? _primaryColor
                    : Colors.white;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                return states.contains(WidgetState.selected)
                    ? Colors.white
                    : _primaryColor;
              }),
              side: WidgetStateProperty.resolveWith((states) {
                return BorderSide(
                  color: states.contains(WidgetState.selected)
                      ? _primaryColor
                      : _primaryColor.withValues(alpha: 0.35),
                );
              }),
            ),
            segments: const [
              ButtonSegment(value: _HistoryPeriod.week, label: Text('1 week')),
              ButtonSegment(
                value: _HistoryPeriod.month,
                label: Text('1 month'),
              ),
              ButtonSegment(value: _HistoryPeriod.year, label: Text('1 year')),
            ],
            selected: {_period},
            onSelectionChanged: (selection) {
              setState(() => _period = selection.first);
            },
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            initialValue: _nutrient,
            decoration: const InputDecoration(labelText: 'Nutrient'),
            items: [
              for (final name in _nutrients)
                DropdownMenuItem(value: name, child: Text(name)),
            ],
            onChanged: (name) {
              if (name != null) setState(() => _nutrient = name);
            },
          ),
          const SizedBox(height: 12),
          if (widget.history case final history?)
            _buildChart(history, DateTime.now())
          else
            DayHistoryView(builder: _buildChart),
        ],
      ),
    );
  }

  Widget _buildChart(History history, DateTime today) {
    final start = _start(today);
    // UTC dates keep days evenly spaced across daylight-saving changes.
    final first = DateTime.utc(start.year, start.month, start.day);
    final last = DateTime.utc(today.year, today.month, today.day);
    final count = last.difference(first).inDays + 1;
    final name = _nutrient.toLowerCase();
    final targetKey = name == 'calories' ? 'Daily calories' : 'Daily $name (g)';
    final days = List.generate(count, (i) {
      final day = history[dayId(first.add(Duration(days: i)))];
      final goal = day?.goals[targetKey];
      final logged = day?.totals[name];
      if (logged == null || goal == null) return null;
      return (logged: logged, goal: goal);
    });
    final points = days.nonNulls;
    final unit = name == 'calories' ? 'kcal' : 'g';
    final labels = List.generate(_period == _HistoryPeriod.week ? 7 : 5, (i) {
      final divisions = _period == _HistoryPeriod.week ? 6 : 4;
      return _formatDate(
        first.add(Duration(days: (i * (count - 1) / divisions).round())),
      );
    });
    final above = points.where((p) => p.logged > p.goal + 1e-6).length;
    final below = points.where((p) => p.logged + 1e-6 < p.goal).length;
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$_nutrient ($unit)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Wrap(
              spacing: 16,
              children: [
                Text('● Logged', style: TextStyle(color: _primaryColor)),
                Text(
                  '◆ Daily goal',
                  style: TextStyle(color: Color(0xFF954100)),
                ),
              ],
            ),
            if (points.isEmpty)
              const SizedBox(
                height: 220,
                child: Center(child: Text('No history data yet')),
              )
            else ...[
              SizedBox(
                height: 220,
                width: double.infinity,
                child: CustomPaint(painter: _HistoryPainter(days, labels)),
              ),
              Text(
                'Recorded days: $above above goal, $below below, '
                '${points.length - above - below} at goal.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

typedef _Point = ({double logged, double goal});

class _HistoryPainter extends CustomPainter {
  const _HistoryPainter(this.days, this.labels);
  final List<_Point?> days;
  final List<String> labels;

  void _label(Canvas canvas, String text, double x, double y, double width) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.black54, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(x.clamp(0.0, math.max(0.0, width - painter.width)).toDouble(), y),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(45, 12, size.width - 8, size.height - 24);
    if (plot.width <= 0) return;
    final maxValue = days.nonNulls
        .fold<double>(1, (v, p) => math.max(v, math.max(p.logged, p.goal)))
        .ceilToDouble();
    final grid = Paint()..color = Colors.black12;
    for (var i = 0; i <= 2; i++) {
      final value = maxValue * i / 2;
      final y = plot.bottom - plot.height * i / 2;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      _label(
        canvas,
        value.toStringAsFixed(value == value.round() ? 0 : 1),
        0,
        y - 7,
        size.width,
      );
    }
    for (var i = 0; i < labels.length; i++) {
      final x = plot.left + plot.width * i / (labels.length - 1);
      _label(canvas, labels[i], x - 12, plot.bottom + 6, size.width);
    }
    void series(bool goal) {
      final paint = Paint()
        ..color = goal ? const Color(0xFF954100) : const Color(0xFF1F5DA8)
        ..strokeWidth = goal ? 3 : 1.5;
      Offset? previous;
      for (var i = 0; i < days.length; i++) {
        final day = days[i];
        if (day == null) {
          previous = null;
          continue;
        }
        final value = goal ? day.goal : day.logged;
        final pos = Offset(
          plot.left + plot.width * i / (days.length - 1),
          plot.bottom - plot.height * value / maxValue,
        );
        if (previous != null) canvas.drawLine(previous, pos, paint);
        if (goal) {
          final marker = Path()
            ..moveTo(pos.dx, pos.dy - 4)
            ..relativeLineTo(4, 4)
            ..relativeLineTo(-4, 4)
            ..relativeLineTo(-4, -4)
            ..close();
          canvas.drawPath(marker, paint);
        } else {
          canvas.drawCircle(pos, 2.5, paint);
        }
        previous = pos;
      }
    }

    series(true);
    series(false);
  }

  @override
  bool shouldRepaint(_HistoryPainter oldDelegate) =>
      oldDelegate.days != days || oldDelegate.labels != labels;
}