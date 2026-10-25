import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/models/nutrition.dart';
import '../data/services/nutrition_service.dart';

final nutritionServiceProvider = Provider((ref) => const NutritionService());

final nutritionProvider = StateNotifierProvider<NutritionController, NutritionState>(
  (ref) => NutritionController(ref.read(nutritionServiceProvider)),
);

/// Dietary Wellness state — ported from `stores/nutritionStore.ts`. Not
/// persisted: the backend is the source of truth and is re-fetched whenever the
/// page mounts.
class NutritionState {
  final bool isLoaded;
  final bool isLoading;
  final String? error;

  final NutritionProfile? profile;
  final TodayFoodLog? todayFood;
  final TodayWorkoutLog? todayWorkout;
  final AssessmentResult? assessment;

  final List<CustomFood> customFoods;
  final List<Recipe> recipes;
  final List<Meal> meals;
  final List<String> favoriteFoods;
  final DailyTargets? targets;

  final WeeklyReportData? weeklyReport;
  final bool weeklyReportLoading;

  /// The currently-viewed week's Monday (ISO date); null = current week.
  final String? weekStart;

  const NutritionState({
    this.isLoaded = false,
    this.isLoading = false,
    this.error,
    this.profile,
    this.todayFood,
    this.todayWorkout,
    this.assessment,
    this.customFoods = const [],
    this.recipes = const [],
    this.meals = const [],
    this.favoriteFoods = const [],
    this.targets,
    this.weeklyReport,
    this.weeklyReportLoading = false,
    this.weekStart,
  });

  NutritionState copyWith({
    bool? isLoaded,
    bool? isLoading,
    String? error,
    bool clearError = false,
    NutritionProfile? profile,
    TodayFoodLog? todayFood,
    TodayWorkoutLog? todayWorkout,
    AssessmentResult? assessment,
    bool clearAssessment = false,
    List<CustomFood>? customFoods,
    List<Recipe>? recipes,
    List<Meal>? meals,
    List<String>? favoriteFoods,
    DailyTargets? targets,
    bool setTargets = false,
    WeeklyReportData? weeklyReport,
    bool? weeklyReportLoading,
    String? weekStart,
  }) {
    return NutritionState(
      isLoaded: isLoaded ?? this.isLoaded,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      profile: profile ?? this.profile,
      todayFood: todayFood ?? this.todayFood,
      todayWorkout: todayWorkout ?? this.todayWorkout,
      assessment: clearAssessment ? null : (assessment ?? this.assessment),
      customFoods: customFoods ?? this.customFoods,
      recipes: recipes ?? this.recipes,
      meals: meals ?? this.meals,
      favoriteFoods: favoriteFoods ?? this.favoriteFoods,
      targets: setTargets ? targets : (targets ?? this.targets),
      weeklyReport: weeklyReport ?? this.weeklyReport,
      weeklyReportLoading: weeklyReportLoading ?? this.weeklyReportLoading,
      weekStart: weekStart ?? this.weekStart,
    );
  }
}

/// `shiftWeek` — the Monday of the viewed week, moved by [deltaDays]. Done in
/// UTC calendar arithmetic so a DST change can never slip the date.
String _shiftWeek(String? weekStart, int deltaDays) {
  final DateTime base;
  if (weekStart != null) {
    final p = DateTime.parse(weekStart);
    base = DateTime.utc(p.year, p.month, p.day);
  } else {
    // Normalise "current week" to this Monday before shifting.
    final now = DateTime.now();
    final diffToMonday = now.weekday == DateTime.sunday ? -6 : 1 - now.weekday;
    base = DateTime.utc(now.year, now.month, now.day + diffToMonday);
  }
  final shifted = DateTime.utc(base.year, base.month, base.day + deltaDays);
  return DateFormat('yyyy-MM-dd').format(shifted);
}

class NutritionController extends StateNotifier<NutritionState> {
  NutritionController(this._service) : super(const NutritionState());

  final NutritionService _service;

  // NOTE: never write `state = state.copyWith(x: await call())` — the `state`
  // receiver is read BEFORE the await, so the write-back would clobber anything
  // that changed while the call was in flight (a concurrent weekly-report load,
  // say). Await into a local first, then copy the *current* state.

