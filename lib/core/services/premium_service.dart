import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user_model.dart';
import 'firestore_service.dart';

class PremiumService {
  static final PremiumService _instance = PremiumService._internal();
  factory PremiumService() => _instance;
  PremiumService._internal();

  final FirestoreService _firestoreService = FirestoreService();

  /// Constants for limits
  static const int freeAiDailyLimit = 3;

  /// Checks if the user is currently premium
  bool isPremium(UserModel? user) {
    if (user == null) return false;
    
    // Explicit premium flag or plan type
    if (user.isPremium == true || user.plan == 'premium') {
      // Check for expiry if available
      if (user.subscriptionExpiryDate != null) {
        final expiry = DateTime.tryParse(user.subscriptionExpiryDate!);
        if (expiry != null && expiry.isBefore(DateTime.now())) {
          return false;
        }
      }
      return true;
    }

    // Check for 7-day trial period if applicable
    if (user.trialStartDate != null) {
      final trialStart = DateTime.tryParse(user.trialStartDate!);
      if (trialStart != null) {
        final trialEnd = trialStart.add(const Duration(days: 7));
        if (trialEnd.isAfter(DateTime.now())) {
          return true; // Trialing users are considered premium
        }
      }
    }

    return false;
  }

  /// Checks if a free user can still use AI features today
  bool canUseAi(UserModel? user) {
    if (user == null) return false;
    if (isPremium(user)) return true;

    final now = DateTime.now();
    final today = "${now.year}-${now.month}-${now.day}";

    // If never used or used on a different day, reset applies
    if (user.lastAiUsageDate != today) {
      return true;
    }

    // Otherwise check daily limit
    return (user.aiUsageCount ?? 0) < freeAiDailyLimit;
  }

  /// Unlocks premium status across Firestore and local storage
  Future<void> unlockPremium({
    required UserModel user,
    required String planId,
    required String provider,
  }) async {
    final now = DateTime.now();
    // Monthly (30 days) or Yearly (365 days)
    final duration = planId == 'yearly' ? const Duration(days: 365) : const Duration(days: 30);
    final expiry = now.add(duration);

    final updatedUser = user.copyWith(
      isPremium: true,
      plan: 'premium',
      subscriptionType: planId,
      paymentProvider: provider,
      subscriptionExpiryDate: expiry.toIso8601String(),
    );

    // 1. Update Firestore
    await _firestoreService.createUser(updatedUser);

    // 2. Update SharedPreferences for offline speed
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_premium', true);
    await prefs.setString('premium_plan', planId);
    await prefs.setString('premium_expiry', expiry.toIso8601String());
  }

  /// Syncs local premium status on startup
  Future<void> syncLocalPremiumState(UserModel? user) async {
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_premium', isPremium(user));
  }
}
