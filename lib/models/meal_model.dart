class LoggedMeal {
  final String id;
  final String name;
  final DateTime timestamp;
  final int calories;
  final int protein;
  final int carbs;
  final int fat;
  final int iron;
  final int calcium;

  LoggedMeal({
    required this.id,
    required this.name,
    required this.timestamp,
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.iron = 0,
    this.calcium = 0,
  });

  factory LoggedMeal.fromJson(Map<String, dynamic> json) {
    return LoggedMeal(
      id: json['id'] ?? '',
      name: json['name'] ?? json['mealText'] ?? '',
      timestamp: json['timestamp'] != null 
          ? (json['timestamp'] is String 
              ? DateTime.parse(json['timestamp']) 
              : (json['timestamp'] as dynamic).toDate())
          : DateTime.now(),
      calories: json['calories'] ?? 0,
      protein: json['protein'] ?? 0,
      carbs: json['carbs'] ?? 0,
      fat: json['fats'] ?? json['fat'] ?? 0,
      iron: json['iron'] ?? 0,
      calcium: json['calcium'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'mealText': name,
      'timestamp': timestamp.toIso8601String(),
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fats': fat,
      'iron': iron,
      'calcium': calcium,
    };
  }
}

/// Enhanced meal model for local UI tracking with category, emoji, and double-precision nutrients
class Meal {
  final String id;
  final String name;
  final String category;
  final String emoji;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double iron;
  final double calcium;
  final DateTime timestamp;

  Meal({
    required this.id,
    required this.name,
    required this.category,
    this.emoji = '🍽️',
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.fiber = 0,
    this.iron = 0,
    this.calcium = 0,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'emoji': emoji,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'fiber': fiber,
      'iron': iron,
      'calcium': calcium,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory Meal.fromJson(Map<String, dynamic> json) {
    return Meal(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      category: json['category'] ?? 'Other',
      emoji: json['emoji'] ?? '🍽️',
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0,
      fiber: (json['fiber'] as num?)?.toDouble() ?? 0,
      iron: (json['iron'] as num?)?.toDouble() ?? 0,
      calcium: (json['calcium'] as num?)?.toDouble() ?? 0,
      timestamp: json['timestamp'] != null
          ? (json['timestamp'] is String
              ? DateTime.parse(json['timestamp'])
              : DateTime.now())
          : DateTime.now(),
    );
  }
}
