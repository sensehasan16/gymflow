import 'package:flutter/material.dart';

/// Palet warna resmi GymFlow sesuai PRD bagian 7.1.
class AppColors {
  AppColors._();

  // Warna inti PRD 7.1
  static const Color background = Color(0xFF0B132B);
  static const Color card = Color(0xFF1C2541);
  static const Color secondarySurface = Color(0xFF3A506B);
  static const Color accentCyan = Color(0xFF5BC0DE);
  static const Color primaryButton = Color(0xFFD97706);
  static const Color accentWarm = Color(0xFFF4D6B0);

  // Warna teks
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textOnPrimary = Color(0xFF0B132B);

  // Warna status (selalu dipasangkan dengan teks status)
  static const Color success = Color(0xFF22C55E);
  static const Color danger = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  // Garis batas halus untuk kartu solid
  static const Color border = Color(0xFF2B385C);
}
