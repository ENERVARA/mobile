// Dietary Wellness models — ported from `src/services/nutritionService.ts`.
//
// The wire format is the upstream nutrition service's snake_case JSON, passed
// through this backend's `/api/v1/nutrition/*` proxy, so the field names below
// mirror it verbatim.

double _d(dynamic v) => v is num ? v.toDouble() : (double.tryParse('${v ?? ''}') ?? 0);
double? _dn(dynamic v) => v == null ? null : _d(v);
int _i(dynamic v) => v is num ? v.toInt() : (int.tryParse('${v ?? ''}') ?? 0);
int? _in(dynamic v) => v == null ? null : _i(v);
String _s(dynamic v) => (v ?? '').toString();
String? _sn(dynamic v) => v?.toString();
List<String> _sl(dynamic v) => v is List ? v.map((e) => e.toString()).toList() : const [];
Map<String, dynamic> _m(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

/// Formats a number the way JavaScript prints it: `523` not `523.0`.
String fmtNum(num v) {
  if (v is int) return v.toString();
  if (v == v.roundToDouble() && v.abs() < 1e15) return v.toInt().toString();
  return v.toString();
}

/// `vegetarian | non_veg | vegan | eggetarian`
typedef DietType = String;

class AllergyItem {
  final String name;
  final String severity;
  const AllergyItem({required this.name, required this.severity});
  factory AllergyItem.fromJson(Map<String, dynamic> j) =>
      AllergyItem(name: _s(j['name']), severity: _s(j['severity']));
}

class NutritionProfile {
  final String id;
  final String? name;
  final String? email;
  final int? age;
  final String? sex;
  final double? heightCm;
  final double? weightKg;
  final double? bmi;
  final DietType? dietType;
  final List<String> conditions;
  final List<AllergyItem> allergies;
  final List<String> medications;
  final String? healthGoal;

  const NutritionProfile({
    required this.id,
    this.name,
    this.email,
    this.age,
    this.sex,
    this.heightCm,
    this.weightKg,
    this.bmi,
    this.dietType,
    this.conditions = const [],
    this.allergies = const [],
    this.medications = const [],
    this.healthGoal,
  });

  factory NutritionProfile.fromJson(Map<String, dynamic> j) => NutritionProfile(
        id: _s(j['id']),
        name: _sn(j['name']),
        email: _sn(j['email']),
        age: _in(j['age']),
        sex: _sn(j['sex']),
        heightCm: _dn(j['height_cm']),
        weightKg: _dn(j['weight_kg']),
        bmi: _dn(j['bmi']),
        dietType: _sn(j['diet_type']),
        conditions: _sl(j['conditions']),
        allergies: j['allergies'] is List
            ? (j['allergies'] as List).whereType<Map>().map((a) => AllergyItem.fromJson(Map<String, dynamic>.from(a))).toList()
            : const [],
        medications: _sl(j['medications']),
        healthGoal: _sn(j['health_goal']),
      );
}

class NutrientSet {
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fibreG;

  const NutrientSet({
    this.calories = 0,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
    this.fibreG = 0,
  });

  static const zero = NutrientSet();

  factory NutrientSet.fromJson(Map<String, dynamic> j) => NutrientSet(
        calories: _d(j['calories']),
        proteinG: _d(j['protein_g']),
        carbsG: _d(j['carbs_g']),
        fatG: _d(j['fat_g']),
        fibreG: _d(j['fibre_g']),
      );

  Map<String, dynamic> toJson() => {
        'calories': calories,
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
        'fibre_g': fibreG,
      };
}

NutrientSet? _ns(dynamic v) => v is Map ? NutrientSet.fromJson(Map<String, dynamic>.from(v)) : null;

class FoodItem {
  final String id;
  final String name;
  final String category;
  final String quantityType;
  final List<String> tags;
  final List<DietType> dietTypes;
  final NutrientSet? perUnit;
  final NutrientSet? per100g;
  final NutrientSet? per100ml;
  final Map<String, double>? sizeGrams;
  final String? source;
  final bool isEstimated;

  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantityType,
    this.tags = const [],
    this.dietTypes = const [],
    this.perUnit,
    this.per100g,
    this.per100ml,
    this.sizeGrams,
    this.source,
    this.isEstimated = false,
  });

  factory FoodItem.fromJson(Map<String, dynamic> j) => FoodItem(
        id: _s(j['id']),
        name: _s(j['name']),
        category: _s(j['category']),
        quantityType: _s(j['quantity_type']),
        tags: _sl(j['tags']),
        dietTypes: _sl(j['diet_types']),
        perUnit: _ns(j['per_unit']),
        per100g: _ns(j['per_100g']),
        per100ml: _ns(j['per_100ml']),
        sizeGrams: j['size_grams'] is Map
            ? _m(j['size_grams']).map((k, v) => MapEntry(k, _d(v)))
            : null,
        source: _sn(j['source']),
        isEstimated: j['is_estimated'] == true,
      );
}

