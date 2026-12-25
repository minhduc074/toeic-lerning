import 'package:flutter/material.dart';

import 'blue_study_theme.dart';

/// App-specific color tokens that sit on top of [ColorScheme].
///
/// Legacy tokens (`listening`, `reading`, `correct`, `wrong`) keep the old
/// palette for the admin app. Learner screens use the Blue Study fields via
/// `AppTheme.learnerLight()/learnerDark()`.
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.listening,
    required this.reading,
    required this.correct,
    required this.wrong,
    required this.bg,
    required this.bgElevated,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.text2,
    required this.text3,
    required this.onAccent,
    required this.primary,
    required this.primaryStrong,
    required this.primarySoft,
    required this.primaryBorder,
    required this.listeningBright,
    required this.listeningSoft,
    required this.listeningBorder,
    required this.readingBright,
    required this.readingSoft,
    required this.readingBorder,
    required this.correctBright,
    required this.correctSoft,
    required this.correctBorder,
    required this.wrongBright,
    required this.wrongSoft,
    required this.wrongBorder,
    required this.warning,
    required this.heroGradient,
    required this.brandMarkGradient,
    required this.focusColor,
  });

  /// Accent for listening parts (P1–P4).
  final Color listening;

  /// Accent for reading parts (P5–P7).
  final Color reading;

  /// Correct answers. Always pair with an icon, never color alone.
  final Color correct;

  /// Wrong answers. Always pair with an icon, never color alone.
  final Color wrong;

  final Color bg;
  final Color bgElevated;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color text2;
  final Color text3;
  final Color onAccent;
  final Color primary;
  final Color primaryStrong;
  final Color primarySoft;
  final Color primaryBorder;
  final Color listeningBright;
  final Color listeningSoft;
  final Color listeningBorder;
  final Color readingBright;
  final Color readingSoft;
  final Color readingBorder;
  final Color correctBright;
  final Color correctSoft;
  final Color correctBorder;
  final Color wrongBright;
  final Color wrongSoft;
  final Color wrongBorder;
  final Color warning;
  final LinearGradient heroGradient;
  final LinearGradient brandMarkGradient;
  final Color focusColor;

  @override
  AppTokens copyWith({
    Color? listening,
    Color? reading,
    Color? correct,
    Color? wrong,
    Color? bg,
    Color? bgElevated,
    Color? surface,
    Color? surface2,
    Color? surface3,
    Color? border,
    Color? borderStrong,
    Color? text,
    Color? text2,
    Color? text3,
    Color? onAccent,
    Color? primary,
    Color? primaryStrong,
    Color? primarySoft,
    Color? primaryBorder,
    Color? listeningBright,
    Color? listeningSoft,
    Color? listeningBorder,
    Color? readingBright,
    Color? readingSoft,
    Color? readingBorder,
    Color? correctBright,
    Color? correctSoft,
    Color? correctBorder,
    Color? wrongBright,
    Color? wrongSoft,
    Color? wrongBorder,
    Color? warning,
    LinearGradient? heroGradient,
    LinearGradient? brandMarkGradient,
    Color? focusColor,
  }) => AppTokens(
    listening: listening ?? this.listening,
    reading: reading ?? this.reading,
    correct: correct ?? this.correct,
    wrong: wrong ?? this.wrong,
    bg: bg ?? this.bg,
    bgElevated: bgElevated ?? this.bgElevated,
    surface: surface ?? this.surface,
    surface2: surface2 ?? this.surface2,
    surface3: surface3 ?? this.surface3,
    border: border ?? this.border,
    borderStrong: borderStrong ?? this.borderStrong,
    text: text ?? this.text,
    text2: text2 ?? this.text2,
    text3: text3 ?? this.text3,
    onAccent: onAccent ?? this.onAccent,
    primary: primary ?? this.primary,
    primaryStrong: primaryStrong ?? this.primaryStrong,
    primarySoft: primarySoft ?? this.primarySoft,
    primaryBorder: primaryBorder ?? this.primaryBorder,
    listeningBright: listeningBright ?? this.listeningBright,
    listeningSoft: listeningSoft ?? this.listeningSoft,
    listeningBorder: listeningBorder ?? this.listeningBorder,
    readingBright: readingBright ?? this.readingBright,
    readingSoft: readingSoft ?? this.readingSoft,
    readingBorder: readingBorder ?? this.readingBorder,
    correctBright: correctBright ?? this.correctBright,
    correctSoft: correctSoft ?? this.correctSoft,
    correctBorder: correctBorder ?? this.correctBorder,
    wrongBright: wrongBright ?? this.wrongBright,
    wrongSoft: wrongSoft ?? this.wrongSoft,
    wrongBorder: wrongBorder ?? this.wrongBorder,
    warning: warning ?? this.warning,
    heroGradient: heroGradient ?? this.heroGradient,
    brandMarkGradient: brandMarkGradient ?? this.brandMarkGradient,
    focusColor: focusColor ?? this.focusColor,
  );

  @override
  AppTokens lerp(AppTokens? other, double t) => other == null
      ? this
      : AppTokens(
          listening: Color.lerp(listening, other.listening, t)!,
          reading: Color.lerp(reading, other.reading, t)!,
          correct: Color.lerp(correct, other.correct, t)!,
          wrong: Color.lerp(wrong, other.wrong, t)!,
          bg: Color.lerp(bg, other.bg, t)!,
          bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
          surface: Color.lerp(surface, other.surface, t)!,
          surface2: Color.lerp(surface2, other.surface2, t)!,
          surface3: Color.lerp(surface3, other.surface3, t)!,
          border: Color.lerp(border, other.border, t)!,
          borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
          text: Color.lerp(text, other.text, t)!,
          text2: Color.lerp(text2, other.text2, t)!,
          text3: Color.lerp(text3, other.text3, t)!,
          onAccent: Color.lerp(onAccent, other.onAccent, t)!,
          primary: Color.lerp(primary, other.primary, t)!,
          primaryStrong: Color.lerp(primaryStrong, other.primaryStrong, t)!,
          primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
          primaryBorder: Color.lerp(primaryBorder, other.primaryBorder, t)!,
          listeningBright: Color.lerp(
            listeningBright,
            other.listeningBright,
            t,
          )!,
          listeningSoft: Color.lerp(listeningSoft, other.listeningSoft, t)!,
          listeningBorder: Color.lerp(
            listeningBorder,
            other.listeningBorder,
            t,
          )!,
          readingBright: Color.lerp(readingBright, other.readingBright, t)!,
          readingSoft: Color.lerp(readingSoft, other.readingSoft, t)!,
          readingBorder: Color.lerp(readingBorder, other.readingBorder, t)!,
          correctBright: Color.lerp(correctBright, other.correctBright, t)!,
          correctSoft: Color.lerp(correctSoft, other.correctSoft, t)!,
          correctBorder: Color.lerp(correctBorder, other.correctBorder, t)!,
          wrongBright: Color.lerp(wrongBright, other.wrongBright, t)!,
          wrongSoft: Color.lerp(wrongSoft, other.wrongSoft, t)!,
          wrongBorder: Color.lerp(wrongBorder, other.wrongBorder, t)!,
          warning: Color.lerp(warning, other.warning, t)!,
          heroGradient: LinearGradient.lerp(
            heroGradient,
            other.heroGradient,
            t,
          )!,
          brandMarkGradient: LinearGradient.lerp(
            brandMarkGradient,
            other.brandMarkGradient,
            t,
          )!,
          focusColor: Color.lerp(focusColor, other.focusColor, t)!,
        );
}

