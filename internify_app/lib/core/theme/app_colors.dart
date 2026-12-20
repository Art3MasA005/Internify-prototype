import 'package:flutter/material.dart';

/// Brand palette (same colours as the website).
abstract final class AppColors {
  static const primary = Color(0xFF6C5CE7);
  static const primaryDark = Color(0xFF5846D6);
  static const primaryLight = Color(0xFFF1EFFF);
  static const primarySoft = Color(0xFFDDD8FF);

  static const ink = Color(0xFF14142B);
  static const text = Color(0xFF23233F);
  static const muted = Color(0xFF6A6A85);
  static const background = Color(0xFFF7F7FC);
  static const surface = Colors.white;
  static const border = Color(0xFFECECF5);

  static const success = Color(0xFF00B894);
  static const successBg = Color(0xFFE6FBF5);
  static const successFg = Color(0xFF007A5E);
  static const warning = Color(0xFFE1A100);
  static const warningBg = Color(0xFFFFF3CD);
  static const warningFg = Color(0xFF8A6400);
  static const danger = Color(0xFFE74C3C);
  static const dangerBg = Color(0xFFFDECEA);
  static const dangerFg = Color(0xFFB53A2C);
  static const star = Color(0xFFF5A623);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF5A49D8), Color(0xFF8B7BF5)],
  );

  /// Distinct colours for company / student avatars, picked from the id.
  static const avatars = [
    Color(0xFFFF7675), Color(0xFF6C5CE7), Color(0xFF00B894),
    Color(0xFFE1A100), Color(0xFF0984E3), Color(0xFFE17055),
  ];

  static Color avatarFor(String id) => avatars[id.codeUnits.fold<int>(0, (a, c) => a + c) % avatars.length];

  /// Soft card shadow.
  static const cardShadow = [
    BoxShadow(color: Color(0x0F14142B), blurRadius: 18, offset: Offset(0, 6)),
    BoxShadow(color: Color(0x0A14142B), blurRadius: 2, offset: Offset(0, 1)),
  ];
}