  /// Fetches everything in parallel. Called once when the page mounts.
  Future<void> load() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final results = await Future.wait<Object?>([
        _service.fetchProfile(),
        _service.fetchTodayFoodLog(),
        _service.fetchTodayWorkoutLog(),
        _service.fetchTargets().then<Object?>((v) => v).catchError((_) => null),
      ]);
      final profile = results[0] as NutritionProfile?;
      state = state.copyWith(
        profile: profile,
        todayFood: results[1] as TodayFoodLog,
        todayWorkout: results[2] as TodayWorkoutLog,
        targets: results[3] as DailyTargets?,
        setTargets: true,
        isLoaded: true,
        isLoading: false,
      );
      // The assessment depends on a saved profile existing upstream — fetched
      // separately so a brand-new user without one yet doesn't fail the load.
      if (profile != null) unawaited(refreshAssessment());
      unawaited(loadExtras());
    } catch (e) {
      state = state.copyWith(error: 'Failed to load nutrition data', isLoading: false);
    }
  }

  Future<void> setDietType(DietType dietType) async {
    final profile = await _service.saveProfile({'diet_type': dietType});
    state = state.copyWith(profile: profile);
  }

  Future<void> addFoodLog(LogFoodInput entry) async {
    await _service.logFood(entry);
    final todayFood = await _service.fetchTodayFoodLog();
    state = state.copyWith(todayFood: todayFood);
  }

  Future<void> removeFoodLog(int logId) async {
    await _service.deleteFoodLogEntry(logId);
    final todayFood = await _service.fetchTodayFoodLog();
    state = state.copyWith(todayFood: todayFood);
  }

  Future<void> addWorkoutLog({required String workoutId, required String inputType, required num inputValue}) async {
    await _service.logWorkout(workoutId: workoutId, inputType: inputType, inputValue: inputValue);
    final todayWorkout = await _service.fetchTodayWorkoutLog();
    state = state.copyWith(todayWorkout: todayWorkout);
  }

  Future<void> addWorkoutSession(List<WorkoutSessionEntryInput> entries) async {
    await _service.logWorkoutSession(entries);
    final todayWorkout = await _service.fetchTodayWorkoutLog();
    state = state.copyWith(todayWorkout: todayWorkout);
  }

  Future<void> removeWorkoutLog(int logId) async {
    await _service.deleteWorkoutLogEntry(logId);
    final todayWorkout = await _service.fetchTodayWorkoutLog();
    state = state.copyWith(todayWorkout: todayWorkout);
  }

  Future<void> refreshAssessment() async {
    try {
      final assessment = await _service.fetchAssessment();
      state = state.copyWith(assessment: assessment);
    } catch (_) {
      // A failed assessment fetch (e.g. the upstream AI is down) must not break
      // the rest of the page — the guidance card simply doesn't show.
      state = state.copyWith(clearAssessment: true);
    }
  }

  Future<void> loadExtras() async {
    try {
      final customFoods = await _service.fetchCustomFoods();
      final recipes = await _service.fetchRecipes();
      final meals = await _service.fetchMeals();
      final favoriteFoods = await _service.fetchFavoriteFoods();
      state = state.copyWith(customFoods: customFoods, recipes: recipes, meals: meals, favoriteFoods: favoriteFoods);
    } catch (_) {
      // Non-critical — logging food and exercise works without these.
    }
  }

  Future<CustomFood> addCustomFood({required String name, required NutrientSet per100g, bool isEstimated = true}) async {
    final created = await _service.createCustomFood(name: name, per100g: per100g, isEstimated: isEstimated);
    state = state.copyWith(customFoods: [...state.customFoods, created]);
    return created;
  }

  Future<void> removeCustomFood(int id) async {
    await _service.deleteCustomFood(id);
    state = state.copyWith(customFoods: state.customFoods.where((f) => f.id != id).toList());
  }

  Future<void> addRecipe({
    required String name,
    required double servings,
    required List<Map<String, dynamic>> ingredients,
  }) async {
    await _service.createRecipe(name: name, servings: servings, ingredients: ingredients);
    final recipes = await _service.fetchRecipes();
    state = state.copyWith(recipes: recipes);
  }

  Future<void> removeRecipe(int id) async {
    await _service.deleteRecipe(id);
    state = state.copyWith(recipes: state.recipes.where((r) => r.id != id).toList());
  }

  Future<void> addMeal({required String name, required List<MealItem> items}) async {
    await _service.createMeal(name: name, items: items);
    final meals = await _service.fetchMeals();
    state = state.copyWith(meals: meals);
  }

  Future<void> removeMeal(int id) async {
    await _service.deleteMeal(id);
    state = state.copyWith(meals: state.meals.where((m) => m.id != id).toList());
  }

  Future<void> toggleFavorite(String foodCode) async {
    final isFav = state.favoriteFoods.contains(foodCode);
    if (isFav) {
      await _service.removeFavoriteFood(foodCode);
      state = state.copyWith(favoriteFoods: state.favoriteFoods.where((f) => f != foodCode).toList());
    } else {
      await _service.addFavoriteFood(foodCode);
      state = state.copyWith(favoriteFoods: [...state.favoriteFoods, foodCode]);
    }
  }

  Future<void> saveTargets(Map<String, dynamic> patch) async {
    final targets = await _service.saveTargets(patch);
    state = state.copyWith(targets: targets);
  }

  Future<void> loadWeeklyReport([String? weekStart]) async {
    state = state.copyWith(weeklyReportLoading: true);
    try {
      final data = await _service.fetchWeeklyReportData(weekStart);
      state = state.copyWith(weeklyReport: data, weekStart: data.weekStart, weeklyReportLoading: false);
    } catch (_) {
      state = state.copyWith(weeklyReportLoading: false);
      rethrow;
    }
  }

  Future<void> goToPreviousWeek() => loadWeeklyReport(_shiftWeek(state.weekStart, -7));

  Future<void> goToNextWeek() => loadWeeklyReport(_shiftWeek(state.weekStart, 7));
}
