import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nutrition_math.dart';
import '../../../data/models/nutrition.dart';
import '../../../state/health_profile_provider.dart';
import '../../../state/nutrition_provider.dart';
import '../../widgets/common.dart';
import 'dw_widgets.dart';
import 'food_search_box.dart';
import 'quantity_input.dart';

const _mealSlots = <({String id, String label})>[
  (id: 'breakfast', label: 'Breakfast'),
  (id: 'lunch', label: 'Lunch'),
  (id: 'dinner', label: 'Dinner'),
  (id: 'snacks', label: 'Snacks'),
  (id: 'other', label: 'Other'),
];

/// Log what you ate, and see today's meals. Ported from `FoodLogTab.tsx` — the
/// two-column desktop layout stacks into one column on a phone.
class FoodLogTab extends ConsumerStatefulWidget {
  const FoodLogTab({super.key});

  @override
  ConsumerState<FoodLogTab> createState() => _FoodLogTabState();
}

class _FoodLogTabState extends ConsumerState<FoodLogTab> {
  String _mealType = 'breakfast';
  FoodItem? _selectedFood;
  String _quantityValue = '1';
  double? _quantityGrams;
  bool _saving = false;
  bool _showCustomForm = false;

  void _pickFood(FoodItem food) {
    setState(() {
      _selectedFood = food;
      _quantityGrams = null;
      const bucket = {'bowl', 'cup', 'plate', 'handful'};
      if (bucket.contains(food.quantityType)) {
        _quantityValue = 'medium';
      } else if (food.quantityType == 'spoon') {
        _quantityValue = '1_tsp';
      } else {
        _quantityValue = '1';
      }
    });
  }

  Future<void> _save() async {
    final food = _selectedFood;
    if (food == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(nutritionProvider.notifier).addFoodLog(
            LogFoodInput(
              foodId: food.id,
              mealType: _mealType,
              quantityType: food.quantityType,
              quantityValue: _quantityValue,
              quantityGrams: _quantityGrams,
              sourceType: 'catalog',
            ),
          );
      if (!mounted) return;
      setState(() {
        _selectedFood = null;
        _quantityValue = '1';
        _quantityGrams = null;
      });
    } catch (_) {
      /* the API client already surfaced the error */
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logCustom(CustomFood f) async {
    setState(() => _saving = true);
    try {
      await ref.read(nutritionProvider.notifier).addFoodLog(
            LogFoodInput(
              mealType: _mealType,
              quantityType: 'bowl',
              quantityValue: 'medium',
              quantityGrams: 100,
              sourceType: 'custom',
              customFoodId: f.id,
            ),
          );
    } catch (_) {
      /* surfaced by the API client */
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    final s = ref.watch(nutritionProvider);
    final notifier = ref.read(nutritionProvider.notifier);
    final dietType = ref.watch(healthProfileProvider.select((h) => h.lifestyle.diet));

    final food = _selectedFood;
    final preview = food == null ? null : previewNutrition(food, food.quantityType, _quantityValue, _quantityGrams);
    final isFav = food != null && s.favoriteFoods.contains(food.id);
    final todayFood = s.todayFood;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LegacyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DwHeading('Log a food'),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final slot in _mealSlots)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _mealType = slot.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _mealType == slot.id ? c.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: _mealType == slot.id ? c.primary : c.border),
                          ),
                          child: Text(
                            slot.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              height: 1.33,
                              color: _mealType == slot.id ? Colors.white : c.textSecondary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              FoodSearchBox(dietType: dietType, onSelect: _pickFood),
              if (s.favoriteFoods.isNotEmpty && food == null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    '${s.favoriteFoods.length} favorite food${s.favoriteFoods.length > 1 ? 's' : ''} saved — '
                    'search by name to reuse them.',
                    style: TextStyle(fontSize: 12, height: 1.33, color: c.textTertiary),
                  ),
                ),
              if (food != null)
                DwPanel(
                  margin: const EdgeInsets.only(top: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                food.name,
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.5, color: c.text),
                              ),
                            ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () async {
                                try {
                                  await notifier.toggleFavorite(food.id);
                                } catch (_) {/* surfaced by the API client */}
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Icon(
                                  isFav ? PhosphorIconsFill.star : PhosphorIconsRegular.star,
                                  size: 16,
                                  color: isFav ? AppColors.amber : c.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      QuantityInput(
                        quantityType: food.quantityType,
                        value: _quantityValue,
                        onChange: (v) => setState(() => _quantityValue = v),
                        grams: _quantityGrams,
                        onGramsChange: (g) => setState(() => _quantityGrams = g),
                      ),
                      if (preview != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 2,
                            children: [
                              Text('${fmtNum(preview.calories)} kcal', style: TextStyle(fontSize: 14, color: c.text)),
                              for (final part in [
                                'P ${fmtNum(preview.proteinG)}g',
                                'C ${fmtNum(preview.carbsG)}g',
                                'F ${fmtNum(preview.fatG)}g',
                                'Fibre ${fmtNum(preview.fibreG)}g',
                              ])
                                Text(part, style: TextStyle(fontSize: 14, color: c.textTertiary)),
                            ],
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: DwButton(
                            label: 'Add to ${_mealSlots.firstWhere((x) => x.id == _mealType).label}',
                            isLoading: _saving,
                            onPressed: _save,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: DwTextLink(
                    label: _showCustomForm ? 'Cancel custom food' : "Can't find it? Add a custom food",
                    onTap: () => setState(() => _showCustomForm = !_showCustomForm),
                  ),
                ),
              ),
              if (_showCustomForm)
                _CustomFoodForm(
                  onCreated: (created) {
                    setState(() => _showCustomForm = false);
                    _pickFood(
                      FoodItem(
                        id: 'custom:${created.id}',
                        name: created.name,
                        category: 'Custom',
                        quantityType: 'bowl',
                        dietTypes: const ['vegetarian', 'vegan', 'eggetarian', 'non_veg'],
                        per100g: created.per100g,
                        sizeGrams: const {'small': 100, 'medium': 150, 'large': 220},
                      ),
                    );
                  },
                ),
              if (s.customFoods.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const DwUpperLabel('Your custom foods'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final f in s.customFoods)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _logCustom(f),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: c.border),
                                ),
                                child: Text(f.name, style: TextStyle(fontSize: 12, height: 1.33, color: c.text)),
                              ),
                            ),
                        ],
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
              const DwHeading("Today's meals"),
              for (final slot in _mealSlots)
                if ((todayFood?.slots[slot.id] ?? const <FoodLogEntry>[]).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DwUpperLabel(slot.label, bottom: 6),
                        for (final item in todayFood!.slots[slot.id]!)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: DwLogRow(
                              title: item.foodName,
                              subtitle:
                                  '${(item.quantityGrams ?? 0) != 0 ? '${fmtNum(item.quantityGrams!)}g' : item.quantityValue}'
                                  ' · ${fmtNum(item.calories)} kcal',
                              onRemove: () async {
                                try {
                                  await notifier.removeFoodLog(item.id);
                                } catch (_) {/* surfaced by the API client */}
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
              if (todayFood == null || todayFood.isEmpty)
                Text('Nothing logged yet today.', style: TextStyle(fontSize: 14, height: 1.43, color: c.textTertiary)),
            ],
          ),
        ),
      ],
    );
  }
}

