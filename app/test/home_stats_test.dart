import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/progress_repository.dart';
import 'package:toeic_app/core/models/app_user.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/home/home_providers.dart';
import 'package:toeic_app/features/home/home_tab.dart';

void main() {
  group('activityDayOn', () {
    // A Monday-first week (2026-12-21 was a Monday) with distinct durations.
    final weekStart = DateTime(2026, 12, 21);
    final days = [
      for (var i = 0; i < 7; i++)
        ActivityDay(
          date: weekStart.add(Duration(days: i)),
          answered: i + 1,
          correct: i,
          durationSec: (i + 1) * 600,
        ),
    ];

    test('returns the bucket of the given day, not the last week day', () {
      final wednesday = DateTime(2026, 12, 23, 18, 30);
      final day = activityDayOn(days, wednesday);
      expect(day, isNotNull);
      expect(day!.date.weekday, DateTime.wednesday);
      expect(day.durationSec, 1800);
    });

    test('returns the first day for Monday and last for Sunday', () {
      expect(activityDayOn(days, DateTime(2026, 12, 21))!.durationSec, 600);
      expect(activityDayOn(days, DateTime(2026, 12, 27))!.durationSec, 4200);
    });

    test('returns null outside the covered week', () {
      expect(activityDayOn(days, DateTime(2026, 12, 28)), isNull);
      expect(activityDayOn(const [], DateTime(2026, 12, 23)), isNull);
    });
  });

  group('TodayHero minutes', () {
    testWidgets('shows the minutes practiced today, not a future week day', (
      t,
    ) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final monday = today.subtract(Duration(days: today.weekday - 1));
      const todayMinutes = 12;
      final activity = [
        for (var i = 0; i < 7; i++)
          ActivityDay(
            date: monday.add(Duration(days: i)),
            // Only today has practice time; every other day stays at zero so
            // picking any wrong bucket is visible in the expectation.
            durationSec: monday.add(Duration(days: i)) == today
                ? todayMinutes * 60
                : 0,
          ),
      ];

      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.learnerLight(),
          home: Scaffold(
            body: TodayHero(appUser: null, activity: activity),
          ),
        ),
      );
      await t.pumpAndSettle();

      final stat = find.textContaining('$todayMinutes', findRichText: true);
      expect(stat, findsOneWidget);
    });
  });
}
