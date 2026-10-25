import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/nutrition.dart';
import '../../../state/nutrition_provider.dart';
import '../../widgets/common.dart';
import 'dw_widgets.dart';
import 'exercise_search_box.dart';

class _Draft {
  final String key;
  final String name;
  final String? icon;
  final WorkoutSessionEntryInput entry;
  const _Draft({required this.key, required this.name, required this.icon, required this.entry});
}

String _label(String? icon, String name) => [if ((icon ?? '').isNotEmpty) icon!, name].join(' ');

/// Log a workout session and see today's workouts. Ported from
/// `ExerciseLogTab.tsx` — the two-column desktop layout stacks on a phone.
class ExerciseLogTab extends ConsumerStatefulWidget {
  const ExerciseLogTab({super.key});

  @override
  ConsumerState<ExerciseLogTab> createState() => _ExerciseLogTabState();
}

class _ExerciseLogTabState extends ConsumerState<ExerciseLogTab> {
  final List<_Draft> _drafts = [];
  WorkoutItem? _editing;
  bool _saving = false;

  void _addDraft(WorkoutSessionEntryInput entry, WorkoutItem exercise) {
    setState(() {
      _drafts.add(
        _Draft(key: '${exercise.id}-${DateTime.now().microsecondsSinceEpoch}', name: exercise.name, icon: exercise.icon, entry: entry),
      );
      _editing = null;
    });
  }

  Future<void> _saveSession() async {
    if (_drafts.isEmpty) return;
    setState(() => _saving = true);
    try {
      await ref.read(nutritionProvider.notifier).addWorkoutSession(_drafts.map((d) => d.entry).toList());
      if (mounted) setState(_drafts.clear);
    } catch (_) {
      /* surfaced by the API client */
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    final today = ref.watch(nutritionProvider.select((s) => s.todayWorkout));
    final editing = _editing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LegacyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DwHeading('Log a workout'),
              ExerciseSearchBox(onSelect: (ex) => setState(() => _editing = ex)),
              if (editing != null)
                _ExerciseEntryEditor(
                  key: ValueKey(editing.id),
                  exercise: editing,
                  onAdd: (entry) => _addDraft(entry, editing),
                  onCancel: () => setState(() => _editing = null),
                ),
              if (_drafts.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const DwUpperLabel('This session'),
                      for (final d in _drafts)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(color: c.surfaceSecondary, borderRadius: BorderRadius.circular(10)),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _label(d.icon, d.name),
                                    style: TextStyle(fontSize: 14, height: 1.43, color: c.text),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                DwIconButton(onTap: () => setState(() => _drafts.removeWhere((x) => x.key == d.key))),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: DwButton(
                          label: 'Save workout (${_drafts.length} exercise${_drafts.length > 1 ? 's' : ''})',
                          isLoading: _saving,
                          onPressed: _saveSession,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LegacyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DwHeading("Today's workouts"),
              if (today != null && today.workouts.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 2,
                    children: [
                      Text('${fmtNum(today.totalCaloriesBurned)} kcal burned (estimate)',
                          style: TextStyle(fontSize: 14, height: 1.43, color: c.text)),
                      if ((today.totalDurationMin ?? 0) != 0)
                        Text('${fmtNum(today.totalDurationMin!)} min',
                            style: TextStyle(fontSize: 14, height: 1.43, color: c.textTertiary)),
                      if ((today.totalDistanceKm ?? 0) != 0)
                        Text('${fmtNum(today.totalDistanceKm!)} km',
                            style: TextStyle(fontSize: 14, height: 1.43, color: c.textTertiary)),
                    ],
                  ),
                ),
                for (final w in today.workouts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: DwLogRow(
                      title: w.workoutName,
                      subtitle: '${_describeEntry(w)} · ${fmtNum(w.caloriesBurned)} kcal',
                      onRemove: () async {
                        try {
                          await ref.read(nutritionProvider.notifier).removeWorkoutLog(w.id);
                        } catch (_) {/* surfaced by the API client */}
                      },
                    ),
                  ),
              ] else
                Text('No workouts logged yet today.', style: TextStyle(fontSize: 14, height: 1.43, color: c.textTertiary)),
            ],
          ),
        ),
      ],
    );
  }
}

String _describeEntry(WorkoutLogEntry w) {
  final parts = <String>[];
  if (w.sets != null && w.sets!.isNotEmpty) parts.add('${w.sets!.length} sets');
  if ((w.durationMin ?? 0) != 0) parts.add('${fmtNum(w.durationMin!)} min');
  if ((w.distanceKm ?? 0) != 0) parts.add('${fmtNum(w.distanceKm!)} km');
  if ((w.steps ?? 0) != 0) parts.add('${fmtNum(w.steps!)} steps');
  return parts.isEmpty ? 'logged' : parts.join(' · ');
}

class _SetRow {
  final int id;
  double? reps;
  double? weightKg;
  _SetRow(this.id, this.reps, this.weightKg);
}

