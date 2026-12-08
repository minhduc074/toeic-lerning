// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserSettings _$UserSettingsFromJson(Map<String, dynamic> json) =>
    _UserSettings(
      playbackSpeed: (json['playbackSpeed'] as num?)?.toDouble() ?? 1.0,
      explanationLang:
          $enumDecodeNullable(
            _$ExplanationLangEnumMap,
            json['explanationLang'],
          ) ??
          ExplanationLang.vi,
      theme:
          $enumDecodeNullable(_$AppThemeModeEnumMap, json['theme']) ??
          AppThemeMode.system,
      showOnLeaderboard: json['showOnLeaderboard'] as bool? ?? true,
    );

Map<String, dynamic> _$UserSettingsToJson(_UserSettings instance) =>
    <String, dynamic>{
      'playbackSpeed': instance.playbackSpeed,
      'explanationLang': _$ExplanationLangEnumMap[instance.explanationLang]!,
      'theme': _$AppThemeModeEnumMap[instance.theme]!,
      'showOnLeaderboard': instance.showOnLeaderboard,
    };

const _$ExplanationLangEnumMap = {
  ExplanationLang.en: 'en',
  ExplanationLang.vi: 'vi',
};

const _$AppThemeModeEnumMap = {
  AppThemeMode.system: 'system',
  AppThemeMode.light: 'light',
  AppThemeMode.dark: 'dark',
};

_PartStats _$PartStatsFromJson(Map<String, dynamic> json) => _PartStats(
  answered: (json['answered'] as num?)?.toInt() ?? 0,
  correct: (json['correct'] as num?)?.toInt() ?? 0,
  wrong: (json['wrong'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$PartStatsToJson(_PartStats instance) =>
    <String, dynamic>{
      'answered': instance.answered,
      'correct': instance.correct,
      'wrong': instance.wrong,
    };

_AppUser _$AppUserFromJson(Map<String, dynamic> json) => _AppUser(
  uid: json['uid'] as String,
  displayName: json['displayName'] as String?,
  photoUrl: json['photoUrl'] as String?,
  settings: json['settings'] == null
      ? const UserSettings()
      : UserSettings.fromJson(json['settings'] as Map<String, dynamic>),
  examsUnlocked: json['examsUnlocked'] as bool? ?? false,
  stats: json['stats'] == null
      ? const UserStats()
      : UserStats.fromJson(json['stats'] as Map<String, dynamic>),
);

Map<String, dynamic> _$AppUserToJson(_AppUser instance) => <String, dynamic>{
  'uid': instance.uid,
  'displayName': instance.displayName,
  'photoUrl': instance.photoUrl,
  'settings': instance.settings,
  'examsUnlocked': instance.examsUnlocked,
  'stats': instance.stats,
};

_UserStats _$UserStatsFromJson(Map<String, dynamic> json) => _UserStats(
  byPart:
      (json['byPart'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, PartStats.fromJson(e as Map<String, dynamic>)),
      ) ??
      const {},
  streak: (json['streak'] as num?)?.toInt() ?? 0,
  lastActiveDate: json['lastActiveDate'] as String?,
  today: json['today'] == null
      ? null
      : DayStats.fromJson(json['today'] as Map<String, dynamic>),
);

Map<String, dynamic> _$UserStatsToJson(_UserStats instance) =>
    <String, dynamic>{
      'byPart': instance.byPart,
      'streak': instance.streak,
      'lastActiveDate': instance.lastActiveDate,
      'today': instance.today,
    };

_DayStats _$DayStatsFromJson(Map<String, dynamic> json) => _DayStats(
  date: json['date'] as String,
  answered: (json['answered'] as num?)?.toInt() ?? 0,
  correct: (json['correct'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$DayStatsToJson(_DayStats instance) => <String, dynamic>{
  'date': instance.date,
  'answered': instance.answered,
  'correct': instance.correct,
};
