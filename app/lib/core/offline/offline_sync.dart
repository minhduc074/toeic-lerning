import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../firebase/leaderboard_repository.dart';
import '../firebase/progress_repository.dart';
import '../firebase/question_stats_repository.dart';
import '../models/app_user.dart';
import '../models/exam.dart';
import '../models/leaderboard.dart';
import '../models/practice_session.dart';
import '../models/question_stats.dart';

/// One finished session waiting to be written to Firestore when online.
class PendingResult {
  const PendingResult({
    required this.id,
    required this.createdAt,
    required this.session,
    required this.outcomes,
    required this.resetSeen,
    this.leaderboard,
    this.attempts = const [],
  });

  final String id;
  final DateTime createdAt;
  final PracticeSession session;
  final Map<int, PartOutcome> outcomes;
  final bool resetSeen;
  final LeaderboardEntry? leaderboard;
  final List<FirstAttempt> attempts;

  Map<String, Object?> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'session': _sessionToJson(session),
    'outcomes': {
      for (final entry in outcomes.entries)
        '${entry.key}': _outcomeToJson(entry.value),
    },
    'resetSeen': resetSeen,
    if (leaderboard != null) 'leaderboard': _leaderboardToJson(leaderboard!),
    'attempts': [
      for (final attempt in attempts)
        {'key': attempt.key, 'correct': attempt.correct},
    ],
  };

  factory PendingResult.fromJson(Map<String, dynamic> json) => PendingResult(
    id: json['id'] as String,
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    session: _sessionFromJson((json['session'] as Map).cast<String, dynamic>()),
    outcomes: {
      for (final entry in (json['outcomes'] as Map? ?? const {}).entries)
        int.parse('${entry.key}'): _outcomeFromJson(
          (entry.value as Map).cast<String, dynamic>(),
        ),
    },
    resetSeen: json['resetSeen'] as bool? ?? false,
    leaderboard: json['leaderboard'] == null
        ? null
        : _leaderboardFromJson(
            (json['leaderboard'] as Map).cast<String, dynamic>(),
          ),
    attempts: [
      for (final raw in (json['attempts'] as List? ?? const []))
        FirstAttempt(
          key: (raw as Map)['key'] as String,
          correct: raw['correct'] as bool,
        ),
    ],
  );
}

Map<String, dynamic> _sessionToJson(PracticeSession session) {
  final json = session.toJson();
  json['startedAt'] = session.startedAt?.toIso8601String();
  json['finishedAt'] = session.finishedAt?.toIso8601String();
  return json;
}

PracticeSession _sessionFromJson(Map<String, dynamic> json) {
  final startedAt = DateTime.tryParse(json['startedAt'] as String? ?? '');
  final finishedAt = DateTime.tryParse(json['finishedAt'] as String? ?? '');
  final copy = Map<String, dynamic>.from(json)
    ..remove('startedAt')
    ..remove('finishedAt');
  return PracticeSession.fromJson(
    copy,
  ).copyWith(startedAt: startedAt, finishedAt: finishedAt);
}

Map<String, Object?> _outcomeToJson(PartOutcome outcome) => {
  'groupIds': outcome.groupIds,
  'correct': outcome.correct,
  'total': outcome.total,
  'wrongQuestionKeys': outcome.wrongQuestionKeys.toList()..sort(),
  'correctQuestionKeys': outcome.correctQuestionKeys.toList()..sort(),
  'attemptedGroupIds': outcome.attemptedGroupIds.toList()..sort(),
};

PartOutcome _outcomeFromJson(Map<String, dynamic> json) => PartOutcome(
  groupIds: [for (final id in (json['groupIds'] as List? ?? const [])) '$id'],
  correct: (json['correct'] as num?)?.toInt() ?? 0,
  total: (json['total'] as num?)?.toInt() ?? 0,
  wrongQuestionKeys: {
    for (final key in (json['wrongQuestionKeys'] as List? ?? const [])) '$key',
  },
  correctQuestionKeys: {
    for (final key in (json['correctQuestionKeys'] as List? ?? const []))
      '$key',
  },
  attemptedGroupIds: {
    for (final id in (json['attemptedGroupIds'] as List? ?? const [])) '$id',
  },
);

Map<String, Object?> _leaderboardToJson(LeaderboardEntry entry) => {
  'uid': entry.uid,
  'correct': entry.correct,
  'total': entry.total,
  'durationSec': entry.durationSec,
  'sessionId': entry.sessionId,
  'displayName': entry.displayName,
  'photoUrl': entry.photoUrl,
  'anonymous': entry.anonymous,
};