class _ExerciseEntryEditor extends StatefulWidget {
  final WorkoutItem exercise;
  final ValueChanged<WorkoutSessionEntryInput> onAdd;
  final VoidCallback onCancel;
  const _ExerciseEntryEditor({super.key, required this.exercise, required this.onAdd, required this.onCancel});

  @override
  State<_ExerciseEntryEditor> createState() => _ExerciseEntryEditorState();
}

class _ExerciseEntryEditorState extends State<_ExerciseEntryEditor> {
  late final bool _isSetsBased = widget.exercise.hasField('sets');
  int _nextId = 0;
  late List<_SetRow> _sets;
  double? _durationMin;
  double? _distanceKm;
  double? _steps;
  double? _rounds;
  String _intensity = 'moderate';

  @override
  void initState() {
    super.initState();
    final ex = widget.exercise;
    _sets = _isSetsBased ? [_SetRow(_nextId++, 10, ex.hasField('weight_kg') ? 20 : null)] : [];
    _durationMin = ex.hasField('duration_min') ? 20 : null;
    _rounds = ex.hasField('rounds') ? 3 : null;
  }

  void _submit() {
    final ex = widget.exercise;
    widget.onAdd(
      WorkoutSessionEntryInput(
        workoutId: ex.id,
        sets: _isSetsBased ? _sets.map((s) => WorkoutSet(reps: s.reps, weightKg: s.weightKg)).toList() : null,
        durationMin: _durationMin,
        distanceKm: _distanceKm,
        steps: _steps,
        rounds: ex.hasField('rounds') ? _rounds : null,
        intensity: ex.hasField('intensity') ? _intensity : null,
      ),
    );
  }

  double? _parse(String v) => v.isEmpty ? null : double.tryParse(v);

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    final ex = widget.exercise;

    return DwPanel(
      margin: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _label(ex.icon, ex.name),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.5, color: c.text),
            ),
          ),
          if (_isSetsBased)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < _sets.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      key: ValueKey(_sets[i].id),
                      children: [
                        SizedBox(
                          width: 40,
                          child: Text('Set ${i + 1}', style: TextStyle(fontSize: 12, color: c.textTertiary)),
                        ),
                        const SizedBox(width: 8),
                        // `w-20` / `w-24` on the web, which flex-shrink on a narrow
                        // screen — capped widths that give way here too.
                        Flexible(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 80),
                            child: DwNumberInput(
                              hint: 'Reps',
                              value: _sets[i].reps,
                              onChanged: (v) => _sets[i].reps = double.tryParse(v) ?? 0,
                            ),
                          ),
                        ),
                        if (ex.hasField('weight_kg')) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 96),
                              child: DwNumberInput(
                                hint: 'Weight (kg)',
                                value: _sets[i].weightKg,
                                onChanged: (v) => _sets[i].weightKg = double.tryParse(v) ?? 0,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        DwIconButton(onTap: () => setState(() => _sets.removeAt(i))),
                      ],
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: DwTextLink(
                    label: '+ Add set',
                    onTap: () => setState(() {
                      final last = _sets.isEmpty ? null : _sets.last;
                      _sets.add(_SetRow(_nextId++, last?.reps ?? 10, last?.weightKg));
                    }),
                  ),
                ),
                if (ex.hasField('duration_min'))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _numberField('Duration (min, optional)', _durationMin, (v) => _durationMin = v),
                    ),
                  ),
              ],
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (ex.hasField('duration_min')) _numberField('Duration (min)', _durationMin, (v) => _durationMin = v),
                if (ex.hasField('distance_km')) _numberField('Distance (km)', _distanceKm, (v) => _distanceKm = v),
                if (ex.hasField('steps')) _numberField('Steps', _steps, (v) => _steps = v),
                if (ex.hasField('rounds')) _numberField('Rounds', _rounds, (v) => _rounds = v),
                if (ex.hasField('intensity'))
                  DwLabeled(
                    label: 'Intensity',
                    child: SizedBox(
                      width: 120,
                      child: WebSelect<String>(
                        value: _intensity,
                        height: 36,
                        radius: 10,
                        fontSize: 14,
                        borderWidth: 1,
                        options: const [
                          (value: 'low', label: 'Low'),
                          (value: 'moderate', label: 'Moderate'),
                          (value: 'high', label: 'High'),
                        ],
                        onChanged: (v) => setState(() => _intensity = v ?? 'moderate'),
                      ),
                    ),
                  ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                DwButton(label: 'Add to session', onPressed: _submit),
                const SizedBox(width: 8),
                DwButton(label: 'Cancel', variant: DwButtonVariant.ghost, onPressed: widget.onCancel),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberField(String label, double? value, void Function(double?) set) {
    return DwLabeled(
      label: label,
      child: DwNumberInput(width: 96, value: value, onChanged: (v) => set(_parse(v))),
    );
  }
}
