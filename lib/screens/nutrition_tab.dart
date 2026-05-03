import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:prega_ai/core/constants/app_colors.dart';
import 'package:prega_ai/core/constants/app_components.dart';
import 'package:prega_ai/core/constants/food_database.dart';
import 'package:prega_ai/models/meal_model.dart';
import 'package:prega_ai/providers/nutrition_provider.dart';
import 'package:prega_ai/providers/auth_provider.dart';
import 'package:prega_ai/core/services/openrouter_service.dart';

class NutritionTab extends StatefulWidget {
  const NutritionTab({super.key});

  @override
  _NutritionTabState createState() => _NutritionTabState();
}

class _NutritionTabState extends State<NutritionTab> {
  final TextEditingController _foodController = TextEditingController();
  int _selectedCategory = 0;
  late List<Meal> _todayMeals;
  bool _isLoadingAi = false;

  final List<String> _categories = [
    'All',
    'Breakfast',
    'Lunch',
    'Dinner',
    'Snacks',
  ];

  @override
  void initState() {
    super.initState();
    _todayMeals = [];
    _loadTodayMeals();
  }

  void _loadTodayMeals() {
    // Load meals from provider if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nutritionProvider = Provider.of<NutritionProvider>(context, listen: false);
      setState(() {
        _todayMeals = nutritionProvider.uiMeals;
      });
    });
  }

  Future<void> _showAddFoodDialog() async {
    final nutritionProvider = Provider.of<NutritionProvider>(context, listen: false);
    String selectedCategory = 'Breakfast';
    double quantity = 100;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              left: 24,
              right: 24,
              top: 24,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Add Food',
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Track your nutrition intake',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 20),
                
                // Category Selector
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Breakfast', 'Lunch', 'Dinner', 'Snacks'].map((cat) {
                      final isSelected = selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            cat,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                              color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black54),
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          backgroundColor: isDark ? Colors.white10 : Colors.grey[100],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onSelected: (_) {
                            setModalState(() => selectedCategory = cat);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Food TypeAhead
                TypeAheadField<Map<String, dynamic>>(
                  builder: (context, controller, focusNode) {
                    return TextField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: InputDecoration(
                        hintText: 'Search food (e.g., oatmeal, chicken)...',
                        hintStyle: GoogleFonts.inter(
                          color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black38,
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(Icons.search, color: AppColors.primary.withValues(alpha: 0.7)),
                        filled: true,
                        fillColor: isDark ? Colors.white10 : Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.primary, width: 2),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                      style: GoogleFonts.inter(fontSize: 14),
                    );
                  },
                  suggestionsCallback: (pattern) {
                    if (pattern.length < 2) return [];
                    return PregnancyFoodDB.searchFood(pattern);
                  },
                  itemBuilder: (context, suggestion) {
                    return ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            suggestion['emoji'] as String,
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      ),
                      title: Text(
                        suggestion['name'] as String,
                        style: GoogleFonts.inter(fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        '${suggestion['serving']} - ${suggestion['calories']} cal',
                        style: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
                      ),
                      trailing: Text(
                        '${suggestion['protein']}g protein',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primary,
                        ),
                      ),
                    );
                  },
                  onSelected: (suggestion) {
                    _foodController.text = suggestion['name'] as String;
                  },
                ),
                const SizedBox(height: 16),
                
                // Quantity Slider
                Row(
                  children: [
                    Text(
                      'Quantity: ${quantity.toInt()}g',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w500),
                    ),
                    Expanded(
                      child: Slider(
                        value: quantity,
                        min: 10,
                        max: 500,
                        divisions: 49,
                        activeColor: AppColors.primary,
                        onChanged: (value) {
                          setModalState(() => quantity = value);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                
                // Add Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (_foodController.text.isNotEmpty) {
                        _addMeal(
                          name: _foodController.text,
                          category: selectedCategory,
                          quantity: quantity,
                        );
                        _foodController.clear();
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 2,
                    ),
                    child: Text(
                      'Add to Log',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  void _addMeal({
    required String name,
    required String category,
    required double quantity,
  }) {
    HapticFeedback.lightImpact();
    
    // Calculate approximate nutrition based on food database lookup
    final searchResults = PregnancyFoodDB.searchFood(name);
    final foodData = searchResults.isNotEmpty ? searchResults.first : null;
    
    final double multiplier = quantity / 100;
    final double calories = (foodData?['calories'] as int? ?? 100) * multiplier;
    final double protein = (foodData?['protein'] as int? ?? 5) * multiplier;
    final double carbs = (foodData?['carbs'] as int? ?? 15) * multiplier;
    final double fat = (foodData?['fat'] as int? ?? 4) * multiplier;
    final String emoji = foodData?['emoji'] as String? ?? '🍽️';

    final meal = Meal(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      category: category,
      emoji: emoji,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: (foodData?['fiber'] as int? ?? 2) * multiplier,
      iron: (foodData?['iron'] as int? ?? 1) * multiplier,
      calcium: (foodData?['calcium'] as int? ?? 20) * multiplier,
      timestamp: DateTime.now(),
    );

    setState(() {
      _todayMeals.add(meal);
    });

    final nutritionProvider = Provider.of<NutritionProvider>(context, listen: false);
    nutritionProvider.addMeal(meal);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added $name (${calories.toInt()} cal)',
          style: GoogleFonts.inter(),
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _deleteMeal(int index) {
    HapticFeedback.mediumImpact();
    setState(() {
      _todayMeals.removeAt(index);
    });
    
    final nutritionProvider = Provider.of<NutritionProvider>(context, listen: false);
    nutritionProvider.loadTodayMeals(); // Refresh from provider
  }

  Future<void> _getAiSuggestion() async {
    setState(() => _isLoadingAi = true);
    
    final openRouter = OpenRouterService();
    
    final remaining = 2200 - _todayCalories;
    final prompt = """
    User is pregnant. Today so far: ${_todayCalories.toInt()} cal, ${_todayProtein.toInt()}g protein.
    Remaining: ~${remaining.toInt()} cal.
    Suggest one healthy, quick meal (under 15 min prep) that fits remaining calories and boosts protein. Include emoji.
    """;

    try {
      final response = await openRouter.sendMessage(message: prompt);
      if (mounted) {
        _showAiSuggestion(response);
      }
    } catch (e) {
      if (mounted) {
        _showAiSuggestion("🥗 Try a quinoa bowl with grilled chicken, avocado, and mixed greens — about 450 cal with 30g protein!");
      }
    } finally {
      if (mounted) setState(() => _isLoadingAi = false);
    }
  }

  void _showAiSuggestion(String suggestion) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lightbulb, color: AppColors.accent, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              'AI Suggestion',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              suggestion,
              style: GoogleFonts.inter(
                fontSize: 15,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'Got it!',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double get _todayCalories => _todayMeals.fold(0, (sum, m) => sum + m.calories);
  double get _todayProtein => _todayMeals.fold(0, (sum, m) => sum + m.protein);
  double get _todayCarbs => _todayMeals.fold(0, (sum, m) => sum + m.carbs);
  double get _todayFat => _todayMeals.fold(0, (sum, m) => sum + m.fat);

  List<Meal> get _filteredMeals {
    if (_selectedCategory == 0) return _todayMeals;
    return _todayMeals.where((m) => m.category == _categories[_selectedCategory]).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nutritionProvider = Provider.of<NutritionProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    
    // Sync with provider
    if (_todayMeals.isEmpty && nutritionProvider.uiMeals.isNotEmpty) {
      _todayMeals = nutritionProvider.uiMeals;
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1F23) : const Color(0xFFFFF8F5),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Nutrition',
                          style: GoogleFonts.poppins(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF1A1A3E),
                          ),
                        ),
                        GestureDetector(
                          onTap: _isLoadingAi ? null : _getAiSuggestion,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFF8A7A), Color(0xFFFF6B6B)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFF8A7A).withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isLoadingAi)
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                else
                                  const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  'AI Suggest',
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      DateFormat('EEEE, MMM d').format(DateTime.now()),
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Calorie Ring
            SliverToBoxAdapter(
              child: Center(
                child: _buildCalorieRing(isDark),
              ).animate().fadeIn(duration: 400.ms).scale(delay: 100.ms),
            ),

            // Macros
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    _buildMacroCard('Protein', _todayProtein, 80, Colors.teal, isDark),
                    const SizedBox(width: 12),
                    _buildMacroCard('Carbs', _todayCarbs, 275, Colors.orange, isDark),
                    const SizedBox(width: 12),
                    _buildMacroCard('Fat', _todayFat, 70, Colors.purple, isDark),
                  ],
                ),
              ).animate().fadeIn(delay: 200.ms),
            ),

            // Category Filter
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_categories.length, (index) {
                      final isSelected = _selectedCategory == index;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            _categories[index],
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                              color: isSelected 
                                  ? Colors.white 
                                  : (isDark ? Colors.white70 : Colors.black54),
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          backgroundColor: isDark ? Colors.white10 : Colors.grey[100],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onSelected: (_) {
                            setState(() => _selectedCategory = index);
                          },
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // Meals List Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Today\'s Meals',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _showAddFoodDialog,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(
                        'Add Food',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 8)),

            // Meals List
            _filteredMeals.isEmpty
                ? SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40.0),
                        child: Column(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.restaurant_menu,
                                size: 36,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No meals logged yet',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: isDark ? Colors.white60 : Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap "Add Food" to start tracking your nutrition',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black38,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final meal = _filteredMeals[index];
                        return _buildMealCard(meal, index, isDark)
                            .animate()
                            .fadeIn(delay: Duration(milliseconds: index * 50))
                            .slideX(begin: 0.1, end: 0);
                      },
                      childCount: _filteredMeals.length,
                    ),
                  ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }

  Widget _buildCalorieRing(bool isDark) {
    final total = 2200;
    final consumed = _todayCalories;
    final remaining = total - consumed;
    final progress = (consumed / total).clamp(0.0, 1.0);

    return Container(
      width: 200,
      height: 200,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 180,
            height: 180,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 12,
              backgroundColor: isDark ? Colors.white10 : Colors.grey[200],
              valueColor: AlwaysStoppedAnimation(
                progress > 1.0 ? AppColors.error : AppColors.primary,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                consumed.toInt().toString(),
                style: GoogleFonts.poppins(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF1A1A3E),
                ),
              ),
              Text(
                '/ $total kcal',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: isDark ? Colors.white60 : Colors.black54,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${remaining.toInt()} left',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: remaining < 0 ? AppColors.error : AppColors.success,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMacroCard(String label, double value, double target, Color color, bool isDark) {
    final progress = (value / target).clamp(0.0, 1.0);
    
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
          ),
        ),
        child: Column(
          children: [
            Text(
              '${value.toInt()}g',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: color.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation(color),
                minHeight: 4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${target.toInt()}g goal',
              style: GoogleFonts.inter(
                fontSize: 10,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMealCard(Meal meal, int index, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                meal.emoji,
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meal.name,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${meal.category}  ${meal.calories.toInt()} cal',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${meal.protein.toInt()}g P',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${meal.carbs.toInt()}g C',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black38,
              size: 20,
            ),
            onPressed: () => _deleteMeal(index),
          ),
        ],
      ),
    );
  }
}
