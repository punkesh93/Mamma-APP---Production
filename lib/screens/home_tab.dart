import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:lottie/lottie.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:mammabuddy/providers/auth_provider.dart';
import 'package:mammabuddy/core/services/openrouter_service.dart';
import 'package:mammabuddy/core/services/firestore_service.dart';
import 'package:mammabuddy/models/user_model.dart';
import 'package:mammabuddy/core/constants/app_colors.dart';
import 'package:mammabuddy/core/constants/app_theme.dart';
import 'package:mammabuddy/core/constants/app_components.dart';

// ── Design tokens matching the app theme (Legacy mapped to new palette) ───────
const _rose = AppColors.primary;
const _sky = AppColors.primaryDark;
const _sage = AppColors.success;
const _lavender = AppColors.warning;
const _mauve = AppColors.textSecondary;
const _cream = AppColors.background;


// ── Home Tab ─────────────────────────────────────────────────────────────────
class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with SingleTickerProviderStateMixin {
  bool _isLoggingMeal = false;
  String? _activeWellness;
  final TextEditingController _mealController = TextEditingController();

  final OpenRouterService _aiService = OpenRouterService();

  @override
  void initState() {
    super.initState();
    _requestNotificationPermission();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPersonalizedTips();
    });
  }

  Future<void> _requestNotificationPermission() async {
    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      debugPrint("Error requesting notification permissions: $e");
    }
  }


  Future<void> _handleAnalyzeAndLog(String mealText) async {
    if (mealText.trim().isEmpty || _isLoggingMeal) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.userData;
    if (user == null) return;

    setState(() => _isLoggingMeal = true);

    try {
      // ── Task 1: Usage Limiter ──
      final bool isPremium = user.isPremium ?? false;
      final int usageCount = user.aiUsageCount ?? 0;

      if (!isPremium && usageCount >= 5) {
        if (mounted) {
          context.push('/paywall');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Free trial limit reached. Upgrade to continue using AI features! 🌸')),
          );
        }
        return;
      }

      // ── Task 2: Connect AI Brain ──
      final macros = await _aiService.extractMacrosFromMeal(mealText);
      if (!context.mounted) return;

      // Increment usage count for free users
      if (!isPremium) {
        await FirestoreService().incrementAiUsage(user.uid);
      }

      // ── Task 3: Save to Firestore ──
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('meals')
          .add({
        'mealText': mealText,
        'calories': macros['calories'],
        'protein': macros['protein'],
        'carbs': macros['carbs'],
        'fats': macros['fats'],
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        // ── Task 4: Success Handling ──
        Navigator.pop(context); // Close BottomSheet
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Meal logged successfully! 🥗'),
            backgroundColor: Colors.green,
          ),
        );
        _mealController.clear();
      }
    } catch (e) {
      if (mounted) {
        // ── Task 4: Error Handling ──
        Navigator.pop(context); // Close BottomSheet
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoggingMeal = false);
    }
  }

  void _showLogMealBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0), // Task 1: 16px padding
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Log Your Meal 🍝',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Describe what you ate, and MammaAI will calculate the nutrition.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _mealController,
                  maxLines: 3,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'e.g., Two scrambled eggs, one avocado, and whole wheat toast...',
                    filled: true,
                    fillColor: Colors.grey.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                AppPrimaryButton(
                  text: 'Analyze & Log',
                  isLoading: _isLoggingMeal, // Use the state to show spinner
                  onPressed: () {
                    final text = _mealController.text;
                    _handleAnalyzeAndLog(text);
                    // Close the sheet via handler on success/error
                  },
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Wellness Activities ─────────────────────────────────────────────────────
  final List<Map<String, dynamic>> _wellnessActivities = [
    {'key': 'yoga', 'label': 'Prenatal Yoga', 'duration': '15 min', 'icon': '🧘', 'color': const Color(0xFFD8B4E2), 'impact': 'Yoga improves your flexibility and helps your baby settle into the optimal birth position. Each stretch sends calming signals through your body to your little one 💜'},
    {'key': 'breathing', 'label': 'Deep Breathing', 'duration': '5 min', 'icon': '🌬️', 'color': const Color(0xFF7EC8E3), 'impact': 'Deep breathing sends extra oxygen to your baby and lowers stress hormones. Your baby\'s heartbeat actually syncs with yours when you breathe deeply 💕'},
    {'key': 'journal', 'label': 'Gratitude Journal', 'duration': '10 min', 'icon': '📝', 'color': const Color(0xFFF4D03F), 'impact': 'Journaling reduces anxiety and releases feel-good hormones that cross the placenta to your baby. Your positive thoughts create a calm environment for growth 🌟'},
    {'key': 'meditation', 'label': 'Meditation', 'duration': '10 min', 'icon': '🧠', 'color': const Color(0xFFAED6F1), 'impact': 'Meditation lowers cortisol and your baby can sense the calm. Studies show babies of meditating mamas may have better sleep patterns after birth 🌙'},
  ];


  // ── Personalized Tips ───────────────────────────────────────────────────────
  String? _personalizedTips;
  bool _isLoadingTips = false;

  Future<void> _loadPersonalizedTips() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.userData;
    if (user == null || _personalizedTips != null) return;

    if (!(user.isPremium ?? false)) {
      setState(() {
        _personalizedTips = "Tip 1: Listen to your body and rest when you feel tired.\nTip 2: Stay hydrated by drinking at least 8-10 glasses of water daily.\nTip 3: Eat small, frequent meals to help with energy levels.";
        _isLoadingTips = false;
      });
      return;
    }
    
    setState(() => _isLoadingTips = true);
    try {
      final week = user.isPartnerAccount == true && user.partnerId != null ? 
        (await FirestoreService().getUser(user.partnerId!))?.currentWeek ?? user.currentWeek : 
        user.currentWeek;
      
      final tips = await _aiService.getPersonalizedTips(week: week, userName: user.name);
      if (!context.mounted) return;
      setState(() => _personalizedTips = tips);
    } catch (e) {
      if (mounted) {
        setState(() => _personalizedTips = "Tip 1: Rest often.\nTip 2: Stay hydrated.\nTip 3: Listen to your body.");
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingTips = false);
      }
    }
  }

  Future<void> _syncPartnerId(UserModel user) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final service = FirestoreService();
    final motherAccount = await service.getUserByEmail(user.partnerEmail!);
    if (!context.mounted) return;
    if (motherAccount != null) {
      await service.linkPartnerAccount(user.uid, user.partnerEmail!, motherAccount.uid);
      if (!context.mounted) return;
      await auth.reloadUser();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.userData;

    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user.isPartnerAccount == true) {
      if (user.partnerEmail != null && user.partnerEmail!.isNotEmpty && user.partnerId == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _syncPartnerId(user);
        });
      }
      
      if (user.partnerId != null) {
        return StreamBuilder<UserModel?>(
          stream: FirestoreService().streamUser(user.partnerId!),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return _buildDashboard(user, partnerData: snapshot.data!);
          },
        );
      } else {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(CupertinoIcons.search, size: 48, color: _mauve),
                const SizedBox(height: 16),
                Text('Waiting for Mother to join...', style: GoogleFonts.plusJakartaSans(color: _mauve, fontSize: 16)),
                const SizedBox(height: 8),
                Text('We are searching for ${user.partnerEmail}. Make sure she signs up with this email or update it in settings.', style: GoogleFonts.plusJakartaSans(color: _mauve, fontSize: 13), textAlign: TextAlign.center),
              ],
            ),
          ),
        );
      }
    }

    return _buildDashboard(user);
  }

  Widget _buildDashboard(UserModel currentUser, {UserModel? partnerData}) {
    final displayUser = partnerData ?? currentUser;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Background Blobs for brand consistency
          Positioned(
            top: -100,
            right: -50,
            child: _buildBgBlob(const Color(0xFFE8748A).withValues(alpha: isDark ? 0.08 : 0.05)),
          ),
          Positioned(
            bottom: 100,
            left: -50,
            child: _buildBgBlob(const Color(0xFF2E8B72).withValues(alpha: isDark ? 0.08 : 0.05)),
          ),

          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildUsageBanner(currentUser),
                // ── Daily Score (Top) ────────────────────────────────────
                AppCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Daily Score', style: AppTheme.caption),
                          Text('${displayUser.totalPoints} pts', style: AppTheme.h1),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🔥', style: TextStyle(fontSize: 16)),
                            const SizedBox(width: 4),
                            Text(
                              '${displayUser.streakDays}',
                              style: AppTheme.body.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.warning,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Nutrition Card ────────────────────────────────────
                AppCard(
                  child: _buildNutritionSection(displayUser, isDark),
                ),
                const SizedBox(height: 16),

                // ── Wellness Card ────────────────────────────────────────
                AppCard(
                  child: _buildWellnessGrid(isDark),
                ),
                const SizedBox(height: 16),

                // ── Tip Card ─────────────────────────────────────────────
                AppCard(
                  child: _buildPersonalizedTipsSection(displayUser, isDark),
                ),
                const SizedBox(height: 16),

                // ── Weekly Progress (moved or kept as details) ───────────
                _buildWeeklyProgress(displayUser),
                const SizedBox(height: 16),

                // ── Partner Widget ────────────────────────────────────────
                _buildPartnerWidget(currentUser, isDark),
                const SizedBox(height: 16),

                // ── Doctor Reports ───────────────────────────────────────
                _buildDoctorReportsButton(isDark),
                const SizedBox(height: 16),

                // ── Symptom Checker (Only for Mother) ──────────────────────────────
                if (currentUser.isPartnerAccount != true)
                  _buildSymptomChecker(isDark),
              ],
            ),
          ),

          // ── Log Meal Floating Button ───────────────────────────────────
          Positioned(
            bottom: 100,
            left: 20,
            right: 20,
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppPrimaryButton(
                    text: 'Log Meal',
                    icon: CupertinoIcons.plus,
                    isFloating: true,
                    onPressed: _showLogMealBottomSheet,
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: _lavender,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _lavender.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: const Icon(CupertinoIcons.chat_bubble_2_fill, color: Colors.white),
                    onPressed: () => context.push('/chat'),
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ],
            ),
          ),

          if (_activeWellness != null) _buildWellnessModal(isDark),
        ],
      ),
    );
  }

  Widget _buildUsageBanner(UserModel user) {
    final bool isPremium = user.isPremium ?? false;
    final int usageCount = user.aiUsageCount ?? 0;

    if (isPremium || usageCount < 5) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _rose.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _rose.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: _rose, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Free AI Trial Expired. Upgrade to Premium to restore limits.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: _rose,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => context.push('/paywall'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'UPGRADE',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: _rose,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBgBlob(Color color) {
    return Container(
      width: 300,
      height: 300,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }



  Widget _buildPersonalizedTipsSection(UserModel user, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Personalized Tips',
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 22,
                  color: isDark ? Colors.white : Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const Icon(CupertinoIcons.sparkles, color: _rose, size: 20),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.05) : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isDark ? [] : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
            border: Border.all(color: _rose.withValues(alpha: isDark ? 0.2 : 0.1)),
          ),
          child: _isLoadingTips
              ? Center(
                  child: Column(
                    children: [
                      SizedBox(
                        height: 100,
                        child: Lottie.network(
                          'https://lottie.host/81180fd9-5ea0-4cd8-aa92-f0450accb671/C60BqKz979.json', // Cute heartbeat loading animation
                          errorBuilder: (context, error, stackTrace) => const CircularProgressIndicator(color: _rose),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Crafting your weekly AI tips...', style: GoogleFonts.plusJakartaSans(color: isDark ? Colors.white70 : _mauve, fontSize: 13, fontStyle: FontStyle.italic)),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarkdownBody(
                      data: _personalizedTips ?? "We couldn't load your tips right now. Please try again later.",
                      styleSheet: MarkdownStyleSheet(
                        p: GoogleFonts.plusJakartaSans(fontSize: 14, color: isDark ? Colors.white : Theme.of(context).colorScheme.onSurface, height: 1.5),
                        listBullet: TextStyle(color: _rose),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Divider(color: isDark ? Colors.white12 : null),
                    const SizedBox(height: 8),
                    Text(
                      'Content for informational purposes only; consult your healthcare provider for medical concerns.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        color: isDark ? Colors.white38 : Colors.grey.shade500,
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
        ),
      ],
    );
  }



  Widget _buildNutritionSection(UserModel user, bool isDark) {
    final protein = user.achievedToday?.protein ?? 0;
    final iron = user.achievedToday?.iron ?? 0;
    final calcium = user.achievedToday?.calcium ?? 0;
    final water = user.achievedToday?.water ?? 0;
    final proteinGoal = user.dailyGoals?.protein ?? 75;
    final ironGoal = 27;
    final calciumGoal = user.dailyGoals?.calcium ?? 1000;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _sage.withValues(alpha: isDark ? 0.2 : 0.1)),
        boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(CupertinoIcons.cart_fill, color: _sage, size: 18),
                  const SizedBox(width: 8),
                  Text("Today's Nutrition 🥗", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700, color: isDark ? Colors.white : Theme.of(context).colorScheme.onSurface)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: _sage.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Text('AI tracked', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: _sage, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildNutrientBar('Protein', protein, proteinGoal, 'g', _rose, isDark),
          const SizedBox(height: 8),
          _buildNutrientBar('Iron', iron, ironGoal, 'mg', _sky, isDark),
          const SizedBox(height: 8),
          _buildNutrientBar('Calcium', calcium, calciumGoal, 'mg', _lavender, isDark),
          const SizedBox(height: 16),
          Row(
            children: List.generate(8, (i) => Expanded(
              child: Container(
                height: 24,
                margin: EdgeInsets.only(right: i < 7 ? 4 : 0),
                decoration: BoxDecoration(
                  color: i < water ? _sky : (isDark ? Colors.white12 : Colors.transparent),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: _sky.withValues(alpha: 0.3)),
                ),
              ),
            )),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Water', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: isDark ? Colors.white60 : _mauve)),
              Text('$water/8 💧', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: _sky)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNutrientBar(String label, int current, int goal, String unit, Color color, bool isDark) {
    final progress = (current / goal).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: isDark ? Colors.white60 : _mauve)),
            Text('$current$unit / $goal$unit', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Theme.of(context).colorScheme.onSurface)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: color.withValues(alpha: isDark ? 0.2 : 0.15),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }


  Widget _buildWellnessGrid(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _rose.withValues(alpha: isDark ? 0.2 : 0.1)),
        boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.heart_fill, color: _rose, size: 18),
              const SizedBox(width: 8),
              Text('Your Wellness Today 🧘', style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700, color: isDark ? Colors.white : Theme.of(context).colorScheme.onSurface)),
            ],
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: _wellnessActivities.map((act) => _buildWellnessButton(act, isDark)).toList(),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.go('/wellness'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: BorderSide(color: _rose.withValues(alpha: 0.3)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Open Wellness Studio', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: _rose)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWellnessButton(Map<String, dynamic> act, bool isDark) {
    final isActive = _activeWellness == act['key'];
    return GestureDetector(
      onTap: () => setState(() => _activeWellness = act['key']),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isActive 
              ? (act['color'] as Color).withValues(alpha: 0.2) 
              : (isDark ? Colors.white.withValues(alpha: 0.05) : _cream),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive 
                ? (act['color'] as Color).withValues(alpha: 0.4) 
                : _rose.withValues(alpha: isDark ? 0.2 : 0.1)
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(act['icon'], style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              act['label'], 
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13, 
                fontWeight: FontWeight.w600, 
                color: isDark ? Colors.white : Theme.of(context).colorScheme.onSurface
              )
            ),
            Text(act['duration'], style: GoogleFonts.plusJakartaSans(fontSize: 10, color: isDark ? Colors.white54 : _mauve)),
          ],
        ),
      ),
    );
  }



  Widget _buildWeeklyProgress(UserModel user) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1A1A3E), Color(0xFF2E8B72)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.sparkles, color: _rose, size: 18),
              const SizedBox(width: 8),
              Text('Weekly Progress 📊', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 16),
          _buildProgressRow('🥗 Meals Logged', '${user.mealsLogged ?? 0} this week'),
          _buildProgressRow('💧 Water Today', '${user.achievedToday?.water ?? 0}/8 glasses'),
          _buildProgressRow('🔥 Calories Today', '${user.achievedToday?.calories ?? 0} kcal'),
          _buildProgressRow('🏆 Total Points', '${user.totalPoints} pts'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => context.go('/nutrition'),
              style: ElevatedButton.styleFrom(backgroundColor: _rose, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12)),
              child: Text('View Full Nutrition', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.white70)),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildPartnerWidget(UserModel user, bool isDark) {
    final hasPartner = user.partnerId != null;

    return GestureDetector(
      onTap: () {
        if (!(user.isPremium ?? false)) {
          context.push('/paywall');
          return;
        }
        context.go('/partner');
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _rose.withValues(alpha: isDark ? 0.2 : 0.1)),
          boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: _rose.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(CupertinoIcons.person_2_fill, color: _rose, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasPartner ? 'Partner Connected ✓' : 'Partner Mode', 
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14, 
                      fontWeight: FontWeight.w600, 
                      color: isDark ? Colors.white : Theme.of(context).colorScheme.onSurface
                    )
                  ),
                  Text(
                    hasPartner ? 'Tap to view shared progress' : 'Invite your partner to share the journey', 
                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: isDark ? Colors.white54 : _mauve)
                  ),
                ],
              ),
            ),
            if (hasPartner)
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Text('Accepted', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.green, fontWeight: FontWeight.w600))),
            if (!hasPartner) Icon(user.isPremium == true ? CupertinoIcons.chevron_right : Icons.lock, color: isDark ? Colors.white54 : _mauve, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDoctorReportsButton(bool isDark) {
    return GestureDetector(
      onTap: () => context.go('/doctor'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _rose.withValues(alpha: isDark ? 0.2 : 0.1)),
          boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: _rose.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(Icons.description, color: _rose, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Doctor Reports', style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Theme.of(context).colorScheme.onSurface)),
                  Text('Upload and analyze with AI', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: isDark ? Colors.white54 : _mauve)),
                ],
              ),
            ),
            Icon(CupertinoIcons.chevron_right, color: isDark ? Colors.white54 : _mauve, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSymptomChecker(bool isDark) {
    final user = context.watch<AuthProvider>().userData;
    final isPremium = user?.isPremium ?? false;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _sky.withValues(alpha: isDark ? 0.3 : 0.2)),
        boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: _sky, size: 18),
              const SizedBox(width: 8),
              Text('Symptom Checker 🩺', style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700, color: isDark ? Colors.white : Theme.of(context).colorScheme.onSurface)),
              if (!isPremium) const Spacer(),
              if (!isPremium) const Icon(Icons.lock, color: Colors.amber, size: 16),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Worried about something? Get instant AI analysis.', 
            style: GoogleFonts.plusJakartaSans(fontSize: 13, color: isDark ? Colors.white60 : _mauve, fontStyle: FontStyle.italic)
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                if (!isPremium) {
                  context.push('/paywall');
                  return;
                }
                context.go('/journey');
              },
              icon: Icon(isPremium ? CupertinoIcons.sparkles : Icons.lock, size: 16),
              label: Text(
                isPremium ? 'Check Symptoms Now' : 'Unlock Premium Symptom Checker', 
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)
              ),
              style: ElevatedButton.styleFrom(backgroundColor: _sky, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12)),
            ),
          ),
        ],
      ),
    );
  }


  // ── Wellness Modal ────────────────────────────────────────────────────────
  Widget _buildWellnessModal(bool isDark) {
    final activity = _wellnessActivities.firstWhere((a) => a['key'] == _activeWellness);
    return GestureDetector(
      onTap: () => setState(() => _activeWellness = null),
      child: Container(
        color: Colors.black54,
        alignment: Alignment.bottomCenter,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Theme.of(context).colorScheme.surface, 
              borderRadius: BorderRadius.vertical(top: Radius.circular(24))
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [activity['color'] as Color, (activity['color'] as Color).withValues(alpha: 0.6)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    shape: BoxShape.circle,
                  ),
                  child: Center(child: Text(activity['icon'], style: const TextStyle(fontSize: 32))),
                ),
                const SizedBox(height: 16),
                Text(activity['label'], style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: isDark ? Colors.white : Theme.of(context).colorScheme.onSurface)),
                const SizedBox(height: 8),
                Text(activity['impact'], style: GoogleFonts.plusJakartaSans(fontSize: 14, color: isDark ? Colors.white70 : _mauve, height: 1.5), textAlign: TextAlign.center),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _activeWellness = null),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12), 
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          side: isDark ? BorderSide(color: Colors.white24) : null,
                        ),
                        child: Text('Maybe Later', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w500, color: isDark ? Colors.white70 : null)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => setState(() => _activeWellness = null),
                        style: ElevatedButton.styleFrom(backgroundColor: _rose, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        child: Text('✓ Done!', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _mealController.dispose();
    super.dispose();
  }
}
