import 'package:material_ui/material_ui.dart';

/// "Sıcak & Klasik Ahşap" (Warm Wood & Parchment) visual design system.
class WoodTheme {
  // Walnut wood tones
  static const Color walnutDark = Color(0xFF3E2514);
  static const Color walnut = Color(0xFF5A371E);
  static const Color walnutLight = Color(0xFF7B4F2E);

  // Oak / letter tile tones
  static const Color oakLight = Color(0xFFF3DEC0);
  static const Color oakMid = Color(0xFFE5C493);
  static const Color oakDark = Color(0xFFCBA067);
  static const Color oakEdge = Color(0xFFA97B44);

  // Parchment / paper tones
  static const Color parchmentLight = Color(0xFFFAF4E8);
  static const Color parchment = Color(0xFFF3E8D2);
  static const Color parchmentDark = Color(0xFFE4D3B3);

  // Brass & gold accents
  static const Color brassLight = Color(0xFFEAC776);
  static const Color brass = Color(0xFFC7963E);
  static const Color brassDark = Color(0xFF8C621E);
  static const Color goldGlow = Color(0xFFFFCA58);

  // Ink / typography
  static const Color inkDark = Color(0xFF3A2212);
  static const Color inkMuted = Color(0xFF73553C);

  // Semantic colors (warm-tuned so they harmonize with wood & parchment)
  static const Color crimsonError = Color(0xFFC0392B);
  static const Color crimsonSoft = Color(0xFFFADBD8);
  static const Color forestSuccess = Color(0xFF2E7D4F);
  static const Color forestSoft = Color(0xFFD9EFE1);

  static ThemeData get materialTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: walnutDark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: walnut,
        primary: walnut,
        secondary: brass,
        surface: parchment,
        error: crimsonError,
      ),
      fontFamily: 'Georgia',
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: inkDark,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
        titleLarge: TextStyle(
          color: inkDark,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: inkDark,
          fontWeight: FontWeight.w700,
        ),
        bodyMedium: TextStyle(
          color: inkDark,
          fontFamily: 'sans-serif',
        ),
        bodySmall: TextStyle(
          color: inkMuted,
          fontFamily: 'sans-serif',
        ),
      ),
    );
  }
}
