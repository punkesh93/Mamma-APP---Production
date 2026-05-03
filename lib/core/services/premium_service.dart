import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage premium/trial status with SharedPreferences (no backend required).
class PremiumService {
  static const String _trialStartKey = 'trial_start';
  static const String _trialEndKey = 'trial_end';
  static const String _premiumKey = 'is_premium';
  static const String _trialDurationDays = 'trial_duration_days';
  
  /// Duration of free trial in days
  static const int defaultTrialDays = 14;

  /// Activate a new 14-day trial
  static Future<bool> activateTrial() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final end = now.add(const Duration(days: defaultTrialDays));
    
    await prefs.setInt(_trialStartKey, now.millisecondsSinceEpoch);
    await prefs.setInt(_trialEndKey, end.millisecondsSinceEpoch);
    await prefs.setInt(_trialDurationDays, defaultTrialDays);
    await prefs.setBool(_premiumKey, true);
    
    debugPrint('✅ Trial activated until ${end.toIso8601String()}');
    return true;
  }

  /// Check if the user has active premium access (trial or purchased)
  static Future<bool> isPremium() async {
    final prefs = await SharedPreferences.getInstance();
    final trialEnd = prefs.getInt(_trialEndKey);
    final isPremiumFlag = prefs.getBool(_premiumKey) ?? false;
    
    if (isPremiumFlag) {
      if (trialEnd != null) {
        final endDate = DateTime.fromMillisecondsSinceEpoch(trialEnd);
        if (DateTime.now().isAfter(endDate)) {
          debugPrint('Trial expired on ${endDate.toIso8601String()}');
          return false;
        }
      }
      return true;
    }
    return false;
  }

  /// Check if user has active premium and show paywall if not
  static Future<bool> checkPremiumAndShowPaywall(BuildContext context, {String? source}) async {
    final hasPremium = await isPremium();
    if (!hasPremium) {
      // Navigate to paywall using the current navigator context
      // Note: caller should handle navigation since we may not have router access
      return false;
    }
    return true;
  }

  /// Get remaining trial days
  static Future<int> getRemainingTrialDays() async {
    final prefs = await SharedPreferences.getInstance();
    final trialEnd = prefs.getInt(_trialEndKey);
    
    if (trialEnd == null) return 0;
    
    final endDate = DateTime.fromMillisecondsSinceEpoch(trialEnd);
    final remaining = endDate.difference(DateTime.now()).inDays;
    return remaining > 0 ? remaining : 0;
  }

  /// Get trial end date string
  static Future<String?> getTrialEndDate() async {
    final prefs = await SharedPreferences.getInstance();
    final trialEnd = prefs.getInt(_trialEndKey);
    if (trialEnd == null) return null;
    
    final endDate = DateTime.fromMillisecondsSinceEpoch(trialEnd);
    return endDate.toIso8601String();
  }

  /// Mark user as permanently premium (after successful payment)
  static Future<void> markAsPremium() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_premiumKey, true);
    // Clear trial end to indicate it's a permanent subscription
    await prefs.remove(_trialEndKey);
  }

  /// Revoke premium (for testing or refunds)
  static Future<void> revokePremium() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_premiumKey, false);
  }

  /// Reset all premium data (for testing)
  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_trialStartKey);
    await prefs.remove(_trialEndKey);
    await prefs.remove(_premiumKey);
    await prefs.remove(_trialDurationDays);
  }
}
