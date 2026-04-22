import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';
import 'package:prega_ai/providers/auth_provider.dart';
import 'package:prega_ai/core/services/subscription_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prega_ai/core/services/razorpay_service.dart';
import 'package:prega_ai/core/services/analytics_service.dart';
import 'package:prega_ai/core/services/premium_service.dart';
import 'package:prega_ai/core/constants/app_colors.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String _selectedPlan = 'yearly';
  bool _isProcessing = false;
  String? _successPlan;
  final SubscriptionService _subscriptionService = SubscriptionService();
  final RazorpayService _razorpayService = RazorpayService();
  final PremiumService _premiumService = PremiumService();
  bool _isIndia = false;

  // Design tokens
  static const _rose = AppColors.accent;
  static const _ink = Color(0xFF1A1A3E);
  static const _mauve = Color(0xFF5C5470);

  @override
  void initState() {
    super.initState();
    _checkRegion();
    _setupRazorpay();
  }

  Future<void> _checkRegion() async {
    final prefs = await SharedPreferences.getInstance();
    final country = prefs.getString('country') ?? 'Other';
    setState(() {
      _isIndia = country == 'India';
    });
    
    final user = context.read<AuthProvider>().userData;
    if (user != null) {
      AnalyticsService.instance.trackPaywallView(user.uid);
    }
  }

  @override
  void dispose() {
    _razorpayService.dispose();
    super.dispose();
  }

  void _setupRazorpay() {
    _razorpayService.onSuccess = (response) {
      debugPrint('Payment Success: ${response.paymentId}');
      _handlePaymentSuccess(_selectedPlan);
    };
    _razorpayService.onFailure = (response) {
      debugPrint('Payment Failure: ${response.code} - ${response.message}');
      _handlePaymentError(response.message ?? 'Payment failed. Please try again.');
    };
    _razorpayService.onExternalWallet = (response) {
      debugPrint('External Wallet Selected: ${response.walletName}');
    };
  }

  Future<void> _handlePaymentSuccess(String planId) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.userData;
    if (user == null) return;

    setState(() => _isProcessing = true);
    try {
      final months = planId == 'monthly' ? 1 : 12;
      
      // Update status via PremiumService for consistency
      await _premiumService.unlockPremium(
        user: user, 
        planId: planId, 
        provider: 'Payment Gateway'
      );

      // Analytics
      AnalyticsService.instance.trackPremiumPurchase(user.uid, amount: planId == 'yearly' ? 79.99 : 7.99, provider: 'Payment Gateway');

      if (!context.mounted) return;
      await auth.reloadUser();
      if (!context.mounted) return;
      
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _successPlan = planId;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment Successful! Welcome to Premium. 🎉'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      _handlePaymentError('Error activating subscription: $e');
    }
  }

  void _handlePaymentError(String message) {
    if (mounted) {
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  List<Map<String, dynamic>> _getPlans() {
    if (_isIndia) {
      return [
        {
          'id': 'monthly',
          'name': 'Premium Monthly',
          'price': '₹499',
          'priceNum': 499,
          'period': '/mo',
          'originalPrice': '₹998',
          'features': ['AI Pregnancy Chat', 'Meal Analysis', 'Wellness Studio'],
        },
        {
          'id': 'yearly',
          'name': 'Premium Yearly',
          'price': '₹3999',
          'priceNum': 3999,
          'period': '/yr',
          'originalPrice': '₹7998',
          'features': ['All Monthly features', 'Partner Mode', 'Doctor Report AI', '20% Savings'],
          'recommended': true,
        },
      ];
    }
    return [
      {
        'id': 'monthly',
        'name': 'Premium Monthly',
        'price': '\$7.9',
        'priceNum': 7.9,
        'period': '/mo',
        'originalPrice': '\$15.8',
        'features': ['AI Pregnancy Chat', 'Meal Analysis', 'Wellness Studio'],
      },
      {
        'id': 'yearly',
        'name': 'Premium Yearly',
        'price': '\$79',
        'priceNum': 79,
        'period': '/yr',
        'originalPrice': '\$158',
        'features': ['All Monthly features', 'Partner Mode', 'Doctor Report AI', '15% Savings'],
        'recommended': true,
      },
    ];
  }

  Future<void> _startCheckout(String planId) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.userData;
    if (user == null) return;

    setState(() => _isProcessing = true);

    try {
      final plan = _getPlans().firstWhere((p) => p['id'] == planId);
      final double price = plan['priceNum'].toDouble();

      if (_isIndia) {
        _razorpayService.openCheckout(
          amount: price,
          contact: '', 
          email: user.email ?? '',
          description: '${plan['name']} Subscription',
        );
      } else {
        // Fallback for non-IN users (PayPal via URL)
        final url = await _subscriptionService.getPayPalUrl(amount: price.toString(), currency: 'USD');
        if (!context.mounted) return;
        await launchUrl(url, mode: LaunchMode.externalApplication);
        
        // Manual verification dialog for PayPal
        if (mounted) {
          _showPayPalWaitDialog(planId);
        }
      }
    } catch (e) {
      _handlePaymentError('Error: ${e.toString()}');
    }
  }

  void _showPayPalWaitDialog(String planId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Payment Initiated'),
        content: const Text('We have opened PayPal in your browser. Once completed, your premium status will update automatically.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
          if (kDebugMode)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _handlePaymentSuccess(planId);
              },
              child: const Text('Simulate Success (Dev)', style: TextStyle(color: _rose)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Note: I'm recreating the full file to ensure everything matches perfectly.
    // I'll reuse the UI code from the previous view_file.
    final auth = Provider.of<AuthProvider>(context);
    final plans = _getPlans();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF121212), const Color(0xFF1A1A3E).withValues(alpha: 0.4)]
                : [const Color(0xFFFAF5F0), const Color(0xFFFFE4E6).withValues(alpha: 0.3)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [_rose, Color(0xFFF48FB1)]),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: _rose.withValues(alpha: 0.4), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('🎉', style: TextStyle(fontSize: 14)),
                          SizedBox(width: 4),
                          Text('50% OFF Launch Offer!', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(color: _rose.withValues(alpha: 0.1), shape: BoxShape.circle),
                      child: const Icon(Icons.flash_on, color: _rose, size: 32),
                    ),
                    const SizedBox(height: 16),
                    Text('Prega AI Premium', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDark ? Colors.white : _ink)),
                    const SizedBox(height: 8),
                    Text('Unlock the full ecosystem for your journey.', style: TextStyle(fontSize: 14, color: isDark ? const Color(0xFFB0A8C0) : _mauve)),
                  ],
                ),
              ),

              // Plans List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: plans.length,
                  itemBuilder: (context, index) {
                    final plan = plans[index];
                    final isSelected = _selectedPlan == plan['id'];
                    final isRecommended = plan['recommended'] == true;

                    return GestureDetector(
                      onTap: () => setState(() => _selectedPlan = plan['id']),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: isSelected ? _rose : (_rose.withValues(alpha: 0.1)), width: isSelected ? 2 : 1),
                          boxShadow: isSelected ? [BoxShadow(color: _rose.withValues(alpha: 0.2), blurRadius: 16, offset: const Offset(0, 4))] : null,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isRecommended)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(color: _rose, borderRadius: BorderRadius.circular(12)),
                                child: const Text('Best Value', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                              ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(plan['name'], style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : _ink)),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Text(plan['originalPrice'], style: const TextStyle(fontSize: 14, color: _mauve, decoration: TextDecoration.lineThrough)),
                                        const SizedBox(width: 8),
                                        Text(plan['price'], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _rose)),
                                        Text(plan['period'], style: TextStyle(fontSize: 14, color: isDark ? const Color(0xFFB0A8C0) : _mauve)),
                                      ],
                                    ),
                                  ],
                                ),
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: isSelected ? _rose : (_rose.withValues(alpha: 0.3)), width: 2),
                                    color: isSelected ? _rose : Colors.transparent,
                                  ),
                                  child: isSelected ? const Icon(CupertinoIcons.check_mark, color: Colors.white, size: 14) : null,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ...List.generate(
                              (plan['features'] as List).length,
                              (i) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    const Icon(CupertinoIcons.check_mark, color: _rose, size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(plan['features'][i], style: TextStyle(fontSize: 13, color: isDark ? const Color(0xFFB0A8C0) : _mauve))),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Payment Section
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 16, offset: const Offset(0, -4))],
                ),
                child: Column(
                  children: [
                    Text(
                      'Selected Plan: ${plans.firstWhere((p) => p['id'] == _selectedPlan)['name']} - ${plans.firstWhere((p) => p['id'] == _selectedPlan)['price']}',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : _ink),
                    ),
                    const SizedBox(height: 16),
                    if (_successPlan != null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(16)),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(CupertinoIcons.check_mark_circled, color: Colors.white),
                            SizedBox(width: 8),
                            Text('Premium Activated! 🎉', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      )
                    else
                      GestureDetector(
                        onTap: _isProcessing ? null : () => _startCheckout(_selectedPlan),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [_rose, Color(0xFFF48FB1)]),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: _rose.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))],
                          ),
                          child: Center(
                            child: _isProcessing
                                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Text(_isIndia ? 'Pay with Razorpay' : 'Pay with PayPal', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (_isIndia)
                      _buildAltPayment(
                        name: 'Pay with PayPal (USD)', 
                        onTap: () => _startCheckout('monthly'), 
                      ),
                    const SizedBox(height: 8),
                    // ── Google Play Placeholder ───────────────────────────
                    /*
                    _buildAltPayment(
                      name: 'Upgrade with Google Play',
                      onTap: () {}, // product_id: mamma_premium_monthly_in
                    ),
                    */
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shield, color: _mauve, size: 14),
                        const SizedBox(width: 4),
                        Text('Secured by ${_isIndia ? 'Razorpay' : 'PayPal'}', style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFFB0A8C0) : _mauve)),
                        const SizedBox(width: 16),
                        const Icon(Icons.public, color: _mauve, size: 14),
                        const SizedBox(width: 4),
                        Text('${_isIndia ? 'India' : 'Global'} Pricing', style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFFB0A8C0) : _mauve)),
                        const SizedBox(width: 16),
                        const Icon(CupertinoIcons.star_fill, color: _mauve, size: 14),
                        const SizedBox(width: 4),
                        Text('Cancel Anytime', style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFFB0A8C0) : _mauve)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAltPayment({required String name, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: _rose.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(name, style: const TextStyle(color: _rose, fontSize: 13, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}