class _CustomFoodForm extends ConsumerStatefulWidget {
  final void Function(CustomFood created) onCreated;
  const _CustomFoodForm({required this.onCreated});

  @override
  ConsumerState<_CustomFoodForm> createState() => _CustomFoodFormState();
}

class _CustomFoodFormState extends ConsumerState<_CustomFoodForm> {
  final _name = TextEditingController();
  String _calories = '';
  String _protein = '';
  String _carbs = '';
  String _fat = '';
  String _fibre = '';
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  double _n(String v) => double.tryParse(v) ?? 0;

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty || _calories.isEmpty) return;
    setState(() => _saving = true);
    try {
      final per100g = NutrientSet(
        calories: _n(_calories),
        proteinG: _n(_protein),
        carbsG: _n(_carbs),
        fatG: _n(_fat),
        fibreG: _n(_fibre),
      );
      final created = await ref
          .read(nutritionProvider.notifier)
          .addCustomFood(name: _name.text, per100g: per100g, isEstimated: true);
      widget.onCreated(created);
    } catch (_) {
      /* surfaced by the API client */
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DwColors.of(context);
    final fields = <(String, ValueChanged<String>)>[
      ('Calories (per 100g)', (v) => _calories = v),
      ('Protein (g)', (v) => _protein = v),
      ('Carbs (g)', (v) => _carbs = v),
      ('Fat (g)', (v) => _fat = v),
      ('Fibre (g)', (v) => _fibre = v),
    ];
    return DwPanel(
      margin: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DwTextInput(controller: _name, hint: 'Food name'),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              // grid-cols-2 gap-2
              final w = (box.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in fields)
                    SizedBox(
                      width: w,
                      child: DwLabeled(label: f.$1, child: DwNumberInput(onChanged: f.$2)),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            'Values are per 100g, as you estimate them — marked "estimated" wherever shown.',
            style: TextStyle(fontSize: 11, height: 1.45, color: c.textTertiary),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: DwButton(label: 'Save custom food', isLoading: _saving, onPressed: _submit),
          ),
        ],
      ),
    );
  }
}
