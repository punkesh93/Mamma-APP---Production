import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:prega_ai/core/constants/app_colors.dart';
import 'package:prega_ai/providers/nutrition_provider.dart';

class WellnessTab extends StatefulWidget {
  const WellnessTab({super.key});

  @override
  _WellnessTabState createState() => _WellnessTabState();
}

class _WellnessTabState extends State<WellnessTab> {
  double _waterIntake = 0;
  static const double _waterGoal = 2.5;
  bool _sleepLogged = false;
  int _sleepHours = 7;
  bool _exerciseDone = false;
  int _exerciseMinutes = 0;
  bool _meditationDone = false;
  bool _vitaminTaken = false;
  String _mood = '😊';
  String _journalEntry = '';
  final TextEditingController _journalController = TextEditingController();

  final List<String> _moods = ['😢', '😟', '😐', '😊', '😄', '🥰'];

  @override
  void initState() {
    super.initState();
    _loadWellnessData();
  }

  Future<void> _loadWellnessData() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    
    setState(() {
      _waterIntake = prefs.getDouble('water_$today') ?? 0;
      _sleepLogged = prefs.getBool('sleep_$today') ?? false;
      _sleepHours = prefs.getInt('sleep_hours_$today') ?? 7;
      _exerciseDone = prefs.getBool('exercise_$today') ?? false;
      _exerciseMinutes = prefs.getInt('exercise_min_$today') ?? 0;
      _meditationDone = prefs.getBool('meditation_$today') ?? false;
      _vitaminTaken = prefs.getBool('vitamin_$today') ?? false;
      _mood = prefs.getString('mood_$today') ?? '😊';
      _journalEntry = prefs.getString('journal_$today') ?? '';
      _journalController.text = _journalEntry;
    });
  }

  Future<void> _saveWellnessData() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    
    await prefs.setDouble('water_$today', _waterIntake);
    await prefs.setBool('sleep_$today', _sleepLogged);
    await prefs.setInt('sleep_hours_$today', _sleepHours);
    await prefs.setBool('exercise_$today', _exerciseDone);
    await prefs.setInt('exercise_min_$today', _exerciseMinutes);
    await prefs.setBool('meditation_$today', _meditationDone);
    await prefs.setBool('vitamin_$today', _vitaminTaken);
    await prefs.setString('mood_$today', _mood);
    await prefs.setString('journal_$today', _journalController.text);
  }

  void _addWater() {
    HapticFeedback.lightImpact();
    setState(() => _waterIntake = (_waterIntake + 0.25).clamp(0, 5));
    _saveWellnessData();
  }

  void _removeWater() {
    HapticFeedback.lightImpact();
    setState(() => _waterIntake = (_waterIntake - 0.25).clamp(0, 5));
    _saveWellnessData();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final waterProgress = (_waterIntake / _waterGoal).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1F23) : const Color(0xFFFFF8F5),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'Wellness',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF1A1A3E),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Track your daily self-care',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: isDark ? Colors.white60 : Colors.black54,
                ),
              ),
              const SizedBox(height: 24),

              // Water Tracker
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF4FC3F7).withValues(alpha: isDark ? 0.3 : 0.15),
                      const Color(0xFF29B6F6).withValues(alpha: isDark ? 0.2 : 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: const Color(0xFF4FC3F7).withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hydration',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_waterIntake.toStringAsFixed(2)} / $_waterGoal L',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: isDark ? Colors.white70 : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline, color: Color(0xFF4FC3F7)),
                              onPressed: _waterIntake > 0 ? _removeWater : null,
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle, color: Color(0xFF4FC3F7)),
                              onPressed: _addWater,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: LinearProgressIndicator(
                        value: waterProgress,
                        minHeight: 12,
                        backgroundColor: isDark ? Colors.white10 : Colors.white,
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF4FC3F7)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '💧 ${(waterProgress * 100).toInt()}%',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: const Color(0xFF4FC3F7),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          'Goal: $_waterGoal L',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black38,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.2, end: 0),

              const SizedBox(height: 20),

              // Mood Tracker
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How are you feeling?',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: _moods.map((m) {
                        final isSelected = _mood == m;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() => _mood = m);
                            _saveWellnessData();
                          },
                          child: AnimatedScale(
                            scale: isSelected ? 1.2 : 1.0,
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              m,
                              style: const TextStyle(fontSize: 32),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 100.ms),

              const SizedBox(height: 20),

              // Daily Checklist
              Text(
                'Daily Checklist',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              
              _buildChecklistItem(
                icon: Icons.bedtime,
                label: 'Sleep',
                subtitle: '$_sleepHours hours',
                isChecked: _sleepLogged,
                onToggle: () {
                  setState(() => _sleepLogged = !_sleepLogged);
                  _saveWellnessData();
                },
                onTap: () => _showSleepDialog(),
                isDark: isDark,
              ),
              
              const SizedBox(height: 12),
              
              _buildChecklistItem(
                icon: Icons.fitness_center,
                label: 'Exercise',
                subtitle: _exerciseDone ? '$_exerciseMinutes min' : 'Not done',
                isChecked: _exerciseDone,
                onToggle: () {
                  setState(() => _exerciseDone = !_exerciseDone);
                  _saveWellnessData();
                },
                onTap: () => _showExerciseDialog(),
                isDark: isDark,
              ),
              
              const SizedBox(height: 12),
              
              _buildChecklistItem(
                icon: Icons.self_improvement,
                label: 'Meditation',
                subtitle: _meditationDone ? 'Done' : 'Not done',
                isChecked: _meditationDone,
                onToggle: () {
                  setState(() => _meditationDone = !_meditationDone);
                  _saveWellnessData();
                },
                onTap: () {
                  setState(() => _meditationDone = !_meditationDone);
                  _saveWellnessData();
                },
                isDark: isDark,
              ),
              
              const SizedBox(height: 12),
              
              _buildChecklistItem(
                icon: Icons.medication,
                label: 'Prenatal Vitamins',
                subtitle: _vitaminTaken ? 'Taken' : 'Not taken',
                isChecked: _vitaminTaken,
                onToggle: () {
                  setState(() => _vitaminTaken = !_vitaminTaken);
                  _saveWellnessData();
                },
                onTap: () {
                  setState(() => _vitaminTaken = !_vitaminTaken);
                  _saveWellnessData();
                },
                isDark: isDark,
              ),

              const SizedBox(height: 24),

              // Journal
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.edit_note, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          'Daily Journal',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _journalController,
                      maxLines: 4,
                      onChanged: (v) => _saveWellnessData(),
                      decoration: InputDecoration(
                        hintText: 'Write about your day, feelings, or anything on your mind...',
                        hintStyle: GoogleFonts.inter(
                          fontSize: 14,
                          color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black38,
                        ),
                        filled: true,
                        fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.all(16),
                      ),
                      style: GoogleFonts.inter(fontSize: 14),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 200.ms),

              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChecklistItem({
    required IconData icon,
    required String label,
    required String subtitle,
    required bool isChecked,
    required VoidCallback onToggle,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isChecked
                ? AppColors.primary.withValues(alpha: 0.3)
                : (isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isChecked
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : (isDark ? Colors.white10 : Colors.grey[100]),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: isChecked ? AppColors.primary : Colors.grey,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: isChecked ? AppColors.primary : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: onToggle,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isChecked ? AppColors.primary : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isChecked ? AppColors.primary : Colors.grey,
                    width: 2,
                  ),
                ),
                child: isChecked
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSleepDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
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
                  Text(
                    'Sleep Duration',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: _sleepHours > 1
                            ? () => setModalState(() => _sleepHours--)
                            : null,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$_sleepHours hrs',
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: _sleepHours < 14
                            ? () => setModalState(() => _sleepHours++)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _sleepLogged = true;
                        });
                        _saveWellnessData();
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'Save',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showExerciseDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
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
                  Text(
                    'Exercise Duration',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: _exerciseMinutes > 0
                            ? () => setModalState(() => _exerciseMinutes -= 5)
                            : null,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$_exerciseMinutes min',
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: _exerciseMinutes < 120
                            ? () => setModalState(() => _exerciseMinutes += 5)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _exerciseDone = _exerciseMinutes > 0;
                        });
                        _saveWellnessData();
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'Save',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
