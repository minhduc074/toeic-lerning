import 'package:cloud_firestore/cloud_firestore.dart';

/// `users/{uid}` — profile, settings, aggregate stats.
/// See docs/DESIGN.md §5.1.

enum ExplanationLang { en, vi }

enum AppThemeMode { system, light, dark }

class UserSettings {
  const UserSettings({
    this.playbackSpeed = 1.0,
    this.explanationLang = ExplanationLang.vi,
    this.theme = AppThemeMode.system,
  });

  final double playbackSpeed;
  final ExplanationLang explanationLang;
  final AppThemeMode theme;

  factory UserSettings.fromJson(Map<String, dynamic>? j) => UserSettings(
        playbackSpeed: ((j?['playbackSpeed']) as num?)?.toDouble() ?? 1.0,
        explanationLang: ExplanationLang.values.firstWhere(
            (e) => e.name == j?['explanationLang'],
            orElse: () => ExplanationLang.vi),
        theme: AppThemeMode.values.firstWhere((e) => e.name == j?['theme'],
            orElse: () => AppThemeMode.system),
      );

  Map<String, dynamic> toJson() => {
        'playbackSpeed': playbackSpeed,
        'explanationLang': explanationLang.name,
        'theme': theme.name,
      };
}

class PartStats {
  const PartStats({this.answered = 0, this.correct = 0});

  final int answered;
  final int correct;

  double get accuracy => answered == 0 ? 0 : correct / answered;

  factory PartStats.fromJson(Map<String, dynamic>? j) => PartStats(
        answered: (j?['answered'] ?? 0) as int,
        correct: (j?['correct'] ?? 0) as int,
      );

  Map<String, dynamic> toJson() => {'answered': answered, 'correct': correct};
}

class AppUser {
  const AppUser({
    required this.uid,
    this.displayName,
    this.photoUrl,
    this.settings = const UserSettings(),
    this.byPart = const {},
    this.streak = 0,
  });

  final String uid;
  final String? displayName;
  final String? photoUrl;
  final UserSettings settings;

  /// Stats keyed by part as string: '1'..'7'.
  final Map<int, PartStats> byPart;
  final int streak;

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final j = doc.data() ?? const <String, dynamic>{};
    final stats = j['stats'] as Map<String, dynamic>? ?? const {};
    final byPart = <int, PartStats>{};
    for (final e in (stats['byPart'] as Map<String, dynamic>? ?? {}).entries) {
      final part = int.tryParse(e.key);
      if (part != null) {
        byPart[part] =
            PartStats.fromJson(Map<String, dynamic>.from(e.value as Map));
      }
    }
    return AppUser(
      uid: doc.id,
      displayName: j['displayName'] as String?,
      photoUrl: j['photoUrl'] as String?,
      settings: UserSettings.fromJson(j['settings'] as Map<String, dynamic>?),
      byPart: byPart,
      streak: (stats['streak'] ?? 0) as int,
    );
  }
}
