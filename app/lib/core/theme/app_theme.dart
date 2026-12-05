import 'package:flutter/material.dart';

/// App-specific color tokens that sit on top of [ColorScheme].
///
/// See docs/DESIGN.md §10 for the palette.
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.listening,
    required this.reading,
    required this.correct,
    required this.wrong,
  });

  /// Accent for listening parts (P1–P4).
  final Color listening;

  /// Accent for reading parts (P5–P7).
  final Color reading;

  /// Correct answers. Always pair with an icon, never color alone.
  final Color correct;

  /// Wrong answers. Always pair with an icon, never color alone.
  final Color wrong;

  @override
  AppTokens copyWith({
    Color? listening,
    Color? reading,
    Color? correct,
    Color? wrong,
  }) =>
      AppTokens(
        listening: listening ?? this.listening,
        reading: reading ?? this.reading,
        correct: correct ?? this.correct,
        wrong: wrong ?? this.wrong,
      );

  @override
  AppTokens lerp(AppTokens? other, double t) => other == null
      ? this
      : AppTokens(
          listening: Color.lerp(listening, other.listening, t)!,
          reading: Color.lerp(reading, other.reading, t)!,
          correct: Color.lerp(correct, other.correct, t)!,
          wrong: Color.lerp(wrong, other.wrong, t)!,
        );
}

extension AppTokensX on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}

abstract final class AppTheme {
  static ThemeData light() => _base(_lightScheme, const AppTokens(
        listening: Color(0xFF0D9488),
        reading: Color(0xFFD97706),
        correct: Color(0xFF16A34A),
        wrong: Color(0xFFDC2626),
      ));

  static ThemeData dark() => _base(_darkScheme, const AppTokens(
        listening: Color(0xFF2DD4BF),
        reading: Color(0xFFFBBF24),
        correct: Color(0xFF4ADE80),
        wrong: Color(0xFFF87171),
      ));

  static const _lightScheme = ColorScheme.light(
    primary: Color(0xFF4F46E5),
    secondary: Color(0xFF0D9488),
    surface: Colors.white,
    onSurface: Color(0xFF0F172A),
    error: Color(0xFFDC2626),
  );

  static const _darkScheme = ColorScheme.dark(
    primary: Color(0xFF818CF8),
    secondary: Color(0xFF2DD4BF),
    surface: Color(0xFF1E293B),
    onSurface: Color(0xFFF1F5F8),
    error: Color(0xFFF87171),
  );

  static ThemeData _base(ColorScheme scheme, AppTokens tokens) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'BeVietnamPro',
      scaffoldBackgroundColor:
          scheme.brightness == Brightness.light ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
      extensions: [tokens],
      cardTheme: const CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: Color(0x1A0F172A)),
        ),
      ),
    );
  }
}
