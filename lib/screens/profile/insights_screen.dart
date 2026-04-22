import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/openrouter_service.dart';
import '../../providers/auth_provider.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final OpenRouterService _openRouterService = OpenRouterService();
  
  bool _isLoading = true;
  List<Map<String, dynamic>> _stats = [];
  String _aiSummary = "Generating your weekly report... 🌸";
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = context.read<AuthProvider>().userData;
    if (user == null) return;

    try {
      final stats = await _firestoreService.getWeeklyStats(user.uid);
      setState(() {
        _stats = stats;
        _isLoading = false;
      });

      if (stats.isNotEmpty) {
        final summary = await _openRouterService.getInsightsSummary(statsPayload: stats.toString());
        setState(() => _aiSummary = summary);
      } else {
        setState(() => _aiSummary = "Start logging your daily water, meals, and kicks to see your baby's growth insights here! 💕");
      }
    } catch (e) {
      debugPrint("Error loading insights: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = context.watch<AuthProvider>().userData;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.background,
      appBar: AppBar(
        title: Text('Health Insights', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: isDark ? Colors.white : AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: AppColors.teal))
        : RefreshIndicator(
            onRefresh: _loadData,
            color: AppColors.teal,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildAiSummaryCard(isDark),
                const SizedBox(height: 24),
                
                Text('Weekly Performance', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                
                _buildStreakCard(user?.streakDays ?? 0, isDark),
                const SizedBox(height: 16),
                
                _buildKpiCard(
                  title: 'Water Intake',
                  value: _calculateWeeklyAvg('water').toStringAsFixed(1),
                  unit: 'glasses/day',
                  lastWeekValue: _calculateLastWeekAvg('water'),
                  data: _getChartData('water'),
                  isDark: isDark,
                ),
                const SizedBox(height: 16),
                
                _buildKpiCard(
                  title: 'Nutrition Score',
                  value: _calculateNutritionCompleteness().toStringAsFixed(0),
                  unit: '% hit',
                  lastWeekValue: _calculateLastWeekNutrition(),
                  data: _getChartData('protein'), // Protein as proxy for nutrition trend
                  isDark: isDark,
                ),
                const SizedBox(height: 16),
                
                _buildKpiCard(
                  title: 'AI Engagement',
                  value: _calculateWeeklyTotal('ai_questions').toString(),
                  unit: 'questions asked',
                  lastWeekValue: _calculateLastWeekTotal('ai_questions').toDouble(),
                  data: _getChartData('ai_questions'),
                  isDark: isDark,
                ),
                const SizedBox(height: 16),
                
                _buildKpiCard(
                  title: 'Baby Kicks',
                  value: _calculateWeeklyTotal('kicks').toString(),
                  unit: 'logged this week',
                  lastWeekValue: _calculateLastWeekTotal('kicks').toDouble(),
                  data: _getChartData('kicks'),
                  isDark: isDark,
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
    );
  }

  Widget _buildAiSummaryCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.teal.withValues(alpha: 0.8), AppColors.teal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: AppColors.teal.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.sparkles, color: Colors.white, size: 24),
              const SizedBox(width: 12),
              Text('Smart Insights', style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _aiSummary,
            style: GoogleFonts.plusJakartaSans(color: Colors.white.withValues(alpha: 0.9), fontSize: 14, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(int streak, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [AppColors.cardShadow],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: const Icon(Icons.local_fire_department, color: Colors.orange, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Logging Streak', style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary, fontSize: 13)),
                Text('$streak Days in a row!', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18)),
              ],
            ),
          ),
          Text(streak > 0 ? 'KEEP IT UP! 💪' : 'START TODAY 🌸', style: GoogleFonts.plusJakartaSans(color: AppColors.teal, fontWeight: FontWeight.bold, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String unit,
    required double lastWeekValue,
    required List<FlSpot> data,
    required bool isDark,
  }) {
    final double currentValue = double.tryParse(value) ?? 0;
    final double diff = currentValue - lastWeekValue;
    final bool isUp = diff >= 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [AppColors.cardShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (isUp ? Colors.green : Colors.red).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(isUp ? Icons.arrow_upward : Icons.arrow_downward, color: isUp ? Colors.green : Colors.red, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      '${diff.abs().toStringAsFixed(1)} $unit',
                      style: GoogleFonts.plusJakartaSans(color: isUp ? Colors.green : Colors.red, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Text(unit, style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 100,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: 6,
                minY: 0,
                gridData: FlGridData(show: false),
                titlesData: FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: data.isEmpty ? [const FlSpot(0, 0), const FlSpot(6, 0)] : data,
                    isCurved: true,
                    color: AppColors.teal,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.teal.withValues(alpha: 0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helper Logic ──────────────────────────────────────────────────────────

  double _calculateWeeklyAvg(String key) {
    if (_stats.isEmpty) return 0;
    final currentWeek = _stats.take(7);
    if (currentWeek.isEmpty) return 0;
    final sum = currentWeek.fold(0.0, (prev, element) => prev + (element[key] ?? 0));
    return sum / currentWeek.length;
  }

  double _calculateLastWeekAvg(String key) {
    if (_stats.length < 8) return 0;
    final lastWeek = _stats.skip(7).take(7);
    if (lastWeek.isEmpty) return 0;
    final sum = lastWeek.fold(0.0, (prev, element) => prev + (element[key] ?? 0));
    return sum / lastWeek.length;
  }

  int _calculateWeeklyTotal(String key) {
    return _stats.take(7).fold(0, (prev, element) => prev + ((element[key] ?? 0) as int));
  }

  int _calculateLastWeekTotal(String key) {
    if (_stats.length < 8) return 0;
    return _stats.skip(7).take(7).fold(0, (prev, element) => prev + ((element[key] ?? 0) as int));
  }

  double _calculateNutritionCompleteness() {
    // Simplified score: avg % hit of protein goal (fixed 75g for now)
    final proteinAvg = _calculateWeeklyAvg('protein');
    return (proteinAvg / 75 * 100).clamp(0, 100);
  }

  double _calculateLastWeekNutrition() {
    final proteinAvg = _calculateLastWeekAvg('protein');
    return (proteinAvg / 75 * 100).clamp(0, 100);
  }

  List<FlSpot> _getChartData(String key) {
    if (_stats.isEmpty) return [];
    final currentWeek = _stats.take(7).toList().reversed.toList();
    return List.generate(currentWeek.length, (i) {
      return FlSpot(i.toDouble(), (currentWeek[i][key] ?? 0).toDouble());
    });
  }
}
