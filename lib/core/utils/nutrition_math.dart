import '../../data/models/nutrition.dart';

/// Client-side mirror of the backend's `calculate_nutrition` — used only for the
/// instant preview as the user adjusts a quantity. The server recomputes
/// authoritatively on save, so this only has to follow the same formula.
/// Ported from `features/dietaryWellness/nutritionMath.ts`.
NutrientSet previewNutrition(
  FoodItem food,
  String quantityType,
  String quantityValue,
  double? quantityGrams,
) {
  NutrientSet scale(NutrientSet? nu, double factor) {
    if (nu == null) return NutrientSet.zero;
    return NutrientSet(
      calories: _round2(nu.calories * factor),
      proteinG: _round2(nu.proteinG * factor),
      carbsG: _round2(nu.carbsG * factor),
      fatG: _round2(nu.fatG * factor),
      fibreG: _round2(nu.fibreG * factor),
    );
  }

  // `quantityGrams && food.per_100g` — 0 is falsy on the web too.
  if (quantityGrams != null && quantityGrams != 0 && food.per100g != null) {
    return scale(food.per100g, quantityGrams / 100);
  }

  final qt = quantityType.toLowerCase();
  if (qt == 'count' || qt == 'piece' || qt == 'slice') {
    final parsed = double.tryParse(quantityValue);
    final qty = (parsed == null || parsed == 0) ? 1.0 : parsed;
    return scale(food.perUnit, qty);
  }

  if (qt == 'bowl' || qt == 'cup' || qt == 'plate' || qt == 'handful') {
    final sizes = food.sizeGrams ?? const {'small': 100.0, 'medium': 150.0, 'large': 220.0};
    final grams = sizes[quantityValue] ?? sizes['medium'] ?? 150.0;
    return scale(food.per100g, grams / 100);
  }

  if (qt == 'glass') {
    return scale(food.per100ml ?? food.per100g, 250 / 100);
  }

  if (qt == 'spoon') {
    final ml = quantityValue == '1_tbsp' ? 15.0 : 5.0;
    return scale(food.per100ml ?? food.per100g, ml / 100);
  }

  return NutrientSet.zero;
}

NutrientSet previewCustomNutrition(NutrientSet per100g, double grams) {
  final factor = grams / 100;
  return NutrientSet(
    calories: _round2(per100g.calories * factor),
    proteinG: _round2(per100g.proteinG * factor),
    carbsG: _round2(per100g.carbsG * factor),
    fatG: _round2(per100g.fatG * factor),
    fibreG: _round2(per100g.fibreG * factor),
  );
}

double _round2(double n) => (n * 100).round() / 100;
