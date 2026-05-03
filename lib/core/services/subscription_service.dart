import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SubscriptionService {
  static const String _trialStartKey = 'trial_start';
  static const String _trialEndKey = 'trial_end';
  static const String _isPremiumKey = 'is_premium';
  static const String _subscriptionPlanKey = 'sub_plan';
  
  static const int trialDurationDays = 14;

  Future<void> activateTrial() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final end = now.add(const Duration(days: trialDurationDays));
    
    await prefs.setInt(_trialStartKey, now.millisecondsSinceEpoch);
    await prefs.setInt(_trialEndKey, end.millisecondsSinceEpoch);
    await prefs.setBool(_isPremiumKey, true);
    
    debugPrint('Trial activated: $now -> $end');
  }

  Future<bool> isPremium() async {
    final prefs = await SharedPreferences.getInstance();
    final isPremium = prefs.getBool(_isPremiumKey) ?? false;
    final trialEnd = prefs.getInt(_trialEndKey);
    
    if (!isPremium) return false;
    
    // If no trial end, it's a permanent subscription
    if (trialEnd == null) return true;
    
    final endDate = DateTime.fromMillisecondsSinceEpoch(trialEnd);
    if (DateTime.now().isAfter(endDate)) {
      debugPrint('Trial expired');
      return false;
    }
    
    return true;
  }

  Future<int> getRemainingTrialDays() async {
    final prefs = await SharedPreferences.getInstance();
    final trialEnd = prefs.getInt(_trialEndKey);
    if (trialEnd == null) return 0;
    
    final endDate = DateTime.fromMillisecondsSinceEpoch(trialEnd);
    final remaining = endDate.difference(DateTime.now()).inDays;
    return remaining > 0 ? remaining : 0;
  }

  Future<Map<String, dynamic>?> getSubscriptionDetails() async {
    final prefs = await SharedPreferences.getInstance();
    final isPremium = prefs.getBool(_isPremiumKey) ?? false;
    final trialEnd = prefs.getInt(_trialEndKey);
    final trialStart = prefs.getInt(_trialStartKey);
    final plan = prefs.getString(_subscriptionPlanKey);
    
    if (!isPremium) return null;
    
    return {
      'isPremium': true,
      'trialStart': trialStart != null ? DateTime.fromMillisecondsSinceEpoch(trialStart).toIso8601String() : null,
      'trialEnd': trialEnd != null ? DateTime.fromMillisecondsSinceEpoch(trialEnd).toIso8601String() : null,
      'plan': plan,
      'isTrial': trialEnd != null,
    };
  }

  Future<void> buySubscription({
    required bool isIndia,
    required int planIndex,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Store subscription details
    final plans = ['monthly', '6months', 'lifetime'];
    await prefs.setString(_subscriptionPlanKey, plans[planIndex]);
    await prefs.setBool(_isPremiumKey, true);
    // Remove trial end to mark as permanent premium
    await prefs.remove(_trialEndKey);
    
    debugPrint('Subscription purchased: ${plans[planIndex]}, isIndia: $isIndia');
  }

  Future<void> restorePurchases() async {
    final prefs = await SharedPreferences.getInstance();
    // In a real app, this would verify with app store
    // For now, we'll check if there's any stored subscription
    final plan = prefs.getString(_subscriptionPlanKey);
    if (plan != null) {
      await prefs.setBool(_isPremiumKey, true);
      await prefs.remove(_trialEndKey);
    }
  }

  Future<void> cancelSubscription() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isPremiumKey, false);
    await prefs.remove(_trialEndKey);
    await prefs.remove(_subscriptionPlanKey);
  }

  static Future<bool> checkPremiumAccess(BuildContext context) async {
    final service = SubscriptionService();
    final hasPremium = await service.isPremium();
    
    if (!hasPremium) {
      // Navigate to paywall
      if (context.mounted) {
        context.push('/paywall');
      }
      return false;
    }
    return true;
  }
}
