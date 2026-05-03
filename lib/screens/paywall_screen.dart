import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:prega_ai/core/constants/app_colors.dart';
import 'package:prega_ai/core/constants/app_components.dart';
import 'package:prega_ai/core/services/subscription_service.dart';
import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';

class PaywallScreen extends StatefulWidget {
  final String? source;
  const PaywallScreen({super.key, this.source});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen>
    with SingleTickerProviderStateMixin {
  int _selectedPlan = 1; // Default to 6-month
  bool _isTrialLoading = false;

  late AnimationController _animController;

  static const List<Map<String, dynamic>> _plans = [
    {
      'name': 'Monthly',
      'months': 1,
      'monthlyPrice': 5.00,
      'annualDiscount': false,
    },
    {
      'name': '6 Months',
      'months': 6,
      'monthlyPrice': 3.50,
      'annualDiscount': true,
      'badge': 'Most Popular',
    },
    {
      'name': 'Lifetime',
      'months': -1,
      'monthlyPrice': 0,
      'totalPrice': 99.00,
      'annualDiscount': false,
      'badge': 'Best Value',
    },
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String get _currency => _isIndia ? '₹' : '\$';
  String get _monthlySuffix => _isIndia ? '/mo' : '/mo';
  
  bool get _isIndia {
    try {
      return !kIsWeb && Platform.localeName.contains('IN');
    } catch (e) {
      return false;
    }
  }

  void _startTrial() {
    HapticFeedback.mediumImpact();
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildTrialConfirmationSheet(),
    );
  }

  Widget _buildTrialConfirmationSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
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
            const SizedBox(height: 24),
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('🎁', style: TextStyle(fontSize: 40)),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '14 Days Free Trial',
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Unlock all premium features for 14 days. Cancel anytime before the trial ends and you won\'t be charged.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: isDark ? Colors.white60 : Colors.black54,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            _buildFeatureRow('AI Chat Assistant', Icons.chat_bubble_outline),
            _buildFeatureRow('Personalized Nutrition', Icons.restaurant_menu),
            _buildFeatureRow('Weekly Baby Insights', Icons.baby_changing_station),
            _buildFeatureRow('Wellness Tracking', Icons.spa),
            _buildFeatureRow('Partner Connect', Icons.favorite_outline),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await _activateTrial();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                ),
                child: Text(
                  'Start Free Trial',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No charges during trial. Cancel anytime.',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black38,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureRow(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Text(
            text,
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          const Icon(Icons.check_circle, color: AppColors.success, size: 20),
        ],
      ),
    );
  }

  Future<void> _activateTrial() async {
    setState(() => _isTrialLoading = true);
    HapticFeedback.mediumImpact();

    try {
      final subscriptionService = SubscriptionService();
      await subscriptionService.activateTrial();
      
      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isTrialLoading = false);
    }
  }

  Future<void> _subscribe() async {
    setState(() => _isTrialLoading = true);
    HapticFeedback.mediumImpact();

    try {
      final subscriptionService = SubscriptionService();
      await subscriptionService.buySubscription(
        isIndia: _isIndia,
        planIndex: _selectedPlan,
      );
      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isTrialLoading = false);
    }
  }

  void _restorePurchases() async {
    setState(() => _isTrialLoading = true);
    HapticFeedback.mediumImpact();

    try {
      final subscriptionService = SubscriptionService();
      await subscriptionService.restorePurchases();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Purchases restored successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Restore error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isTrialLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1F23) : const Color(0xFFFFF8F5),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, size: 24),
                    onPressed: () => context.pop(),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, color: AppColors.accent, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '14 Days Free',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              
              // Title
              Text(
                'Unlock Everything',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF1A1A3E),
                ),
              ).animate().fadeIn().slideY(begin: 0.2, end: 0),
              
              const SizedBox(height: 8),
              
              Text(
                'Get AI-powered guidance, personalized nutrition plans, and partner features throughout your pregnancy journey.',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: isDark ? Colors.white60 : Colors.black54,
                  height: 1.5,
                ),
              ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2, end: 0),
              
              const SizedBox(height: 32),
              
              // Features
              _buildFeatureGrid(isDark).animate().fadeIn(delay: 200.ms),
              
              const SizedBox(height: 32),
              
              // Pricing Plans
              Text(
                'Choose Your Plan',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF1A1A3E),
                ),
              ),
              const SizedBox(height: 16),
              
              ...List.generate(_plans.length, (index) {
                return _buildPlanCard(index, isDark)
                    .animate()
                    .fadeIn(delay: Duration(milliseconds: 250 + index * 100))
                    .slideX(begin: 0.1, end: 0);
              }),
              
              const SizedBox(height: 24),
              
              // CTA Buttons
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isTrialLoading ? null : _startTrial,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 2,
                  ),
                  child: _isTrialLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Start 14-Day Free Trial',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'No credit card required',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                ),
              ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.2, end: 0),
              
              const SizedBox(height: 12),
              
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _isTrialLoading ? null : _subscribe,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Subscribe Now',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 700.ms),
              
              const SizedBox(height: 16),
              
              // Restore + Legal
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: _restorePurchases,
                    child: Text(
                      'Restore Purchases',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ),
                  Text(
                    '  |  ',
                    style: GoogleFonts.inter(color: Colors.grey),
                  ),
                  TextButton(
                    onPressed: () {
                      // Open privacy policy
                    },
                    child: Text(
                      'Privacy',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 8),
              
              Center(
                child: Text(
                  'Secure payment powered by ${_isIndia ? 'Razorpay' : 'PayPal'}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: isDark ? Colors.white30 : Colors.black.withValues(alpha: 0.3),
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureGrid(bool isDark) {
    final features = [
      {'icon': Icons.chat_bubble_outline, 'label': 'AI Chat'},
      {'icon': Icons.restaurant_menu, 'label': 'Nutrition'},
      {'icon': Icons.baby_changing_station, 'label': 'Baby Size'},
      {'icon': Icons.spa, 'label': 'Wellness'},
      {'icon': Icons.favorite_outline, 'label': 'Partner'},
      {'icon': Icons.local_offer, 'label': 'Deals'},
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: features.map((f) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? Colors.white10 : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.1),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(f['icon'] as IconData, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                f['label'] as String,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPlanCard(int index, bool isDark) {
    final plan = _plans[index];
    final isSelected = _selectedPlan == index;
    final isPopular = plan['badge'] == 'Most Popular';
    final isLifetime = plan['months'] == -1;
    
    final double displayPrice = _isIndia 
        ? (isLifetime ? plan['totalPrice'] as double : plan['monthlyPrice'] as double) * 83
        : (isLifetime ? plan['totalPrice'] as double : plan['monthlyPrice'] as double);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedPlan = index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1)
              : (isDark ? Colors.white10 : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          plan['name'] as String,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        if (plan['badge'] != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isPopular ? AppColors.accent : AppColors.success,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              plan['badge'] as String,
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (!isLifetime)
                      Text(
                        'Billed every ${plan['months']} month${(plan['months'] as int) > 1 ? 's' : ''}',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isLifetime
                          ? '${_isIndia ? '₹' : '\$'}${displayPrice.toStringAsFixed(0)}'
                          : '${_isIndia ? '₹' : '\$'}${displayPrice.toStringAsFixed(0)}$_monthlySuffix',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    if (isPopular)
                      Text(
                        '30% savings',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppColors.success,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
