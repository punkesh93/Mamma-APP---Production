import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:prega_ai/core/constants/app_colors.dart';
import 'package:prega_ai/providers/auth_provider.dart';
import 'package:prega_ai/core/services/subscription_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  _SetupScreenState createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _progressAnimation;
  bool _isProcessing = true;
  String _statusText = 'Setting up your pregnancy journey...';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    
    _progressAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
    
    _animationController.forward();
    _processSetup();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _processSetup() async {
    final prefs = await SharedPreferences.getInstance();
    final auth = Provider.of<AuthProvider>(context, listen: false);

    // Step 1: Load saved dates
    setState(() => _statusText = 'Loading your pregnancy data...');
    await Future.delayed(const Duration(milliseconds: 600));
    
    final dueDateStr = prefs.getString('dueDate');
    final periodStr = prefs.getString('lastPeriodDate');
    final testStr = prefs.getString('testDate');
    final name = prefs.getString('name') ?? '';
    final country = prefs.getString('country') ?? '';
    final region = prefs.getString('region') ?? 'US';

    int currentWeek = 4; // Default
    String? dueDateIso;
    String? periodIso;
    String? testIso;

    if (dueDateStr != null) {
      final dueDate = DateTime.parse(dueDateStr);
      dueDateIso = dueDate.toIso8601String();
      final daysRemaining = dueDate.difference(DateTime.now()).inDays;
      final weeksRemaining = (daysRemaining / 7).ceil();
      currentWeek = (40 - weeksRemaining + 1).clamp(1, 42);
    }
    if (periodStr != null) periodIso = DateTime.parse(periodStr).toIso8601String();
    if (testStr != null) testIso = DateTime.parse(testStr).toIso8601String();

    // Step 2: Update user data in auth provider
    setState(() => _statusText = 'Saving your profile...');
    await Future.delayed(const Duration(milliseconds: 400));
    
    if (auth.firebaseUser != null) {
      final updatedUser = auth.userData?.copyWith(
            name: name.isNotEmpty ? name : auth.userData?.name,
            dueDate: dueDateIso,
            lastPeriodDate: periodIso,
            testDate: testIso,
            country: country.isNotEmpty ? country : auth.userData?.country,
            region: region.isNotEmpty ? region : auth.userData?.region,
            onboardingComplete: true,
          ) ??
          auth.userData;
      
      if (updatedUser != null) {
        await auth.saveUserData(updatedUser);
      }
    }

    // Step 3: Initialize premium trial if new user
    setState(() => _statusText = 'Checking subscription status...');
    await Future.delayed(const Duration(milliseconds: 400));
    
    final subscriptionService = SubscriptionService();
    final isPremium = await subscriptionService.isPremium();
    final details = await subscriptionService.getSubscriptionDetails();
    
    // If no trial or subscription exists, activate 14-day trial
    if (details == null && !isPremium) {
      await subscriptionService.activateTrial();
    }

    // Step 4: Complete
    setState(() {
      _statusText = 'All set! Welcome to your pregnancy journey';
      _isProcessing = false;
    });
    
    await Future.delayed(const Duration(seconds: 1));
    
    if (mounted) {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1F23) : const Color(0xFFFFF8F5),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated Icon
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.accent.withValues(alpha: 0.3),
                      AppColors.primary.withValues(alpha: 0.3),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: 0.8 + (_animationController.value * 0.2),
                        child: const Text(
                          '🌸',
                          style: TextStyle(fontSize: 60),
                        ),
                      );
                    },
                  ),
                ),
              ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
              
              const SizedBox(height: 40),
              
              // Progress Bar
              SizedBox(
                width: 200,
                child: AnimatedBuilder(
                  animation: _progressAnimation,
                  builder: (context, child) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _progressAnimation.value,
                        minHeight: 8,
                        backgroundColor: isDark ? Colors.white10 : Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    );
                  },
                ),
              ),
              
              const SizedBox(height: 32),
              
              // Status Text
              Text(
                _statusText,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(duration: 300.ms),
              
              const SizedBox(height: 24),
              
              // Done indicator
              if (!_isProcessing)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle, color: AppColors.success, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Ready to go!',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
            ],
          ),
        ),
      ),
    );
  }
}
