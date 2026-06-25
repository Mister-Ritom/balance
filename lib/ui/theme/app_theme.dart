import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color background = Color(0xFFF8F9FA);
  static const Color onBackground = Color(0xFF191C1D);

  // lumina_pastel/DESIGN.md primary (deep blue)
  static const Color primary = Color(0xFF021A54);
  static const Color onPrimary = Colors.white;

  // Pastels
  static const Color peach = Color(0xFFF0A08E);
  static const Color ocean = Color(0xFF90CAF9);

  // Surfaces
  static const Color surface = background;
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF3F4F5);
  static const Color surfaceContainerHigh = Color(0xFFE7E8E9);
  static const Color surfaceContainerHighest = Color(0xFFE1E3E4);
  static const Color surfaceDim = Color(0xFFD9DADB);

  static const Color onSurfaceVariant = Color(0xFF5D4037); // soft brown-ish used in stitch
  static const Color outlineVariant = Color(0xFFE7BDB1);

  // Radii (match tailwind config: xl=3rem, full=9999px)
  static const double rDefault = 16;
  static const double rLg = 32;
  static const double rXl = 48;
  static const double rFull = 9999;

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.light(
        primary: primary,
        onPrimary: onPrimary,
        surface: surface,
        onSurface: onBackground,
      ),
    );

    final headline = GoogleFonts.plusJakartaSansTextTheme(base.textTheme);
    final body = GoogleFonts.manropeTextTheme(headline);

    return base.copyWith(
      textTheme: body.copyWith(
        displayLarge: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w800,
          fontSize: 72,
          height: 1.0,
          letterSpacing: -1.5,
          color: onBackground,
        ),
      ),
    );
  }
}

