import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:prega_ai/providers/auth_provider.dart';
import 'package:prega_ai/core/services/openrouter_service.dart';
import 'package:prega_ai/core/services/firestore_service.dart';
import 'package:prega_ai/models/user_model.dart';
import 'package:prega_ai/core/constants/app_colors.dart';
import 'package:prega_ai/core/constants/app_theme.dart';
import 'package:prega_ai/core/constants/app_components.dart';
import 'package:prega_ai/core/widgets/nutrient_progress_bar.dart';
import 'package:prega_ai/models/meal_model.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:prega_ai/providers/nutrition_provider.dart';
import 'package:prega_ai/core/services/premium_service.dart';
import 'package:prega_ai/screens/partner/partner_dashboard_tab.dart';

// ── Design tokens matching the app theme (Legacy mapped to new palette) ───────
const _rose = AppColors.primary;
const _sky = AppColors.primaryDark;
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
  
  // Wellness and Tips state (using detailed definitions below)

  final OpenRouterService _aiService = OpenRouterService();
  final PremiumService _premiumService = PremiumService();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechEnabled = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _requestNotificationPermission();
    _initSpeech();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPersonalizedTips();
    });
  }

  Future<void> _handleAiMealLog(String mealText) async {
    if (mealText.trim().isEmpty || _isLoggingMeal) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.userData;
    if (user == null) return;

    setState(() => _isLoggingMeal = true);

    try {
      // ── Gating: Daily Limit ──
      final bool isPremium = _premiumService.isPremium(user);
      final bool canUseAi = _premiumService.canUseAi(user);

      if (!canUseAi) {
        if (mounted) {
          context.push('/paywall');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Daily AI limit reached. Upgrade to Premium for unlimited logging! 🌸')),
          );
        }
        return;
      }

      // ── Task 2: Connect AI Brain ──
      final macros = await _aiService.estimateMacrosFromInput(text: mealText);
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
        'calories': macros['kcal'],
        'protein': macros['protein'],
        'carbs': macros['carbs'],
        'fat': macros['fat'],
        'iron': macros['iron'],
        'calcium': macros['calcium'],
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

  void _initSpeech() async {
    _speechEnabled = await _speech.initialize();
    if (mounted) setState(() {});
  }

  void _showLogMealBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)),
            ),
            Text('Log Your Meal 🥗', style: GoogleFonts.dmSerifDisplay(fontSize: 24)),
            const SizedBox(height: 8),
            Text('How would you like to log?', style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildLogOption(
                  icon: CupertinoIcons.keyboard,
                  label: 'Type Food',
                  color: AppColors.roseAccent,
                  onTap: () {
                    Navigator.pop(context);
                    _showTextInputSheet();
                  },
                ),
                _buildLogOption(
                  icon: CupertinoIcons.camera,
                  label: 'Take Photo',
                  color: AppColors.teal,
                  onTap: () {
                    Navigator.pop(context);
                    _handleImageLog();
                  },
                ),
                _buildLogOption(
                  icon: CupertinoIcons.mic,
                  label: 'Voice Note',
                  color: AppColors.amber,
                  onTap: () {
                    Navigator.pop(context);
                    _showVoiceInputSheet();
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildLogOption({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 30),
          ),
        ),
        const SizedBox(height: 12),
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.bold)),
      ],
    );
  }

  void _showTextInputSheet() {
    _mealController.clear();
    _showLogDialog(
      title: 'What did you eat?',
      child: TextField(
        controller: _mealController,
        maxLines: 4,
        autofocus: true,
        decoration: InputDecoration(
          hintText: 'Describe your meal...',
          filled: true,
          fillColor: Colors.grey.withValues(alpha: 0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        ),
      ),
      onConfirm: () => _analyzeMeal(text: _mealController.text),
    );
  }

  void _showVoiceInputSheet() async {
    String voiceText = '';
    _showLogDialog(
      title: 'Listening...',
      child: StatefulBuilder(
        builder: (context, setDialogState) {
          return Column(
            children: [
              const SizedBox(height: 20),
              Lottie.network(
                'https://assets2.lottiefiles.com/packages/lf20_m6a5t1sc.json',
                height: 100,
                errorBuilder: (context, e, s) => const Icon(Icons.mic, size: 60, color: AppColors.roseAccent),
              ),
              const SizedBox(height: 20),
              Text(
                voiceText.isEmpty ? "Speak now..." : voiceText,
                style: GoogleFonts.plusJakartaSans(fontStyle: FontStyle.italic),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              AppPrimaryButton(
                text: 'Done',
                onPressed: () => Navigator.pop(context, voiceText),
              ),
            ],
          );
        },
      ),
      onConfirm: () {}, // Handled by result
    );
    
    // Start listening
    if (_speechEnabled) {
      _speech.listen(onResult: (val) => voiceText = val.recognizedWords);
    }
  }

  Future<void> _handleImageLog() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.userData;
    
    // ── Gating: Premium Feature ──
    if (user != null && !_premiumService.isPremium(user)) {
      context.push('/paywall');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI Photo Logging is a Premium feature. Upgrade to unlock! 📸')),
      );
      return;
    }

    final XFile? image = await _picker.pickImage(source: ImageSource.camera, imageQuality: 50);
    if (image == null) return;
    
    final bytes = await image.readAsBytes();
    final base64 = base64Encode(bytes);
    _analyzeMeal(base64Image: base64);
  }

  void _analyzeMeal({String? text, String? base64Image}) async {
    // Show loading overlay
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator(color: AppColors.roseAccent)),
    );

    try {
      final results = await _aiService.estimateMacrosFromInput(text: text, base64Image: base64Image);
      if (!mounted) return;
      Navigator.pop(context); // Pop loading

      _showConfirmationSheet(results, text ?? "Photo Meal");
    } catch (e) {
      if (mounted) Navigator.pop(context);
    }
  }

  void _showConfirmationSheet(Map<String, int> values, String mealName) {
    final kcalCtrl = TextEditingController(text: values['kcal'].toString());
    final proteinCtrl = TextEditingController(text: values['protein'].toString());
    final carbsCtrl = TextEditingController(text: values['carbs'].toString());
    final fatCtrl = TextEditingController(text: values['fat'].toString());
    final ironCtrl = TextEditingController(text: values['iron'].toString());
    final calciumCtrl = TextEditingController(text: values['calcium'].toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Confirm Nutrition 🥗', style: GoogleFonts.dmSerifDisplay(fontSize: 22)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildEditField('Kcal', kcalCtrl)),
                const SizedBox(width: 12),
                Expanded(child: _buildEditField('Protein (g)', proteinCtrl)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildEditField('Carbs (g)', carbsCtrl)),
                const SizedBox(width: 12),
                Expanded(child: _buildEditField('Fat (g)', fatCtrl)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildEditField('Iron (mg)', ironCtrl)),
                const SizedBox(width: 12),
                Expanded(child: _buildEditField('Calcium (mg)', calciumCtrl)),
              ],
            ),
            const SizedBox(height: 24),
            AppPrimaryButton(
              text: 'Save Meal',
              onPressed: () {
                final meal = LoggedMeal(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: mealName,
                  timestamp: DateTime.now(),
                  calories: int.tryParse(kcalCtrl.text) ?? 0,
                  protein: int.tryParse(proteinCtrl.text) ?? 0,
                  carbs: int.tryParse(carbsCtrl.text) ?? 0,
                  fat: int.tryParse(fatCtrl.text) ?? 0,
                  iron: int.tryParse(ironCtrl.text) ?? 0,
                  calcium: int.tryParse(calciumCtrl.text) ?? 0,
                );
                
                final auth = Provider.of<AuthProvider>(context, listen: false);
                Provider.of<NutritionProvider>(context, listen: false).logMeal(auth.userData!.uid, meal);
                
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Meal logged! 🍖'), backgroundColor: Colors.green));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditField(String label, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Colors.grey.withValues(alpha: 0.05),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  void _showLogDialog({required String title, required Widget child, required VoidCallback onConfirm}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: GoogleFonts.dmSerifDisplay(fontSize: 22)),
            const SizedBox(height: 20),
            child,
            const SizedBox(height: 20),
            if (child is TextField) AppPrimaryButton(text: 'Analyze', onPressed: onConfirm),
          ],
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

  // ── Fruit Size Helper ──────────────────────────────────────────────────────
  String _getFruitForWeek(int week) {
    if (week < 4) return 'Poppy seed';
    const fruits = {
      4: 'Poppy seed', 5: 'Sesame seed', 6: 'Lentil', 7: 'Blueberry',
      8: 'Raspberry', 9: 'Grape', 10: 'Kumquat', 11: 'Lime',
      12: 'Plum', 13: 'Kiwi', 14: 'Lemon', 15: 'Apple',
      16: 'Avocado', 17: 'Pear', 18: 'Pomegranate', 19: 'Mango',
      20: 'Banana', 21: 'Carrot', 22: 'Papaya', 23: 'Grapefruit',
      24: 'Eggplant', 25: 'Zucchini', 26: 'Acorn squash', 27: 'Cauliflower',
      28: 'Eggplant', 29: 'Butternut squash', 30: 'Cabbage', 31: 'Coconut',
      32: 'Cantaloupe', 33: 'Pineapple', 34: 'Cantaloupe', 35: 'Honeydew',
      36: 'Romaine lettuce', 37: 'Swiss chard', 38: 'Leek', 39: 'Watermelon',
      40: 'Pumpkin',
    };
    return fruits[week] ?? 'Pumpkin';
  }

  Widget _buildBabyBanner(int week, bool isDark) {
    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark 
              ? [AppColors.roseTintBg, AppColors.roseTintBg.withValues(alpha: 0.8)]
              : [const Color(0xFFFFE5E9), const Color(0xFFFFF0F3)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.roseAccent.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.roseAccent.withValues(alpha: 0.2) : Colors.white,
                shape: BoxShape.circle,
              ),
              child: Image.asset(
                'assets/illustrations/${_getFruitForWeek(week).toLowerCase().replaceAll(' ', '_')}.png',
                width: 48,
                height: 48,
                errorBuilder: (context, error, stackTrace) => const Text('👶', style: TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Week $week',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: isDark ? AppColors.roseTintFg : AppColors.roseAccent,
                    ),
                  ),
                  Text(
                    'Your baby is the size of a ${_getFruitForWeek(week)}',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      color: isDark ? AppColors.roseTintFg : Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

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
      await service.linkPartnerAccount(user.uid, motherAccount.uid);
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
        return const PartnerDashboardTab();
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
            child: _buildBgBlob(AppColors.accent.withValues(alpha: isDark ? 0.08 : 0.05)),
          ),
          Positioned(
            bottom: 100,
            left: -50,
            child: _buildBgBlob(AppColors.primary.withValues(alpha: isDark ? 0.08 : 0.05)),
          ),

          RefreshIndicator(
            onRefresh: () async {
              await context.read<AuthProvider>().reloadUser();
              await context.read<NutritionProvider>().fetchTodayMeals(currentUser.uid);
              HapticFeedback.mediumImpact();
            },
            color: AppColors.primary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildBabyBanner(displayUser.currentWeek, isDark),
                _buildUsageBanner(currentUser),
                
                // ── Maternal Monitoring (New Action Card) ───────────────────
                if (currentUser.isPartnerAccount != true)
                  _buildMaternalActions(currentUser, isDark),
                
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
        ),

          // ── Log Meal Button (Full Width) ───────────────────────────────────
          if (currentUser.isPartnerAccount != true)
            Positioned(
              bottom: 100,
              left: 20,
              right: 20,
              child: AppPrimaryButton(
                text: 'Log Meal',
                icon: CupertinoIcons.plus,
                isFloating: true,
                onPressed: _showLogMealBottomSheet,
              ),
            ),

          if (_activeWellness != null) _buildWellnessModal(isDark),
        ],
      ),
    );
  }
  Widget _buildUsageBanner(UserModel user) {
    final isPremium = user.isPremium ?? false;
    final bool canUseAi = _premiumService.canUseAi(user);

    if (isPremium || canUseAi) return const SizedBox.shrink();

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
              'Daily AI limit reached. Upgrade to Premium for unlimited AI insights.',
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
                    ...(_personalizedTips ?? "").split('\n').where((s) => s.trim().isNotEmpty).toList().asMap().entries.map((entry) {
                      final i = entry.key;
                      final text = entry.value.replaceFirst(RegExp(r'^(Tip \d+: |- )'), '');
                      final dotColors = [AppColors.roseAccent, AppColors.teal, AppColors.amber];
                      final color = dotColors[i % dotColors.length];
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 6, right: 12),
                              width: 8, height: 8,
                              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                            ),
                            Expanded(
                              child: Text(
                                text,
                                style: GoogleFonts.plusJakartaSans(fontSize: 14, color: isDark ? AppColors.textPremium : Colors.black87, height: 1.5),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    Divider(color: isDark ? Colors.white12 : null),
                    const SizedBox(height: 8),
                    Text(
                      'Content for informational purposes only; consult your healthcare provider for medical concerns.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        color: isDark ? AppColors.textPremium.withValues(alpha: 0.3) : Colors.grey.shade500,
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
    final nutrition = Provider.of<NutritionProvider>(context);
    final stats = nutrition.todayTotal;
    
    final protein = stats.protein;
    final carbs = stats.carbs;
    final fat = stats.fat;
    final proteinGoal = user.dailyGoals?.protein ?? 75;
    final carbsGoal = user.dailyGoals?.carbs ?? 275;
    final fatGoal = user.dailyGoals?.fat ?? 70;

    final isEmpty = nutrition.todayMeals.isEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.roseAccent.withValues(alpha: isDark ? 0.2 : 0.1)),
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
                  const Icon(CupertinoIcons.chart_bar_alt_fill, color: AppColors.teal, size: 18),
                  const SizedBox(width: 8),
                  Text("Today's Nutrition 🥗", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700, color: isDark ? AppColors.textPremium : Theme.of(context).colorScheme.onSurface)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: AppColors.teal.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Text('AI tracked', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.teal, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(color: AppColors.teal.withValues(alpha: 0.1), shape: BoxShape.circle),
                    child: const Icon(CupertinoIcons.info_circle, color: AppColors.teal, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Log your first meal to start tracking! 🌸',
                      style: GoogleFonts.plusJakartaSans(fontSize: 13, color: isDark ? AppColors.textPremium.withValues(alpha: 0.7) : Colors.black54, fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            NutrientProgressBar(label: 'Protein', current: protein, goal: proteinGoal, unit: 'g', color: AppColors.primary, isDark: isDark, isLoading: nutrition.isLoading),
            const SizedBox(height: 12),
            NutrientProgressBar(label: 'Carbs', current: carbs, goal: carbsGoal, unit: 'g', color: AppColors.amber, isDark: isDark, isLoading: nutrition.isLoading),
            const SizedBox(height: 12),
            NutrientProgressBar(label: 'Fat', current: fat, goal: fatGoal, unit: 'g', color: AppColors.teal, isDark: isDark, isLoading: nutrition.isLoading),
          ],
          const SizedBox(height: 20),
          // Water section
          GestureDetector(
            onTap: () {
              final currentWater = user.achievedToday?.water ?? 0;
              if (currentWater < 8) {
                context.read<AuthProvider>().logWater(currentWater + 1);
                HapticFeedback.lightImpact();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('You have reached your 8 glass goal! 💧')),
                );
              }
            },
            child: RepaintBoundary(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(8, (i) => Expanded(
                  child: Icon(
                    i < (user.achievedToday?.water ?? 0) ? CupertinoIcons.drop_fill : CupertinoIcons.drop,
                    color: i < (user.achievedToday?.water ?? 0) ? AppColors.teal : (isDark ? Colors.white24 : Colors.grey.shade300),
                    size: 24,
                  ),
                )),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Water Intake', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: isDark ? AppColors.textPremium.withValues(alpha: 0.6) : _mauve)),
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: user.achievedToday?.water ?? 0),
                duration: const Duration(milliseconds: 500),
                builder: (context, value, child) => Text(
                  '$value/8 💧', 
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.teal)
                ),
              ),
            ],
          ),
        ],
      ),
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
          GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _wellnessActivities.length,
            itemBuilder: (context, index) {
              return _buildWellnessButton(_wellnessActivities[index], isDark);
            },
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

  Widget _buildMaternalActions(UserModel user, bool isDark) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('My Journey Today', style: GoogleFonts.dmSerifDisplay(fontSize: 20)),
              const Icon(Icons.favorite, color: _rose, size: 20),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildActionTile(
                  icon: Icons.child_care,
                  label: 'Log Kick',
                  value: '${user.kicksToday} kicks',
                  color: Colors.blue,
                  onTap: () {
                    context.read<AuthProvider>().logKick();
                    HapticFeedback.lightImpact();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionTile(
                  icon: Icons.emoji_emotions,
                  label: 'My Mood',
                  value: user.mood ?? 'Set Mood',
                  color: Colors.orange,
                  onTap: () => _showMoodPicker(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({required IconData icon, required String label, required String value, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: int.tryParse(value.split(' ')[0]) ?? 0),
              duration: const Duration(milliseconds: 500),
              builder: (context, val, child) => Text(
                label == 'Log Kick' ? '$val kicks' : value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14, 
                  fontWeight: FontWeight.bold, 
                  color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMoodPicker() {
    final moods = [
      {'label': 'Happy', 'emoji': '😊'},
      {'label': 'Tired', 'emoji': '😴'},
      {'label': 'Excited', 'emoji': '🤩'},
      {'label': 'Calm', 'emoji': '😌'},
      {'label': 'Nauseous', 'emoji': '🤢'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('How are you feeling?', style: GoogleFonts.dmSerifDisplay(fontSize: 22)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: moods.map((m) => GestureDetector(
                onTap: () {
                  context.read<AuthProvider>().updateMood(m['label']!);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Mood updated to ${m['label']}!')));
                },
                child: Column(
                  children: [
                    Text(m['emoji']!, style: const TextStyle(fontSize: 32)),
                    const SizedBox(height: 8),
                    Text(m['label']!, style: GoogleFonts.plusJakartaSans(fontSize: 12)),
                  ],
                ),
              )).toList(),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
  Future<void> _requestNotificationPermission() async {
    try {
      await FirebaseMessaging.instance.requestPermission();
    } catch (e) {
      debugPrint("Error requesting notification permission: $e");
    }
  }

}