LeaderboardEntry _leaderboardFromJson(Map<String, dynamic> json) =>
    LeaderboardEntry(
      uid: json['uid'] as String,
      correct: (json['correct'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      durationSec: (json['durationSec'] as num?)?.toInt() ?? 0,
      sessionId: json['sessionId'] as String,
      displayName: json['displayName'] as String?,
      photoUrl: json['photoUrl'] as String?,
      anonymous: json['anonymous'] as bool? ?? false,
    );

/// Per-user queue of finished sessions (SharedPreferences JSON list).
class PendingResultStore {
  static const _prefix = 'offline.pendingResults.v1';

  String _key(String uid) => '$_prefix.$uid';

  Future<List<PendingResult>> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(uid));
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          PendingResult.fromJson((item as Map).cast<String, dynamic>()),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveAll(String uid, List<PendingResult> items) async {
    final prefs = await SharedPreferences.getInstance();
    if (items.isEmpty) {
      await prefs.remove(_key(uid));
      return;
    }
    await prefs.setString(
      _key(uid),
      jsonEncode([for (final item in items) item.toJson()]),
    );
  }

  Future<void> add(String uid, PendingResult item) async {
    final items = [...await load(uid)];
    items.removeWhere((existing) => existing.id == item.id);
    items.add(item);
    await saveAll(uid, items);
  }

  Future<void> remove(String uid, String id) async {
    final items = [...await load(uid)];
    final before = items.length;
    items.removeWhere((item) => item.id == id);
    if (items.length != before) await saveAll(uid, items);
  }

  Future<int> count(String uid) async => (await load(uid)).length;
}

/// Replays queued offline sessions (session + progress, then best-effort
/// leaderboard/questionStats) in order.
class OfflineSyncService {
  OfflineSyncService({
    required ProgressRepository progress,
    required LeaderboardRepository leaderboard,
    required QuestionStatsRepository questionStats,
    PendingResultStore? store,
    Future<bool> Function()? isOnline,
  }) : _progress = progress,
       _leaderboard = leaderboard,
       _questionStats = questionStats,
       _store = store ?? PendingResultStore(),
       _isOnline = isOnline ?? _alwaysOnline;

  final ProgressRepository _progress;
  final LeaderboardRepository _leaderboard;
  final QuestionStatsRepository _questionStats;
  final PendingResultStore _store;
  final Future<bool> Function() _isOnline;
  final _syncing = <String>{};

  static Future<bool> _alwaysOnline() async => true;

  Future<void> flush(String uid) async {
    if (_syncing.contains(uid)) return;
    if (!await _isOnline()) return;
    _syncing.add(uid);
    try {
      final items = await _store.load(uid);
      for (final item in items) {
        try {
          await _progress.saveSession(
            uid: uid,
            session: item.session,
            outcomes: item.outcomes,
            resetSeen: item.resetSeen,
          );
        } catch (_) {
          return; // Still offline / failed: keep the rest for later.
        }
        final board = _boardFor(item.session);
        final entry = item.leaderboard;
        if (board != null && entry != null) {
          try {
            await _leaderboard.submit(uid: uid, board: board, entry: entry);
          } catch (_) {}
        }
        if (item.attempts.isNotEmpty) {
          try {
            await _questionStats.record(uid: uid, attempts: item.attempts);
          } catch (_) {}
        }
        await _store.remove(uid, item.id);
      }
    } finally {
      _syncing.remove(uid);
    }
  }

  static String? _boardFor(PracticeSession session) {
    final section = ExamSection.values.asNameMap()[session.section];
    final testId = session.testId;
    if (section == null || testId == null) return null;
    return leaderboardBoardId(testId, section);
  }
}

/// Adds queued offline sessions to the cached user stats so Home shows the
/// learner's latest numbers before the outbox is synced.
AppUser applyPendingResults(
  AppUser user,
  List<PendingResult> pending, {
  DateTime? now,
}) {
  if (pending.isEmpty) return user;
  final today = dayKey(now ?? DateTime.now());
  final yesterday = dayKey(
    (now ?? DateTime.now()).subtract(const Duration(days: 1)),
  );
  final byPart = {
    for (final entry in user.stats.byPart.entries)
      entry.key: entry.value.copyWith(),
  };
  var streak = user.stats.streak;
  var lastActive = user.stats.lastActiveDate;
  var todayStats = user.stats.today?.date == today
      ? user.stats.today!
      : DayStats(date: today);
  var answeredToday = todayStats.answered;
  var correctToday = todayStats.correct;

  final sorted = [...pending]
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  for (final item in sorted) {
    for (final entry in item.outcomes.entries) {
      final part = entry.key;
      final outcome = entry.value;
      final prior = byPart['$part'] ?? const PartStats();
      byPart['$part'] = prior.copyWith(
        answered: prior.answered + outcome.total,
        correct: prior.correct + outcome.correct,
      );
    }
    final total = item.session.total;
    final correct = item.session.correct;
    answeredToday += total;
    correctToday += correct;
    final day = dayKey(item.createdAt);
    if (day == today || day == yesterday) {
      streak = switch (lastActive) {
        final d when d == day => streak,
        final d
            when d ==
                dayKey(item.createdAt.subtract(const Duration(days: 1))) =>
          streak + 1,
        _ => 1,
      };
      lastActive = day;
    }
  }
  todayStats = DayStats(
    date: today,
    answered: answeredToday,
    correct: correctToday,
  );
  return user.copyWith(
    stats: user.stats.copyWith(
      byPart: byPart,
      streak: streak,
      lastActiveDate: lastActive,
      today: todayStats,
    ),
  );
}