class WorkoutItem {
  final String id;
  final String name;
  final String? category;
  final List<String> fields;
  final double? metValue;
  final double? caloriesPerRep;
  final String? icon;

  const WorkoutItem({
    required this.id,
    required this.name,
    this.category,
    this.fields = const [],
    this.metValue,
    this.caloriesPerRep,
    this.icon,
  });

  bool hasField(String field) => fields.contains(field);

  factory WorkoutItem.fromJson(Map<String, dynamic> j) => WorkoutItem(
        id: _s(j['id']),
        name: _s(j['name']),
        category: _sn(j['category']),
        fields: _sl(_m(j['input_schema'])['fields']),
        metValue: _dn(j['met_value']),
        caloriesPerRep: _dn(j['calories_per_rep']),
        icon: _sn(j['icon']),
      );
}

class FoodLogEntry {
  final int id;
  final String foodId;
  final String foodName;
  final String quantityType;
  final String quantityValue;
  final double? quantityGrams;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fibreG;

  const FoodLogEntry({
    required this.id,
    required this.foodId,
    required this.foodName,
    required this.quantityType,
    required this.quantityValue,
    this.quantityGrams,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fibreG,
  });

  factory FoodLogEntry.fromJson(Map<String, dynamic> j) => FoodLogEntry(
        id: _i(j['id']),
        foodId: _s(j['food_id']),
        foodName: _s(j['food_name']),
        quantityType: _s(j['quantity_type']),
        quantityValue: _s(j['quantity_value']),
        quantityGrams: _dn(j['quantity_grams']),
        calories: _d(j['calories']),
        proteinG: _d(j['protein_g']),
        carbsG: _d(j['carbs_g']),
        fatG: _d(j['fat_g']),
        fibreG: _d(j['fibre_g']),
      );
}

class TodayFoodLog {
  final Map<String, List<FoodLogEntry>> slots;
  final Map<String, NutrientSet> slotTotals;
  final NutrientSet dailyTotals;

  const TodayFoodLog({
    this.slots = const {},
    this.slotTotals = const {},
    this.dailyTotals = NutrientSet.zero,
  });

  bool get isEmpty => slots.values.every((s) => s.isEmpty);

  factory TodayFoodLog.fromJson(Map<String, dynamic> j) => TodayFoodLog(
        slots: _m(j['slots']).map(
          (k, v) => MapEntry(
            k,
            v is List ? v.whereType<Map>().map((e) => FoodLogEntry.fromJson(Map<String, dynamic>.from(e))).toList() : <FoodLogEntry>[],
          ),
        ),
        slotTotals: _m(j['slot_totals']).map((k, v) => MapEntry(k, NutrientSet.fromJson(_m(v)))),
        dailyTotals: NutrientSet.fromJson(_m(j['daily_totals'])),
      );
}

class WorkoutSet {
  final double? reps;
  final double? weightKg;
  const WorkoutSet({this.reps, this.weightKg});

  WorkoutSet copyWith({double? reps, double? weightKg, bool clearWeight = false}) =>
      WorkoutSet(reps: reps ?? this.reps, weightKg: clearWeight ? null : (weightKg ?? this.weightKg));

  factory WorkoutSet.fromJson(Map<String, dynamic> j) => WorkoutSet(reps: _dn(j['reps']), weightKg: _dn(j['weight_kg']));

