import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class AnalyticsService {
  static final AnalyticsService instance = AnalyticsService._();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AnalyticsService._();

  /// Logs a general event to Firestore
  Future<void> logEvent(String eventName, {String? userId, Map<String, dynamic>? parameters}) async {
    try {
      final data = {
        'eventName': eventName,
        'userId': userId,
        'timestamp': FieldValue.serverTimestamp(),
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'parameters': parameters ?? {},
      };

      await _firestore.collection('analytics_events').add(data);
      debugPrint('Analytics: Logged $eventName');
    } catch (e) {
      debugPrint('Analytics Error logging $eventName: $e');
    }
  }

  /// Specialized method for tracking daily active users (DAU)
  Future<void> trackAppOpen(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final lastOpen = prefs.getString('last_analytics_open');

    if (lastOpen != today) {
      await logEvent('app_open', userId: userId);
      await prefs.setString('last_analytics_open', today);
    }
  }

  /// Specialized method for tracking onboarding
  Future<void> trackOnboardingStart() async {
    await logEvent('onboarding_started');
  }

  Future<void> trackOnboardingComplete(String userId) async {
    await logEvent('onboarding_complete', userId: userId);
  }

  /// Track feature usage
  Future<void> trackFeatureUsage(String userId, String feature) async {
    await logEvent('feature_usage', userId: userId, parameters: {'feature': feature});
  }

  /// Track conversion
  Future<void> trackPaywallView(String userId) async {
    await logEvent('paywall_viewed', userId: userId);
  }

  Future<void> trackPremiumPurchase(String userId, {required double amount, required String provider}) async {
    await logEvent('premium_purchase', userId: userId, parameters: {
      'amount': amount,
      'provider': provider,
    });
  }
}
