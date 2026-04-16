import 'package:flutter/material.dart';

class AppColors {
  // Figma Core Colors
  static const Color primary = Color(0xFFFF6B81);
  static const Color primaryDark = Color(0xFFE85A70);
  static const Color background = Color(0xFFF6F7FB);
  static const Color card = Color(0xFFFFFFFF);
  
  // Semantic Text Colors
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  
  // Status Colors
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color border = Color(0xFFE5E7EB);

  // Legacy/Helper tints (updated to match new palette)
  static const Color bloomRose = primary;
  static const Color bloomCream = background;
  static const Color bloomBlush = Color(0xFFFFF1F2); // Very light rose for cards/highlights

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, Color(0xFFF87171)],
  );

  static final BoxShadow cardShadow = BoxShadow(
    color: const Color(0x0F000000), // 0.06 opacity
    blurRadius: 12,
    offset: const Offset(0, 4),
  );

  static final BoxShadow floatingButtonShadow = BoxShadow(
    color: const Color(0x1F000000), // 0.12 opacity
    blurRadius: 20,
    offset: const Offset(0, 8),
  );
}