  Map<String, dynamic> toJson() => {'reps': reps, 'weight_kg': weightKg};
}

class WorkoutLogEntry {
  final int id;
  final String workoutId;
  final String workoutName;
  final List<WorkoutSet>? sets;
  final double? durationMin;
  final double? distanceKm;
  final double? steps;
  final double caloriesBurned;

  const WorkoutLogEntry({
    required this.id,
    required this.workoutId,
    required this.workoutName,
    this.sets,
    this.durationMin,
    this.distanceKm,
    this.steps,
    required this.caloriesBurned,
  });

  factory WorkoutLogEntry.fromJson(Map<String, dynamic> j) => WorkoutLogEntry(
        id: _i(j['id']),
        workoutId: _s(j['workout_id']),
        workoutName: _s(j['workout_name']),
        sets: j['sets'] is List
            ? (j['sets'] as List).whereType<Map>().map((e) => WorkoutSet.fromJson(Map<String, dynamic>.from(e))).toList()
            : null,
        durationMin: _dn(j['duration_min']),
        distanceKm: _dn(j['distance_km']),
        steps: _dn(j['steps']),
        caloriesBurned: _d(j['calories_burned']),
      );
}

class TodayWorkoutLog {
  final List<WorkoutLogEntry> workouts;
  final double totalCaloriesBurned;
  final double? totalDurationMin;
  final double? totalDistanceKm;

  const TodayWorkoutLog({
    this.workouts = const [],
    this.totalCaloriesBurned = 0,
    this.totalDurationMin,
    this.totalDistanceKm,
  });

  factory TodayWorkoutLog.fromJson(Map<String, dynamic> j) => TodayWorkoutLog(
        workouts: j['workouts'] is List
            ? (j['workouts'] as List).whereType<Map>().map((e) => WorkoutLogEntry.fromJson(Map<String, dynamic>.from(e))).toList()
            : const [],
        totalCaloriesBurned: _d(j['total_calories_burned']),
        totalDurationMin: _dn(j['total_duration_min']),
        totalDistanceKm: _dn(j['total_distance_km']),
      );
}

class CustomFood {
  final int id;
  final String name;
  final NutrientSet per100g;
  final bool isEstimated;
  const CustomFood({required this.id, required this.name, required this.per100g, required this.isEstimated});

  factory CustomFood.fromJson(Map<String, dynamic> j) => CustomFood(
        id: _i(j['id']),
        name: _s(j['name']),
        per100g: NutrientSet.fromJson(_m(j['per_100g'])),
        isEstimated: j['is_estimated'] == true,
      );
}

class Recipe {
  final int id;
  final String name;
  final double servings;
  final NutrientSet perServing;
  const Recipe({required this.id, required this.name, required this.servings, required this.perServing});

  factory Recipe.fromJson(Map<String, dynamic> j) => Recipe(
        id: _i(j['id']),
        name: _s(j['name']),
        servings: _d(j['servings']),
        perServing: NutrientSet.fromJson(_m(j['per_serving'])),
      );
}

class MealItem {
  final String? foodCode;
  final int? customFoodId;
  final String quantityType;
  final String quantityValue;
  const MealItem({this.foodCode, this.customFoodId, required this.quantityType, required this.quantityValue});

  factory MealItem.fromJson(Map<String, dynamic> j) => MealItem(
        foodCode: _sn(j['food_code']),
        customFoodId: _in(j['custom_food_id']),
        quantityType: _s(j['quantity_type']),
        quantityValue: _s(j['quantity_value']),
      );

  Map<String, dynamic> toJson() => {
        'food_code': foodCode,
        'custom_food_id': customFoodId,
        'quantity_type': quantityType,
        'quantity_value': quantityValue,
      };
}

class Meal {
  final int id;
  final String name;
  final List<MealItem> items;
  const Meal({required this.id, required this.name, required this.items});

  factory Meal.fromJson(Map<String, dynamic> j) => Meal(
        id: _i(j['id']),
        name: _s(j['name']),
        items: j['items'] is List
            ? (j['items'] as List).whereType<Map>().map((e) => MealItem.fromJson(Map<String, dynamic>.from(e))).toList()
            : const [],
      );
}

