import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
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

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Data
  String _name = '';
  String _selectedCountry = 'United States';
  DateTime? _dueDate;

  final List<String> _countries = ['India', 'United States', 'UK', 'Other'];

  @override
  void initState() {
    super.initState();
    _detectLocale();
  }

  void _detectLocale() {
    try {
      final String locale = kIsWeb ? 'en_US' : Platform.localeName;
      if (locale.contains('IN')) {
        setState(() => _selectedCountry = 'India');
      } else if (locale.contains('GB')) {
        setState(() => _selectedCountry = 'UK');
      }
    } catch (e) {
      debugPrint("Error detecting locale: $e");
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool _isPageValid() {
    switch (_currentPage) {
      case 0:
        return true;
      case 1:
        return _selectedCountry.isNotEmpty;
      case 2:
        return _dueDate != null;
      case 3:
        return _name.trim().length >= 2;
      default:
        return false;
    }
  }

  Future<void> _handleNext() async {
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
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('country', _selectedCountry);
    await prefs.setString('name', _name);
    if (_dueDate != null) {
      await prefs.setString('dueDate', _dueDate!.toIso8601String());
    }
    await prefs.setBool('onboardingComplete', true);

    if (mounted) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.firebaseUser != null && auth.userData != null) {
        final updatedUser = auth.userData!.copyWith(
          name: _name,
          country: _selectedCountry,
          region: _selectedCountry == 'India' ? 'IN' : 'US',
          onboardingComplete: true,
          dueDate: _dueDate?.toIso8601String(),
        );
        
        // Manual Map for extra fields not in copyWith
        final Map<String, dynamic> extraData = {
          'name': _name,
          'country': _selectedCountry,
          'onboardingComplete': true,
          'dueDate': _dueDate?.toIso8601String(),
          'region': _selectedCountry == 'India' ? 'IN' : 'US',
        };
        
        // We'll use saveUserData or a direct firestore call if needed
        // AuthProvider.saveUserData uses user.toJson()
        await auth.saveUserData(updatedUser); 
        // We should also update the extra fields that might not be in the model but are in JSON
        // Actually, the model now has onboardingComplete.
      }
      
      if (mounted) {
        context.go('/');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1F23) : Colors.white,
      appBar: _currentPage > 0
          ? AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: Icon(Icons.arrow_back_ios_new, color: isDark ? Colors.white70 : Colors.black87),
                onPressed: _handleBack,
              ),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                children: [
                  _buildWelcomePage(),
                  _buildCountryPage(),
                  _buildDueDatePage(),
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
          SvgPicture.asset(
            'assets/logo.svg',
            height: 120,
            placeholderBuilder: (context) => const CircularProgressIndicator(),
          ),
          const SizedBox(height: 48),
          Text(
            'Welcome to Prega AI',
            style: GoogleFonts.poppins(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            'Empowering your pregnancy journey with AI-driven insights, personalized nutrition, and expert care.',
            style: GoogleFonts.inter(
              fontSize: 16,
              color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black54,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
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
            'Choose your region',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This helps us personalize your nutrition plans and currency.',
            style: GoogleFonts.inter(color: isDark ? Colors.white60 : Colors.black54),
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.grey[100],
              borderRadius: BorderRadius.circular(16),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedCountry,
                isExpanded: true,
                onChanged: (String? newValue) {
                  if (newValue != null) setState(() => _selectedCountry = newValue);
                },
                items: _countries.map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value, style: GoogleFonts.inter()),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDueDatePage() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Due Date',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'We use this to track your baby\'s growth week by week.',
            style: GoogleFonts.inter(color: isDark ? Colors.white60 : Colors.black54),
          ),
          const SizedBox(height: 32),
          GestureDetector(
            onTap: () async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime.now().subtract(const Duration(days: 280)),
                lastDate: DateTime.now().add(const Duration(days: 280)),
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
              if (picked != null) setState(() => _dueDate = picked);
            },
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _dueDate != null ? AppColors.primary : Colors.transparent),
              ),
              child: Row(
                children: [
                   Icon(Icons.calendar_today, color: _dueDate != null ? AppColors.primary : Colors.grey),
                   const SizedBox(width: 16),
                   Text(
                     _dueDate == null 
                      ? 'Select Date' 
                      : DateFormat('MMM dd, yyyy').format(_dueDate!),
                     style: GoogleFonts.inter(
                       fontSize: 18,
                       fontWeight: _dueDate != null ? FontWeight.w600 : FontWeight.normal,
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

  Widget _buildNamePage() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What is your name?',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'We\'d love to know what to call you.',
            style: GoogleFonts.inter(color: isDark ? Colors.white60 : Colors.black54),
          ),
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
            ),
            onSubmitted: (_) {
              if (_isPageValid()) _handleNext();
            },
          ),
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
          // Indicators
          Row(
            children: List.generate(4, (index) {
              return Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _currentPage == index 
                      ? AppColors.primary 
                      : AppColors.primary.withValues(alpha: 0.2),
                ),
              );
            }),
          ),
          
          // Next Button
          ElevatedButton(
            onPressed: isValid ? _handleNext : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.3),
            ),
            child: Text(
              _currentPage == 3 ? 'Finish' : 'Next',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