extension AppTokensX on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}

abstract final class AppTheme {
  /// Legacy admin theme — keep unchanged.
  static ThemeData light() => _base(
    _lightScheme,
    const AppTokens(
      listening: Color(0xFF0D9488),
      reading: Color(0xFFD97706),
      correct: Color(0xFF16A34A),
      wrong: Color(0xFFDC2626),
      bg: Color(0xFFF8FAFC),
      bgElevated: Color(0xFFFFFFFF),
      surface: Color(0xFFFFFFFF),
      surface2: Color(0xFFF1F5F9),
      surface3: Color(0xFFE2E8F0),
      border: Color(0xFFE2E8F0),
      borderStrong: Color(0xFFCBD5E1),
      text: Color(0xFF0F172A),
      text2: Color(0xFF475569),
      text3: Color(0xFF64748B),
      onAccent: Color(0xFFFFFFFF),
      primary: Color(0xFF4F46E5),
      primaryStrong: Color(0xFF4338CA),
      primarySoft: Color(0xFFEEF2FF),
      primaryBorder: Color(0xFFC7D2FE),
      listeningBright: Color(0xFF14B8A6),
      listeningSoft: Color(0xFFCCFBF1),
      listeningBorder: Color(0xFF99F6E4),
      readingBright: Color(0xFFF59E0B),
      readingSoft: Color(0xFFFEF3C7),
      readingBorder: Color(0xFFFDE68A),
      correctBright: Color(0xFF22C55E),
      correctSoft: Color(0xFFDCFCE7),
      correctBorder: Color(0xFFBBF7D0),
      wrongBright: Color(0xFFEF4444),
      wrongSoft: Color(0xFFFEE2E2),
      wrongBorder: Color(0xFFFECACA),
      warning: Color(0xFFB45309),
      heroGradient: LinearGradient(
        colors: [Color(0xFF4F46E5), Color(0xFF4338CA)],
      ),
      brandMarkGradient: LinearGradient(
        colors: [Color(0xFF6366F1), Color(0xFF4338CA)],
      ),
      focusColor: Color(0x474F46E5),
    ),
  );