class DailyTargets {
  final double calorieTarget;
  final double proteinTargetG;
  final double carbsTargetG;
  final double fatTargetG;
  final double fibreTargetG;

  const DailyTargets({
    required this.calorieTarget,
    required this.proteinTargetG,
    required this.carbsTargetG,
    required this.fatTargetG,
    required this.fibreTargetG,
  });

  factory DailyTargets.fromJson(Map<String, dynamic> j) => DailyTargets(
        calorieTarget: _d(j['calorie_target']),
        proteinTargetG: _d(j['protein_target_g']),
        carbsTargetG: _d(j['carbs_target_g']),
        fatTargetG: _d(j['fat_target_g']),
        fibreTargetG: _d(j['fibre_target_g']),
      );
}

class WeeklyReportDay {
  final String date;
  final bool hasLog;
  final double caloriesIn;
  final double caloriesBurned;
  final double netCalories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fibreG;

  const WeeklyReportDay({
    required this.date,
    required this.hasLog,
    required this.caloriesIn,
    required this.caloriesBurned,
    required this.netCalories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fibreG,
  });

  factory WeeklyReportDay.fromJson(Map<String, dynamic> j) => WeeklyReportDay(
        date: _s(j['date']),
        hasLog: j['has_log'] == true,
        caloriesIn: _d(j['calories_in']),
        caloriesBurned: _d(j['calories_burned']),
        netCalories: _d(j['net_calories']),
        proteinG: _d(j['protein_g']),
        carbsG: _d(j['carbs_g']),
        fatG: _d(j['fat_g']),
        fibreG: _d(j['fibre_g']),
      );
}

class WeeklyReportData {
  final String weekStart;
  final String weekEnd;
  final List<WeeklyReportDay> days;
  final double avgDailyCalories;
  final double oilyFoodDays;
  final double workoutFrequencyDays;
  final double totalDurationMin;
  final double totalDistanceKm;
  final double trainingVolumeKg;
  final double? caloriesPct;
  final double? proteinPct;
  final double? fibrePct;
  final double loggingConsistencyPct;
  final double caloriesInDelta;
  final double caloriesBurnedDelta;
  final double proteinDelta;

  const WeeklyReportData({
    required this.weekStart,
    required this.weekEnd,
    required this.days,
    required this.avgDailyCalories,
    required this.oilyFoodDays,
    required this.workoutFrequencyDays,
    required this.totalDurationMin,
    required this.totalDistanceKm,
    required this.trainingVolumeKg,
    required this.caloriesPct,
    required this.proteinPct,
    required this.fibrePct,
    required this.loggingConsistencyPct,
    required this.caloriesInDelta,
    required this.caloriesBurnedDelta,
    required this.proteinDelta,
  });

  factory WeeklyReportData.fromJson(Map<String, dynamic> j) {
    final totals = _m(j['totals']);
    final exercise = _m(j['exercise']);
    final goal = _m(j['goal_completion']);
    final cmp = _m(j['comparison_vs_previous_week']);
    return WeeklyReportData(
      weekStart: _s(j['week_start']),
      weekEnd: _s(j['week_end']),
      days: j['days'] is List
          ? (j['days'] as List).whereType<Map>().map((e) => WeeklyReportDay.fromJson(Map<String, dynamic>.from(e))).toList()
          : const [],
      avgDailyCalories: _d(totals['avg_daily_calories']),
      oilyFoodDays: _d(totals['oily_food_days']),
      workoutFrequencyDays: _d(exercise['workout_frequency_days']),
      totalDurationMin: _d(exercise['total_duration_min']),
      totalDistanceKm: _d(exercise['total_distance_km']),
      trainingVolumeKg: _d(exercise['training_volume_kg']),
      caloriesPct: _dn(goal['calories_pct']),
      proteinPct: _dn(goal['protein_pct']),
      fibrePct: _dn(goal['fibre_pct']),
      loggingConsistencyPct: _d(j['logging_consistency_pct']),
      caloriesInDelta: _d(cmp['calories_in_delta']),
      caloriesBurnedDelta: _d(cmp['calories_burned_delta']),
      proteinDelta: _d(cmp['protein_delta']),
    );
  }
}

