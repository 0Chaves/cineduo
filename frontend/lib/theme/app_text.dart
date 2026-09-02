import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Helpers de tipografia: 'Plus Jakarta Sans' para títulos/display
/// (font-display no projeto original) e 'Inter' para o corpo do texto.
class AppText {
  static TextStyle display({
    required Color color,
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w800,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle body({
    required Color color,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    double? letterSpacing,
    double? height,
    FontStyle? fontStyle,
  }) {
    return GoogleFonts.inter(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      fontStyle: fontStyle,
    );
  }
}