  /// Legacy admin dark theme — keep unchanged.
  static ThemeData dark() => _base(
    _darkScheme,
    const AppTokens(
      listening: Color(0xFF2DD4BF),
      reading: Color(0xFFFBBF24),
      correct: Color(0xFF4ADE80),
      wrong: Color(0xFFF87171),
      bg: Color(0xFF0F172A),
      bgElevated: Color(0xFF1E293B),
      surface: Color(0xFF1E293B),
      surface2: Color(0xFF334155),
      surface3: Color(0xFF475569),
      border: Color(0xFF334155),
      borderStrong: Color(0xFF475569),
      text: Color(0xFFF1F5F9),
      text2: Color(0xFFCBD5E1),
      text3: Color(0xFF94A3B8),
      onAccent: Color(0xFFFFFFFF),
      primary: Color(0xFF818CF8),
      primaryStrong: Color(0xFFA5B4FC),
      primarySoft: Color(0xFF312E81),
      primaryBorder: Color(0xFF4338CA),
      listeningBright: Color(0xFF2DD4BF),
      listeningSoft: Color(0xFF134E4A),
      listeningBorder: Color(0xFF115E59),
      readingBright: Color(0xFFFBBF24),
      readingSoft: Color(0xFF78350F),
      readingBorder: Color(0xFF92400E),
      correctBright: Color(0xFF4ADE80),
      correctSoft: Color(0xFF14532D),
      correctBorder: Color(0xFF166534),
      wrongBright: Color(0xFFF87171),
      wrongSoft: Color(0xFF7F1D1D),
      wrongBorder: Color(0xFF991B1B),
      warning: Color(0xFFFBBF24),
      heroGradient: LinearGradient(
        colors: [Color(0xFF4F46E5), Color(0xFF312E81)],
      ),
      brandMarkGradient: LinearGradient(
        colors: [Color(0xFF6366F1), Color(0xFF4338CA)],
      ),
      focusColor: Color(0x66818CF8),
    ),
  );

  /// Learner theme — Blue Study light.
  static ThemeData learnerLight() => BlueStudyTheme.light();

  /// Learner theme — Blue Study dark.
  static ThemeData learnerDark() => BlueStudyTheme.dark();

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
      scaffoldBackgroundColor: scheme.brightness == Brightness.light
          ? const Color(0xFFF8FAFC)
          : const Color(0xFF0F172A),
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