class ClinicalGuidance {
  final bool isGood;
  final String foodAssessment;
  final String? multiDayPattern;
  final List<String> healthierAlternatives;
  final String dailyPortionLimit;
  final String? workoutImpact;

  const ClinicalGuidance({
    required this.isGood,
    required this.foodAssessment,
    this.multiDayPattern,
    this.healthierAlternatives = const [],
    this.dailyPortionLimit = '',
    this.workoutImpact,
  });

  factory ClinicalGuidance.fromJson(Map<String, dynamic> j) => ClinicalGuidance(
        isGood: j['is_good'] == true,
        foodAssessment: _s(j['food_assessment']),
        multiDayPattern: _sn(j['multi_day_pattern']),
        healthierAlternatives: _sl(j['healthier_alternatives']),
        dailyPortionLimit: _s(j['daily_portion_limit']),
        workoutImpact: _sn(j['workout_impact']),
      );
}

class AssessmentResult {
  final int assessmentId;
  final List<String> tips;
  final ClinicalGuidance? guidance;
  final String aiReport;

  const AssessmentResult({required this.assessmentId, this.tips = const [], this.guidance, this.aiReport = ''});

  factory AssessmentResult.fromJson(Map<String, dynamic> j) => AssessmentResult(
        assessmentId: _i(j['assessment_id']),
        tips: _sl(j['tips']),
        guidance: j['guidance'] is Map ? ClinicalGuidance.fromJson(_m(j['guidance'])) : null,
        aiReport: _s(j['ai_report']),
      );
}

/// Request body for `POST /v1/nutrition/food-log`.
class LogFoodInput {
  final String? foodId;
  final String mealType;
  final String quantityType;
  final String quantityValue;
  final double? quantityGrams;
  final String? sourceType; // catalog | custom | recipe
  final int? customFoodId;
  final int? recipeId;

  const LogFoodInput({
    this.foodId,
    required this.mealType,
    required this.quantityType,
    required this.quantityValue,
    this.quantityGrams,
    this.sourceType,
    this.customFoodId,
    this.recipeId,
  });

  /// Undefined fields are omitted, as `JSON.stringify` does on the web.
  Map<String, dynamic> toJson() => {
        if (foodId != null) 'food_id': foodId,
        'meal_type': mealType,
        'quantity_type': quantityType,
        'quantity_value': quantityValue,
        if (quantityGrams != null) 'quantity_grams': quantityGrams! == quantityGrams!.roundToDouble() ? quantityGrams!.toInt() : quantityGrams,
        if (sourceType != null) 'source_type': sourceType,
        if (customFoodId != null) 'custom_food_id': customFoodId,
        if (recipeId != null) 'recipe_id': recipeId,
      };
}

/// One exercise in a workout session (`POST /v1/nutrition/workout-log/session`).
class WorkoutSessionEntryInput {
  final String workoutId;
  final List<WorkoutSet>? sets;
  final double? durationMin;
  final double? distanceKm;
  final double? steps;
  final double? rounds;
  final String? intensity;

  const WorkoutSessionEntryInput({
    required this.workoutId,
    this.sets,
    this.durationMin,
    this.distanceKm,
    this.steps,
    this.rounds,
    this.intensity,
  });

  static Object _n(double v) => v == v.roundToDouble() ? v.toInt() : v;

  Map<String, dynamic> toJson() => {
        'workout_id': workoutId,
        if (sets != null) 'sets': sets!.map((s) => {'reps': s.reps == null ? null : _n(s.reps!), 'weight_kg': s.weightKg == null ? null : _n(s.weightKg!)}).toList(),
        if (durationMin != null) 'duration_min': _n(durationMin!),
        if (distanceKm != null) 'distance_km': _n(distanceKm!),
        if (steps != null) 'steps': _n(steps!),
        if (rounds != null) 'rounds': _n(rounds!),
        if (intensity != null) 'intensity': intensity,
      };
}
