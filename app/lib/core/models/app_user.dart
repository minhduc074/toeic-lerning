import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

/// `users/{uid}` — profile, settings, aggregate stats.
/// See docs/DESIGN.md §5.1.

part 'app_user.freezed.dart';
part 'app_user.g.dart';

enum ExplanationLang { en, vi }

enum AppThemeMode { system, light, dark }

@Freezed(fromJson: true, toJson: true)
abstract class UserSettings with _$UserSettings {
  const factory UserSettings({
    @Default(1.0) double playbackSpeed,
    @Default(ExplanationLang.vi) ExplanationLang explanationLang,
    @Default(AppThemeMode.system) AppThemeMode theme,

    /// Off → exam leaderboard entries show as anonymous.
    @Default(true) bool showOnLeaderboard,
  }) = _UserSettings;

  factory UserSettings.fromJson(Map<String, dynamic> json) =>
      _$UserSettingsFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class PartStats with _$PartStats {
  const PartStats._();

  const factory PartStats({
    @Default(0) int answered,
    @Default(0) int correct,

    /// Size of `partProgress/{part}.wrongQuestionKeys` after the last session.
    @Default(0) int wrong,
  }) = _PartStats;

  double get accuracy => answered == 0 ? 0 : correct / answered;

  factory PartStats.fromJson(Map<String, dynamic> json) =>
      _$PartStatsFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class AppUser with _$AppUser {
  const factory AppUser({
    required String uid,
    String? displayName,
    String? photoUrl,
    @Default(UserSettings()) UserSettings settings,

    /// Hidden "Làm theo đề" section, unlocked once per account (Home title tap).
    @Default(false) bool examsUnlocked,

    /// Stats keyed by part as string in Firestore: '1'..'7'.
    @JsonKey(name: 'stats') @Default(UserStats()) UserStats stats,
  }) = _AppUser;

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      AppUser.fromJson({'uid': doc.id, ...?doc.data()});

  factory AppUser.fromJson(Map<String, dynamic> json) =>
      _$AppUserFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class UserStats with _$UserStats {
  const UserStats._();

  const factory UserStats({
    /// Keyed by part number as string ('1'..'7').
    @Default({}) Map<String, PartStats> byPart,
    @Default(0) int streak,

    /// Local date `yyyy-MM-dd` of the last finished session.
    String? lastActiveDate,
    DayStats? today,
  }) = _UserStats;

  PartStats? forPart(int part) => byPart['$part'];

  int get totalWrong => byPart.values.fold(0, (s, p) => s + p.wrong);

  /// Streak is only alive if the last session was today or yesterday.
  int currentStreak(DateTime now) {
    final last = lastActiveDate;
    if (last == null) return 0;
    return last == dayKey(now) ||
            last == dayKey(now.subtract(const Duration(days: 1)))
        ? streak
        : 0;
  }

  /// Today's counters, or null when [today] belongs to another day.
  DayStats? todayStats(DateTime now) =>
      today?.date == dayKey(now) ? today : null;

  factory UserStats.fromJson(Map<String, dynamic> json) =>
      _$UserStatsFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class DayStats with _$DayStats {
  const factory DayStats({
    required String date,
    @Default(0) int answered,
    @Default(0) int correct,
  }) = _DayStats;

  factory DayStats.fromJson(Map<String, dynamic> json) =>
      _$DayStatsFromJson(json);
}

/// Local calendar day as `yyyy-MM-dd`.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
