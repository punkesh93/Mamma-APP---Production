import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/meal_model.dart';
import '../models/user_model.dart';
import '../core/services/firestore_service.dart';
import '../core/services/analytics_service.dart';

class NutritionProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  
  List<LoggedMeal> _todayMeals = [];
  List<LoggedMeal> get todayMeals => _todayMeals;

  List<Meal> _uiMeals = [];
  List<Meal> get uiMeals => _uiMeals;

  DailyGoals _todayTotal = DailyGoals(calories: 0, protein: 0, carbs: 0, fat: 0, water: 0, walking: 0, iron: 0, calcium: 0);
  DailyGoals get todayTotal => _todayTotal;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  NutritionProvider() {
    _loadFromCache();
  }

  Future<void> _loadFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('today_meals_cache');
    if (cachedData != null) {
      final List<dynamic> decoded = jsonDecode(cachedData);
      _todayMeals = decoded.map((m) => LoggedMeal.fromJson(m)).toList();
      _calculateTotals();
      notifyListeners();
    }
  }

  Future<void> _saveToCache() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_todayMeals.map((m) => m.toJson()).toList());
    await prefs.setString('today_meals_cache', encoded);
  }

  void _calculateTotals() {
    int kcal = 0, p = 0, c = 0, f = 0, iron = 0, calc = 0;
    for (var meal in _todayMeals) {
      kcal += meal.calories;
      p += meal.protein;
      c += meal.carbs;
      f += meal.fat;
      iron += meal.iron;
      calc += meal.calcium;
    }
    _todayTotal = DailyGoals(
      calories: kcal,
      protein: p,
      carbs: c,
      fat: f,
      water: 0, // Water is handled separately by direct user interaction
      walking: 0,
      iron: iron,
      calcium: calc,
    );
  }

  Future<void> fetchTodayMeals(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('meals')
          .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
          .get();

      _todayMeals = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return LoggedMeal.fromJson(data);
      }).toList();

      _calculateTotals();
      _saveToCache();
    } catch (e) {
      debugPrint("Error fetching meals: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void addMeal(Meal meal) {
    _uiMeals.add(meal);
    notifyListeners();
  }

  void loadTodayMeals() {
    notifyListeners();
  }

  Future<void> logMeal(String userId, LoggedMeal meal) async {
    // Add locally immediately for snappy UI
    _todayMeals.insert(0, meal);
    _calculateTotals();
    _saveToCache();
    notifyListeners();

    try {
      // Sync to Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('meals')
          .add(meal.toJson());

      // Check if this is dinner and update SharedPreferences for background tasks
      final prefs = await SharedPreferences.getInstance();
      if (meal.name.toLowerCase().contains('dinner') || meal.timestamp.hour >= 17) {
        await prefs.setBool('dinnerLoggedToday', true);
      }
          
      // Update UserModel achievements in Firestore
      await _firestoreService.updateNutritionAchievement(userId, _todayTotal);
      
      // Update Daily Stats for Insights
      await _firestoreService.updateDailyStats(userId, nutrition: {
        'calories': _todayTotal.calories,
        'protein': _todayTotal.protein,
        'carbs': _todayTotal.carbs,
        'fat': _todayTotal.fat,
        'iron': _todayTotal.iron ?? 0,
        'calcium': _todayTotal.calcium ?? 0,
      });
    } catch (e) {
      debugPrint("Error logging meal: $e");
    } finally {
      // Analytics
      AnalyticsService.instance.trackFeatureUsage(userId, 'meal_log');
    }
  }
}
