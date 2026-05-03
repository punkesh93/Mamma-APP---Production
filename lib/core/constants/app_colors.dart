import 'package:flutter/material.dart';

class AppColors {
  // Prega AI Core Colors
  static const Color primary = Color(0xFF6BC4B8);
  static const Color accent = Color(0xFFFF8A7A);
  
  // Light Mode
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF7F9F9);
  static const Color textPrimary = Color(0xFF2E2E2E);
  static const Color textSecondary = Color(0xFFA0AEC0);
  
  // Dark Mode
  static const Color darkBg = Color(0xFF1A1F23);
  static const Color darkCard = Color(0xFF252B31);
  static const Color textPremium = Color(0xFFE8ECEF);
  static const Color textPremiumMuted = Color(0xFF8A94A6);

  // Status Colors (Brand Aligned)
  static const Color success = Color(0xFF6BC4B8);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color error = Color(0xFFEF4444);
  static const Color border = Color(0xFFE5E7EB);

  // Legacy/Helper tints
  static const Color bloomRose = accent;
  static const Color bloomCream = background;
  static const Color bloomBlush = Color(0xFFFFF1F2); 
  static const Color rose = accent;
  static const Color roseAccent = accent;
  static const Color teal = primary;
  static const Color amber = Color(0xFFBA7517);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, accent],
  );

  static final BoxShadow cardShadow = BoxShadow(
    color: const Color(0x0A000000), // 0.04 opacity
    blurRadius: 16,
    offset: const Offset(0, 4),
  );

  static final BoxShadow floatingButtonShadow = BoxShadow(
    color: accent.withValues(alpha: 0.25), 
    blurRadius: 20,
    offset: const Offset(0, 8),
  );

  // Missing constants required for build stability
  static const Color primaryDark = Color(0xFF5AB4A8); // Darker mint
  static const Color roseTintBg = Color(0xFFFFF1F2); // Light blush
  static const Color roseTintFg = accent; // Coral
  static const Color card = surface;
}

