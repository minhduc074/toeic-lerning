import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Per-part color roles used across practice, result, review and setup.
class PartAccentColors {
  const PartAccentColors({
    required this.accent,
    required this.bright,
    required this.soft,
    required this.border,
  });

  final Color accent;
  final Color bright;
  final Color soft;
  final Color border;
}

PartAccentColors partAccentColors(BuildContext context, int part) {
  final t = context.tokens;
  if (part >= 1 && part <= 4) {
    return PartAccentColors(
      accent: t.listening,
      bright: t.listeningBright,
      soft: t.listeningSoft,
      border: t.listeningBorder,
    );
  }
  if (part >= 5 && part <= 7) {
    return PartAccentColors(
      accent: t.reading,
      bright: t.readingBright,
      soft: t.readingSoft,
      border: t.readingBorder,
    );
  }
  return PartAccentColors(
    accent: t.primary,
    bright: t.primary,
    soft: t.primarySoft,
    border: t.primaryBorder,
  );
}

bool isListeningPart(int part) => part >= 1 && part <= 4;

/// Blue Study unit convention: P1/P2/P5 are questions, the grouped parts are
/// passages/sets.
String partUnitLabel(int part) =>
    part == 1 || part == 2 || part == 5 ? 'câu' : 'bài';

String partShortName(int part) => 'P$part';

String partTitle(int part) {
  const titles = {
    1: 'Part 1 · Mô tả tranh',
    2: 'Part 2 · Hỏi – đáp',
    3: 'Part 3 · Hội thoại',
    4: 'Part 4 · Bài nói ngắn',
    5: 'Part 5 · Hoàn thành câu',
    6: 'Part 6 · Hoàn thành đoạn văn',
    7: 'Part 7 · Đọc hiểu',
  };
  return titles[part] ?? 'Part $part';
}
