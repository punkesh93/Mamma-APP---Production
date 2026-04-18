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
