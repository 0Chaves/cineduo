import 'package:flutter/material.dart';
import '../state/app_state.dart';

/// Paleta de cores do CineDuo, extraída do design original em React/Tailwind.
/// Duas variações: "noir" (padrão, tons de preto/vermelho) e "blush" (tons
/// de vinho/rosa).
class AppColors {
  final Color background;
  final Color surface; // cards, header
  final Color surfaceAlt; // inputs, pills não selecionadas
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary; // bab8b7
  final Color textMuted; // 737272
  final Color accent; // e50914
  final Color accentPressed; // c0000c
  final Color accentSoft; // ffb4aa
  final Color danger;

  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentPressed,
    required this.accentSoft,
    required this.danger,
  });

  static const noir = AppColors(
    background: Color(0xFF121414),
    surface: Color(0xFF1A1C1C),
    surfaceAlt: Color(0xFF1E2020),
    border: Color(0xFF282A2B),
    borderStrong: Color(0xFF333535),
    textPrimary: Color(0xFFE2E2E2),
    textSecondary: Color(0xFFBAB8B7),
    textMuted: Color(0xFF737272),
    accent: Color(0xFFE50914),
    accentPressed: Color(0xFFC0000C),
    accentSoft: Color(0xFFFFB4AA),
    danger: Color(0xFFE50914),
  );

  static const blush = AppColors(
    background: Color(0xFF181214),
    surface: Color(0xFF221A1D),
    surfaceAlt: Color(0xFF261D20),
    border: Color(0xFF33262A),
    borderStrong: Color(0xFF3F2E32),
    textPrimary: Color(0xFFF5E6E8),
    textSecondary: Color(0xFFD9BFC3),
    textMuted: Color(0xFF9C8286),
    accent: Color(0xFFE50914),
    accentPressed: Color(0xFFC0000C),
    accentSoft: Color(0xFFFFB4AA),
    danger: Color(0xFFE50914),
  );

  static AppColors of(AppThemeMode mode) => mode == AppThemeMode.noir ? noir : blush;
}
