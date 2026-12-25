import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Blue Study design tokens and learner themes.
abstract final class BlueStudyTheme {
  static ThemeData light() => _build(_lightTokens, Brightness.light);

  static ThemeData dark() => _build(_darkTokens, Brightness.dark);

  static const _lightTokens = AppTokens(
    bg: Color(0xFFF2F7FF),
    bgElevated: Color(0xFFF8FBFF),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEAF2FF),
    surface3: Color(0xFFDCE9FF),
    border: Color(0xFFDCE7F7),
    borderStrong: Color(0xFFB9CFF0),
    text: Color(0xFF10203A),
    text2: Color(0xFF4A5D7A),
    // Darkened slightly vs design-lab (#6E809D) to keep WCAG AA on #F2F7FF.
    text3: Color(0xFF5C6E8A),
    onAccent: Color(0xFFFFFFFF),
    primary: Color(0xFF2F6BFF),
    primaryStrong: Color(0xFF1D4ED8),
    primarySoft: Color(0xFFEAF2FF),
    primaryBorder: Color(0xFFBFD6FF),
    listening: Color(0xFF1D4ED8),
    listeningBright: Color(0xFF3B82F6),
    listeningSoft: Color(0xFFE8F1FF),
    listeningBorder: Color(0xFFC2D9FF),
    reading: Color(0xFF0369A1),
    readingBright: Color(0xFF38BDF8),
    readingSoft: Color(0xFFE6F6FE),
    readingBorder: Color(0xFFB9E3F8),
    correct: Color(0xFF15803D),
    correctBright: Color(0xFF22C55E),
    correctSoft: Color(0xFFE9F9EF),
    correctBorder: Color(0xFFB9E6C9),
    wrong: Color(0xFFB91C1C),
    wrongBright: Color(0xFFEF4444),
    wrongSoft: Color(0xFFFDECED),
    wrongBorder: Color(0xFFF3C1C1),
    warning: Color(0xFFB45309),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF2F6BFF), Color(0xFF3B82F6), Color(0xFF38BDF8)],
      stops: [0.0, 0.55, 1.0],
    ),
    brandMarkGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF38BDF8), Color(0xFF2F6BFF)],
    ),
    focusColor: Color(0x472F6BFF),
  );

  static const _darkTokens = AppTokens(
    bg: Color(0xFF081222),
    bgElevated: Color(0xFF0C182B),
    surface: Color(0xFF111F36),
    surface2: Color(0xFF1A2B48),
    surface3: Color(0xFF243A5E),
    border: Color(0xFF243B5C),
    borderStrong: Color(0xFF36557F),
    text: Color(0xFFF2F7FF),
    text2: Color(0xFFB4C4DC),
    text3: Color(0xFF8397B5),
    onAccent: Color(0xFFFFFFFF),
    primary: Color(0xFF60A5FA),
    primaryStrong: Color(0xFF93C5FD),
    primarySoft: Color(0x2960A5FA),
    primaryBorder: Color(0x6B60A5FA),
    listening: Color(0xFF60A5FA),
    listeningBright: Color(0xFF60A5FA),
    listeningSoft: Color(0x2660A5FA),
    listeningBorder: Color(0x5C60A5FA),
    reading: Color(0xFF38BDF8),
    readingBright: Color(0xFF7DD3FC),
    readingSoft: Color(0x2438BDF8),
    readingBorder: Color(0x5C38BDF8),
    correct: Color(0xFF4ADE80),
    correctBright: Color(0xFF4ADE80),
    correctSoft: Color(0x244ADE80),
    correctBorder: Color(0x5C4ADE80),
    wrong: Color(0xFFF87171),
    wrongBright: Color(0xFFF87171),
    wrongSoft: Color(0x24F87171),
    wrongBorder: Color(0x5CF87171),
    warning: Color(0xFFFBBF24),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF1D4ED8), Color(0xFF2563EB), Color(0xFF0EA5E9)],
      stops: [0.0, 0.55, 1.0],
    ),
    brandMarkGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF38BDF8), Color(0xFF60A5FA)],
    ),
    focusColor: Color(0x6660A5FA),
  );

  static ThemeData _build(AppTokens t, Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: t.primary,
      onPrimary: Colors.white,
      primaryContainer: t.primarySoft,
      onPrimaryContainer: t.primaryStrong,
      secondary: t.reading,
      onSecondary: Colors.white,
      secondaryContainer: t.readingSoft,
      onSecondaryContainer: t.reading,
      tertiary: t.listening,
      onTertiary: Colors.white,
      tertiaryContainer: t.listeningSoft,
      onTertiaryContainer: t.listening,
      error: t.wrong,
      onError: Colors.white,
      errorContainer: t.wrongSoft,
      onErrorContainer: t.wrong,
      surface: t.surface,
      onSurface: t.text,
      surfaceDim: t.surface3,
      surfaceBright: t.surface,
      surfaceContainerLowest: t.surface,
      surfaceContainerLow: t.bgElevated,
      surfaceContainer: t.surface,
      surfaceContainerHigh: t.surface2,
      surfaceContainerHighest: t.surface3,
      onSurfaceVariant: t.text2,
      outline: t.border,
      outlineVariant: t.borderStrong,
      shadow: isLight ? const Color(0xFF183A78) : Colors.black,
      scrim: Colors.black54,
      inverseSurface: isLight ? t.text : t.bg,
      onInverseSurface: isLight ? t.bg : t.text,
      inversePrimary: isLight ? const Color(0xFF93C5FD) : t.primaryStrong,
      surfaceTint: Colors.transparent,
    );

    final textTheme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 30,
        height: 1.15,
        fontWeight: FontWeight.w700,
        color: t.text,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: t.text,
      ),
      headlineSmall: TextStyle(
        fontSize: 21,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: t.text,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: t.text,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: t.text,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: t.text,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        height: 1.5,
        fontWeight: FontWeight.w400,
        color: t.text,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: t.text2,
      ),
      bodySmall: TextStyle(
        fontSize: 13,
        height: 1.4,
        fontWeight: FontWeight.w400,
        color: t.text3,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: t.text,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: t.text2,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        height: 1.2,
        fontWeight: FontWeight.w500,
        color: t.text3,
      ),
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: t.border),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'BeVietnamPro',
      scaffoldBackgroundColor: t.bg,
      textTheme: textTheme.apply(fontFamily: 'BeVietnamPro'),
      primaryTextTheme: textTheme.apply(fontFamily: 'BeVietnamPro'),
      extensions: [t],
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      dividerTheme: DividerThemeData(color: t.border, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: t.text,
        titleTextStyle: textTheme.titleMedium,
        iconTheme: IconThemeData(color: t.text2),
      ),
      cardTheme: CardThemeData(
        color: t.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: t.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: t.text3),
        labelStyle: textTheme.bodyMedium?.copyWith(color: t.text2),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(color: t.primary),
        errorStyle: textTheme.bodySmall?.copyWith(color: t.wrong),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: t.primary, width: 1.5),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: t.wrong),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: t.wrong, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: t.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: t.surface3,
          disabledForegroundColor: t.text3,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: t.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: t.surface3,
          disabledForegroundColor: t.text3,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.text,
          side: BorderSide(color: t.borderStrong),
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.primary,
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: t.text2,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: t.surface,
        selectedColor: t.primarySoft,
        disabledColor: t.surface2,
        secondarySelectedColor: t.primarySoft,
        side: BorderSide(color: t.border),
        labelStyle: textTheme.labelLarge!,
        secondaryLabelStyle: textTheme.labelLarge!.copyWith(color: t.primary),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? t.primary : t.text2,
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? t.primarySoft
                : t.surface,
          ),
          side: WidgetStateProperty.all(BorderSide(color: t.border)),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          textStyle: WidgetStateProperty.all(textTheme.labelLarge),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: textTheme.titleMedium,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: t.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isLight ? const Color(0xFF10203A) : t.surface2,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: isLight ? Colors.white : t.text,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.primary,
        linearTrackColor: t.surface3,
        circularTrackColor: t.surface3,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? t.primary
              : Colors.transparent,
        ),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: BorderSide(color: t.borderStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? t.primary
              : t.borderStrong,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? Colors.white : t.text3,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? t.primary : t.surface3,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : t.borderStrong,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: t.primary,
        unselectedLabelColor: t.text2,
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelLarge,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: t.primary, width: 3),
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        backgroundColor: t.surface,
        collapsedBackgroundColor: t.surface,
        iconColor: t.text2,
        collapsedIconColor: t.text2,
        textColor: t.text,
        collapsedTextColor: t.text,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: t.text2,
        textColor: t.text,
        titleTextStyle: textTheme.bodyLarge,
        subtitleTextStyle: textTheme.bodySmall,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isLight ? const Color(0xFF10203A) : t.surface3,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: Colors.white),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(t.borderStrong),
        radius: const Radius.circular(999),
        thickness: WidgetStateProperty.all(5),
      ),
    );
  }
}

/// Radius scale from design-lab (`--r-*`).
abstract final class AppRadii {
  static const xs = 8.0;
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 18.0;
  static const xl = 24.0;
}

/// Spacing scale from design-lab (`--s-*`).
abstract final class AppSpacing {
  static const s1 = 4.0;
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s7 = 32.0;
  static const s8 = 40.0;
}

/// Blue Study elevation tokens.
abstract final class AppShadows {
  static List<BoxShadow> sm(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = dark ? const Color(0x52000000) : const Color(0x0F183A78);
    return [BoxShadow(color: color, blurRadius: 2, offset: const Offset(0, 1))];
  }

  static List<BoxShadow> md(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: dark ? const Color(0x47000000) : const Color(0x0D183A78),
        blurRadius: 4,
        offset: const Offset(0, 2),
      ),
      BoxShadow(
        color: dark ? const Color(0xA6000000) : const Color(0x38183A78),
        blurRadius: 34,
        spreadRadius: -16,
        offset: const Offset(0, 16),
      ),
    ];
  }

  static List<BoxShadow> lg(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: dark ? const Color(0xCC000000) : const Color(0x52183A78),
        blurRadius: 68,
        spreadRadius: -28,
        offset: const Offset(0, 26),
      ),
    ];
  }
}
