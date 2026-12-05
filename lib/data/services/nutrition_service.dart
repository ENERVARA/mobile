import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../models/nutrition.dart';

/// Typed HTTP client for `/api/v1/nutrition/*`. Ported from
/// `services/nutritionService.ts`.
///
/// This Express backend proxies the separately-deployed nutritional-intelligence
/// service, which resolves the patient from the caller's session server-side —
/// nothing here ever carries a user id.
class NutritionService {
  const NutritionService();

  static const _base = '/v1/nutrition';

  Map<String, dynamic> _map(dynamic data) => Map<String, dynamic>.from(data as Map);

  List<Map<String, dynamic>> _list(dynamic data) =>
      data is List ? data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [];

  // ── Profile ──
  Future<NutritionProfile?> fetchProfile() async {
    final res = await dio.get('$_base/profile');
    final p = _map(res.data)['profile'];
    return p is Map ? NutritionProfile.fromJson(Map<String, dynamic>.from(p)) : null;
  }

  Future<NutritionProfile> saveProfile(Map<String, dynamic> patch) async {
    final res = await dio.put('$_base/profile', data: patch);
    return NutritionProfile.fromJson(_map(res.data));
  }

  // ── Catalogue / search ──
  Future<List<FoodItem>> fetchFoods([DietType? dietType]) async {
    final res = await dio.get('$_base/foods', queryParameters: {if (dietType != null) 'diet_type': dietType});
    return _list(res.data).map(FoodItem.fromJson).toList();
  }

  Future<List<WorkoutItem>> fetchWorkouts() async {
    final res = await dio.get('$_base/workouts');
    return _list(res.data).map(WorkoutItem.fromJson).toList();
  }

  Future<List<FoodItem>> searchFoods(String q, [DietType? dietType]) async {
    if (q.trim().isEmpty) return const [];
    final res = await dio.get(
      '$_base/foods/search',
      queryParameters: {'q': q, if (dietType != null) 'diet_type': dietType},
    );
    return _list(res.data).map(FoodItem.fromJson).toList();
  }

  /// The foods the patient logged most recently, for one-tap re-logging.
  Future<List<({String foodId, String foodName, String quantityType, String quantityValue})>> fetchRecentFoods() async {
    final res = await dio.get('$_base/foods/recent');
    return _list(res.data)
        .map((d) => (
              foodId: (d['food_id'] ?? '').toString(),
              foodName: (d['food_name'] ?? '').toString(),
              quantityType: (d['quantity_type'] ?? '').toString(),
              quantityValue: (d['quantity_value'] ?? '').toString(),
            ))
        .toList();
  }

  Future<List<WorkoutItem>> searchExercises(String q, [String? category]) async {
    if (q.trim().isEmpty) return const [];
    final res = await dio.get(
      '$_base/exercises/search',
      queryParameters: {'q': q, if (category != null) 'category': category},
    );
    return _list(res.data).map(WorkoutItem.fromJson).toList();
  }

  // ── Food log ──
  Future<FoodLogEntry> logFood(LogFoodInput entry) async {
    final res = await dio.post('$_base/food-log', data: entry.toJson());
    return FoodLogEntry.fromJson(_map(res.data));
  }

  Future<TodayFoodLog> fetchTodayFoodLog() async {
    final res = await dio.get('$_base/food-log/today');
    return TodayFoodLog.fromJson(_map(res.data));
  }

  Future<void> deleteFoodLogEntry(int logId) async {
    await dio.delete('$_base/food-log/$logId');
  }

  // ── Custom foods / recipes / meals / favourites ──
  Future<CustomFood> createCustomFood({required String name, required NutrientSet per100g, bool isEstimated = true}) async {
    final res = await dio.post(
      '$_base/custom-foods',
      data: {'name': name, 'per_100g': per100g.toJson(), 'is_estimated': isEstimated},
    );
    return CustomFood.fromJson(_map(res.data));
  }

  Future<List<CustomFood>> fetchCustomFoods() async {
    final res = await dio.get('$_base/custom-foods');
    return _list(res.data).map(CustomFood.fromJson).toList();
  }

