import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'dart:io' show Platform;
import 'package:prega_ai/providers/auth_provider.dart';
import 'package:prega_ai/core/constants/app_colors.dart';
import 'package:prega_ai/models/user_model.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Data
  String _name = '';
  String _selectedCountry = 'United States';
  DateTime? _lastPeriodDate;
  DateTime? _testDate;

  final List<String> _countries = ['India', 'United States', 'UK', 'Canada', 'Australia', 'Other'];

  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _detectLocale();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  void _detectLocale() {
    try {
      final String locale = kIsWeb ? 'en_US' : Platform.localeName;
      if (locale.contains('IN')) {
        setState(() => _selectedCountry = 'India');
      } else if (locale.contains('GB')) {
        setState(() => _selectedCountry = 'UK');
      } else if (locale.contains('CA')) {
        setState(() => _selectedCountry = 'Canada');
      } else if (locale.contains('AU')) {
        setState(() => _selectedCountry = 'Australia');
      }
    } catch (e) {
      debugPrint("Error detecting locale: $e");
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  bool _isPageValid() {
    switch (_currentPage) {
      case 0:
        return true;
      case 1:
        return _selectedCountry.isNotEmpty;
      case 2:
        return _lastPeriodDate != null;
      case 3:
        return _name.trim().length >= 2;
      default:
        return false;
    }
  }

  Future<void> _handleNext() async {
    HapticFeedback.lightImpact();
    if (_currentPage < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      await _finishOnboarding();
    }
  }

  void _handleBack() {
    HapticFeedback.lightImpact();
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _skipOnboarding() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Skip Setup?', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Text(
          'You can always update your details later in Profile settings.',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Continue Setup', style: GoogleFonts.inter(color: AppColors.primary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _finishOnboarding(skip: true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Skip', style: GoogleFonts.inter()),
          ),
        ],
      ),
    );
  }

  Future<void> _finishOnboarding({bool skip = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('country', _selectedCountry);
    await prefs.setString('name', _name);
    await prefs.setString('region', _selectedCountry == 'India' ? 'IN' : 'US');
    
    if (_lastPeriodDate != null) {
      await prefs.setString('lastPeriodDate', _lastPeriodDate!.toIso8601String());
      // Calculate due date (40 weeks from LMP)
      final dueDate = _lastPeriodDate!.add(const Duration(days: 280));
      await prefs.setString('dueDate', dueDate.toIso8601String());
    }
    if (_testDate != null) {
      await prefs.setString('testDate', _testDate!.toIso8601String());
    }
    
    // Save both keys for compatibility
    await prefs.setBool('onboarded', true);
    await prefs.setBool('onboardingComplete', true);

    if (mounted) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.firebaseUser != null && auth.userData != null) {
        final updatedUser = auth.userData!.copyWith(
          name: _name.isNotEmpty ? _name : auth.userData!.name,
          country: _selectedCountry,
          region: _selectedCountry == 'India' ? 'IN' : 'US',
          onboardingComplete: true,
          lastPeriodDate: _lastPeriodDate?.toIso8601String(),
          testDate: _testDate?.toIso8601String(),
        );
        await auth.saveUserData(updatedUser);
      }
      
      if (mounted) {
        if (auth.firebaseUser == null) {
          context.go('/login');
        } else {
          context.go('/setup');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1F23) : Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _currentPage > 0
            ? IconButton(
                icon: Icon(Icons.arrow_back_ios_new, color: isDark ? Colors.white70 : Colors.black87),
                onPressed: _handleBack,
              )
            : (_currentPage == 0
                ? TextButton(
                    onPressed: _skipOnboarding,
                    child: Text(
                      'Skip',
                      style: GoogleFonts.inter(
                        color: isDark ? Colors.white70 : Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : null),
        leadingWidth: _currentPage == 0 ? 80 : 56,
        actions: [
          if (_currentPage > 0)
            TextButton(
              onPressed: _skipOnboarding,
              child: Text(
                'Skip',
                style: GoogleFonts.inter(
                  color: isDark ? Colors.white70 : Colors.black54,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (idx) {
                  setState(() => _currentPage = idx);
                  _animationController.forward(from: 0.0);
                },
                children: [
                  _buildWelcomePage(),
                  _buildCountryPage(),
                  _buildPeriodDatePage(),
                  _buildNamePage(),
                ],
              ),
            ),
            _buildBottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomePage() {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text('🤰', style: TextStyle(fontSize: 72)),
            ),
          ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
          const SizedBox(height: 40),
          Text(
            'Welcome to Prega AI',
            style: GoogleFonts.poppins(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ).animate().fadeIn(duration: 400.ms, delay: 200.ms).slideY(begin: 0.2, end: 0),
          const SizedBox(height: 16),
          Text(
            'Your AI-powered pregnancy companion. Track your journey, get personalized nutrition guidance, and connect with your growing baby every step of the way.',
            style: GoogleFonts.inter(
              fontSize: 16,
              color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black54,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: 400.ms, delay: 400.ms).slideY(begin: 0.2, end: 0),
          const SizedBox(height: 32),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _buildFeatureChip('🥗', 'Nutrition'),
              _buildFeatureChip('💧', 'Hydration'),
              _buildFeatureChip('🧘', 'Wellness'),
              _buildFeatureChip('🤖', 'AI Chat'),
            ],
          ).animate().fadeIn(duration: 400.ms, delay: 600.ms),
        ],
      ),
    );
  }

  Widget _buildFeatureChip(String emoji, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountryPage() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Where are you located?',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ).animate().fadeIn().slideX(begin: -0.1, end: 0),
          const SizedBox(height: 8),
          Text(
            'This helps us personalize your experience, currency, and local health recommendations.',
            style: GoogleFonts.inter(color: isDark ? Colors.white60 : Colors.black54, height: 1.5),
          ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.1, end: 0),
          const SizedBox(height: 32),
          ..._countries.map((country) {
            final isSelected = _selectedCountry == country;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedCountry = country);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1)
                        : (isDark ? Colors.white10 : Colors.grey[100]),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? AppColors.primary : Colors.grey,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? Center(
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Text(
                        country,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const Spacer(),
                      if (country == 'India')
                        Text('🇮🇳', style: const TextStyle(fontSize: 20))
                      else if (country == 'United States')
                        Text('🇺🇸', style: const TextStyle(fontSize: 20))
                      else if (country == 'UK')
                        Text('🇬🇧', style: const TextStyle(fontSize: 20))
                      else if (country == 'Canada')
                        Text('🇨🇦', style: const TextStyle(fontSize: 20))
                      else if (country == 'Australia')
                        Text('🇦🇺', style: const TextStyle(fontSize: 20))
                      else
                        Text('🌍', style: const TextStyle(fontSize: 20)),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildPeriodDatePage() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Calculate current week if date selected
    int? currentWeek;
    if (_lastPeriodDate != null) {
      final days = DateTime.now().difference(_lastPeriodDate!).inDays;
      currentWeek = (days / 7).floor().clamp(1, 42);
    }

    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'When was your last period?',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ).animate().fadeIn().slideX(begin: -0.1, end: 0),
          const SizedBox(height: 8),
          Text(
            'We use this to calculate your due date and track your baby\'s growth week by week.',
            style: GoogleFonts.inter(color: isDark ? Colors.white60 : Colors.black54, height: 1.5),
          ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.1, end: 0),
          const SizedBox(height: 32),
          
          // Last Period Date
          _buildDatePickerCard(
            label: 'First day of last period',
            hint: 'Select date',
            icon: Icons.calendar_today,
            date: _lastPeriodDate,
            onTap: () async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now().subtract(const Duration(days: 28)),
                firstDate: DateTime.now().subtract(const Duration(days: 300)),
                lastDate: DateTime.now(),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: ColorScheme.light(
                        primary: AppColors.primary,
                        onPrimary: Colors.white,
                        onSurface: isDark ? Colors.white : Colors.black,
                      ),
                      textButtonTheme: TextButtonThemeData(
                        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setState(() => _lastPeriodDate = picked);
                HapticFeedback.lightImpact();
              }
            },
          ).animate().fadeIn(delay: 200.ms),
          
          const SizedBox(height: 20),
          
          // Test Date (Optional)
          _buildDatePickerCard(
            label: 'Positive test date (optional)',
            hint: 'Select date',
            icon: Icons.favorite,
            date: _testDate,
            onTap: () async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now().subtract(const Duration(days: 14)),
                firstDate: DateTime.now().subtract(const Duration(days: 280)),
                lastDate: DateTime.now(),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: ColorScheme.light(
                        primary: AppColors.accent,
                        onPrimary: Colors.white,
                        onSurface: isDark ? Colors.white : Colors.black,
                      ),
                      textButtonTheme: TextButtonThemeData(
                        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setState(() => _testDate = picked);
                HapticFeedback.lightImpact();
              }
            },
          ).animate().fadeIn(delay: 300.ms),
          
          const SizedBox(height: 32),
          
          if (currentWeek != null)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.accent.withValues(alpha: 0.1),
                    AppColors.primary.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
              ),
              child: Column(
                children: [
                  Text(
                    'Week $currentWeek',
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Estimated due date: ${DateFormat('MMM dd, yyyy').format(_lastPeriodDate!.add(const Duration(days: 280)))}',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
        ],
      ),
    );
  }

  Widget _buildDatePickerCard({
    required String label,
    required String hint,
    required IconData icon,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: date != null ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: date != null ? AppColors.primary : Colors.grey, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    date == null 
                        ? hint 
                        : DateFormat('MMM dd, yyyy').format(date),
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: date != null ? FontWeight.w600 : FontWeight.normal,
                      color: date != null 
                          ? (isDark ? Colors.white : Colors.black87) 
                          : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            if (date != null)
              const Icon(Icons.check_circle, color: AppColors.primary, size: 24)
            else
              Icon(Icons.chevron_right, color: Colors.grey, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildNamePage() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What should we call you?',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ).animate().fadeIn().slideX(begin: -0.1, end: 0),
          const SizedBox(height: 8),
          Text(
            'Personalize your experience with your name.',
            style: GoogleFonts.inter(color: isDark ? Colors.white60 : Colors.black54),
          ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.1, end: 0),
          const SizedBox(height: 32),
          TextField(
            autofocus: true,
            onChanged: (v) => setState(() => _name = v),
            style: GoogleFonts.inter(fontSize: 18),
            decoration: InputDecoration(
              hintText: 'Enter your name',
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
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              prefixIcon: const Icon(Icons.person_outline, color: AppColors.primary),
            ),
            onSubmitted: (_) {
              if (_isPageValid()) _handleNext();
            },
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 16),
          if (_name.trim().length >= 2)
            Text(
              'Nice to meet you, $_name! 🌸',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ).animate().fadeIn(),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final isValid = _isPageValid();
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: List.generate(4, (index) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: _currentPage == index ? 24 : 8,
                height: 8,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: _currentPage == index 
                      ? AppColors.primary 
                      : AppColors.primary.withValues(alpha: 0.2),
                ),
              );
            }),
          ),
          
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: ElevatedButton(
              onPressed: isValid ? _handleNext : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.3),
                elevation: isValid ? 4 : 0,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _currentPage == 3 ? 'Get Started' : 'Next',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                  if (_currentPage == 3) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward, size: 18),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
