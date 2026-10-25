import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/nutrition.dart';
import '../../../state/nutrition_provider.dart';
import '../../widgets/common.dart';
import 'dw_widgets.dart';

typedef _Macro = ({String label, double Function(NutrientSet) value, double Function(DailyTargets) target});

final List<_Macro> _macros = [
  (label: 'Protein', value: (n) => n.proteinG, target: (t) => t.proteinTargetG),
  (label: 'Carbs', value: (n) => n.carbsG, target: (t) => t.carbsTargetG),
  (label: 'Fat', value: (n) => n.fatG, target: (t) => t.fatTargetG),
  (label: 'Fibre', value: (n) => n.fibreG, target: (t) => t.fibreTargetG),
];

/// Today at a glance — calories vs target, macros, guidance and exercise.
/// Ported from `OverviewTab.tsx`.
class OverviewTab extends ConsumerWidget {
  final void Function(String tab) onNavigate;
  const OverviewTab({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = DwColors.of(context);
    final s = ref.watch(nutritionProvider);
    final todayFood = s.todayFood;
    final todayWorkout = s.todayWorkout;
    final targets = s.targets;
    final guidance = s.assessment?.guidance;

    final caloriesIn = todayFood?.dailyTotals.calories ?? 0;
    final caloriesBurned = todayWorkout?.totalCaloriesBurned ?? 0;
    final calorieTarget = targets?.calorieTarget ?? 2000;
    final remaining = math.max(calorieTarget - caloriesIn + caloriesBurned, 0);
    final pct = math.min((caloriesIn / calorieTarget * 100).round(), 150);

    TextStyle small(Color color) => TextStyle(fontSize: 14, height: 1.43, color: color);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LegacyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 16,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Today's calories",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.5, color: c.text),
                      ),
                      Text(
                        '${fmtNum(caloriesIn)} consumed · ${fmtNum(caloriesBurned)} burned (estimate) · '
                        '${fmtNum(remaining)} remaining of ${fmtNum(calorieTarget)}',
                        style: small(c.textTertiary),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      DwButton(label: 'Log food', onPressed: () => onNavigate('food')),
                      DwButton(
                        label: 'Log exercise',
                        variant: DwButtonVariant.secondary,
                        onPressed: () => onNavigate('exercise'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Bar(height: 10, fraction: math.min(pct, 100) / 100, color: pct > 100 ? c.danger : c.primary),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LegacyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DwHeading('Macros vs target'),
              LayoutBuilder(
                builder: (context, box) {
                  // grid-cols-2 gap-4
                  final w = (box.maxWidth - 16) / 2;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      for (final m in _macros)
                        SizedBox(
                          width: w,
                          child: _MacroCell(
                            label: m.label,
                            value: todayFood == null ? 0 : m.value(todayFood.dailyTotals),
                            target: targets == null ? 0 : m.target(targets),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        if (guidance != null) ...[
          const SizedBox(height: 20),
          LegacyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DwHeading('Dietary guidance', bottom: 8),
                Text(guidance.foodAssessment, style: small(c.text)),
                if (guidance.healthierAlternatives.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Try instead: ${guidance.healthierAlternatives.join(', ')}',
                      style: small(c.textTertiary),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (todayWorkout != null && todayWorkout.workouts.isNotEmpty) ...[
          const SizedBox(height: 20),
          LegacyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DwHeading("Today's exercise", bottom: 8),
                Text(
                  '${todayWorkout.workouts.length} exercise${todayWorkout.workouts.length > 1 ? 's' : ''} · '
                  '${(todayWorkout.totalDurationMin ?? 0) != 0 ? '${fmtNum(todayWorkout.totalDurationMin!)} min · ' : ''}'
                  '${fmtNum(todayWorkout.totalCaloriesBurned)} kcal burned (estimate)',
                  style: small(c.text),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MacroCell extends StatelessWidget {
  final String label;
  final double value;
  final double target;
  const _MacroCell({required this.label, required this.value, required this.target});

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    final pct = target != 0 ? math.min((value / target * 100).round(), 100) : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, height: 1.33, color: c.textTertiary)),
        Text.rich(
          TextSpan(
            text: fmtNum(value),
            children: [
              TextSpan(
                text: ' / ${target != 0 ? fmtNum(target) : '—'} g',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: c.textTertiary),
              ),
            ],
          ),
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.56, color: c.text),
        ),
        const SizedBox(height: 4),
        _Bar(height: 6, fraction: pct / 100, color: c.primary),
      ],
    );
  }
}

/// A rounded progress track on the secondary surface.
class _Bar extends StatelessWidget {
  final double height;
  final double fraction;
  final Color color;
  const _Bar({required this.height, required this.fraction, required this.color});

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: height,
        width: double.infinity,
        color: c.surfaceSecondary,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: fraction.clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
          ),
        ),
      ),
    );
  }
}