  Future<void> deleteCustomFood(int id) async {
    await dio.delete('$_base/custom-foods/$id');
  }

  Future<void> createRecipe({
    required String name,
    required double servings,
    required List<Map<String, dynamic>> ingredients,
  }) async {
    await dio.post('$_base/recipes', data: {'name': name, 'servings': servings, 'ingredients': ingredients});
  }

  Future<List<Recipe>> fetchRecipes() async {
    final res = await dio.get('$_base/recipes');
    return _list(res.data).map(Recipe.fromJson).toList();
  }

  Future<void> deleteRecipe(int id) async {
    await dio.delete('$_base/recipes/$id');
  }

  Future<void> createMeal({required String name, required List<MealItem> items}) async {
    await dio.post('$_base/meals', data: {'name': name, 'items': items.map((i) => i.toJson()).toList()});
  }

  Future<List<Meal>> fetchMeals() async {
    final res = await dio.get('$_base/meals');
    return _list(res.data).map(Meal.fromJson).toList();
  }

  Future<void> deleteMeal(int id) async {
    await dio.delete('$_base/meals/$id');
  }

  Future<void> addFavoriteFood(String foodCode) async {
    await dio.post('$_base/favorites', data: {'food_code': foodCode});
  }

  Future<List<String>> fetchFavoriteFoods() async {
    final res = await dio.get('$_base/favorites');
    return _list(res.data).map((d) => (d['food_code'] ?? '').toString()).toList();
  }

  Future<void> removeFavoriteFood(String foodCode) async {
    await dio.delete('$_base/favorites/${Uri.encodeComponent(foodCode)}');
  }

  // ── Targets ──
  Future<DailyTargets> fetchTargets() async {
    final res = await dio.get('$_base/targets');
    return DailyTargets.fromJson(_map(res.data));
  }

  Future<DailyTargets> saveTargets(Map<String, dynamic> patch) async {
    final res = await dio.put('$_base/targets', data: patch);
    return DailyTargets.fromJson(_map(res.data));
  }

  // ── Workout log ──
  Future<WorkoutLogEntry> logWorkout({
    required String workoutId,
    required String inputType,
    required num inputValue,
  }) async {
    final res = await dio.post(
      '$_base/workout-log',
      data: {'workout_id': workoutId, 'input_type': inputType, 'input_value': inputValue},
    );
    return WorkoutLogEntry.fromJson(_map(res.data));
  }

  Future<void> logWorkoutSession(List<WorkoutSessionEntryInput> entries) async {
    await dio.post('$_base/workout-log/session', data: {'entries': entries.map((e) => e.toJson()).toList()});
  }

  Future<TodayWorkoutLog> fetchTodayWorkoutLog() async {
    final res = await dio.get('$_base/workout-log/today');
    return TodayWorkoutLog.fromJson(_map(res.data));
  }

  Future<void> deleteWorkoutLogEntry(int logId) async {
    await dio.delete('$_base/workout-log/$logId');
  }

  // ── Assessment + weekly report ──
  Future<AssessmentResult> fetchAssessment() async {
    final res = await dio.get('$_base/assessment');
    return AssessmentResult.fromJson(_map(res.data));
  }

  /// The PDF route is JWT-protected, so it is fetched as bytes through the
  /// authenticated client rather than opened as a bare link.
  Future<Uint8List> fetchWeeklyReportBytes() async {
    final res = await dio.get<List<int>>(
      '$_base/report/weekly',
      options: Options(responseType: ResponseType.bytes, receiveTimeout: const Duration(seconds: 60)),
    );
    return Uint8List.fromList(res.data ?? const []);
  }

  Future<WeeklyReportData> fetchWeeklyReportData([String? weekStart]) async {
    final res = await dio.get(
      '$_base/report/weekly/data',
      queryParameters: {if (weekStart != null) 'week_start': weekStart},
    );
    return WeeklyReportData.fromJson(_map(res.data));
  }
}
