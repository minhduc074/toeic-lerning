import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/practice_session.dart';

/// Reads/writes `users/{uid}/partProgress/{part}` and `sessions`.
class ProgressRepository {
  const ProgressRepository(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _progressDoc(String uid, int part) =>
      _db.collection('users').doc(uid).collection('partProgress').doc('$part');

  CollectionReference<Map<String, dynamic>> _sessions(String uid) =>
      _db.collection('users').doc(uid).collection('sessions');

  Future<PartProgress> get(String uid, int part) async {
    final snap = await _progressDoc(uid, part).get();
    return PartProgress.fromDoc(snap);
  }

  Future<PracticeSession?> getSession(String uid, String sessionId) async {
    final snap = await _sessions(uid).doc(sessionId).get();
    return snap.exists ? PracticeSession.fromDoc(snap) : null;
  }

  /// Latest finished sessions, most recent first. Falls back to a small
  /// unordered fetch when the timestamp index/server ordering is unavailable.
  Future<List<PracticeSession>> recentSessions(
    String uid, {
    int limit = 5,
  }) async {
    try {
      final snap = await _sessions(
        uid,
      ).orderBy('finishedAt', descending: true).limit(limit).get();
      return snap.docs.map(PracticeSession.fromDoc).toList();
    } catch (_) {
      final snap = await _sessions(uid).limit(30).get();
      final sessions = snap.docs.map(PracticeSession.fromDoc).toList()
        ..sort(
          (a, b) => (b.finishedAt ?? DateTime.fromMillisecondsSinceEpoch(0))
              .compareTo(
                a.finishedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
              ),
        );
      return sessions.take(limit).toList();
    }
  }

  /// Sessions finished in the inclusive local-date range [startDay, endDay].
  /// Reads a bounded recent window and filters client-side to avoid requiring
  /// composite indexes.
  Future<List<PracticeSession>> sessionsBetween(
    String uid,
    DateTime startDay,
    DateTime endDay,
  ) async {
    final snap = await _sessions(uid).limit(250).get();
    final start = DateTime(startDay.year, startDay.month, startDay.day);
    final end = DateTime(
      endDay.year,
      endDay.month,
      endDay.day,
    ).add(const Duration(days: 1));
    return snap.docs.map(PracticeSession.fromDoc).where((session) {
      final finished = session.finishedAt;
      return finished != null &&
          !finished.isBefore(start) &&
          finished.isBefore(end);
    }).toList();
  }

  /// Persist a finished session and update progress + stats atomically.
  ///
  /// Random-without-repeat: newly seen groups are unioned into seenGroupIds;
  /// when the caller resets a cycle it passes [resetSeen] so seen is replaced.
  /// Wrong keys are tracked per part: add wrong answers, drop questions that
  /// were answered right again. Full exam sessions contain several parts, so
  /// [outcomes] carries the groups/keys/counters for each represented part.
  Future<void> saveSession({
    required String uid,
    required PracticeSession session,
    required Map<int, PartOutcome> outcomes,
    required bool resetSeen,
    DateTime? now,
  }) async {
    final partIds = outcomes.keys.toList()..sort();
    if (partIds.isEmpty) return;
    final progressRefs = {
      for (final part in partIds) part: _progressDoc(uid, part),
    };
    final sessionRef = _sessions(uid).doc(session.id);
    final userRef = _db.collection('users').doc(uid);
    final today = dayKey(now ?? DateTime.now());
    final yesterday = dayKey(
      (now ?? DateTime.now()).subtract(const Duration(days: 1)),
    );

    await _db.runTransaction((tx) async {
      // Firestore transactions require all reads to happen before any write.
      final progressSnaps = <int, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final part in partIds) {
        progressSnaps[part] = await tx.get(progressRefs[part]!);
      }
      final userSnap = await tx.get(userRef);
      final stats = UserStats.fromJson(
        (userSnap.data()?['stats'] as Map?)?.cast<String, dynamic>() ??
            const {},
      );

      final wrongCounts = <int, int>{};
      for (final part in partIds) {
        final outcome = outcomes[part]!;
        final prog = PartProgress.fromDoc(progressSnaps[part]!);
        final newlySeen = outcome.groupIds.toSet();
        final resetThisCycle = resetSeen && partIds.length == 1;
        final seen = resetThisCycle
            ? newlySeen
            : {...prog.seenGroupIds, ...newlySeen};
        final wrong = {...prog.wrongQuestionKeys, ...outcome.wrongQuestionKeys}
          ..removeAll(outcome.correctQuestionKeys);
        final attempted = {
          ...prog.attemptedGroupIds,
          ...outcome.attemptedGroupIds,
        };
        wrongCounts[part] = wrong.length;

        tx.set(progressRefs[part]!, {
          'seenGroupIds': seen.toList()..sort(),
          'attemptedGroupIds': attempted.toList()..sort(),
          'wrongQuestionKeys': wrong.toList()..sort(),
          'cycle': resetThisCycle ? prog.cycle + 1 : prog.cycle,
        });
      }

      final sessionData = <String, Object?>{
        'part': session.part,
        'parts': partIds,
        'mode': session.mode.name,
        'source': session.source == SessionSource.fresh
            ? 'new'
            : session.source.name,
        'section': session.section,
        'testId': session.testId,
        'qStart': session.qStart,
        'qEnd': session.qEnd,
        'studyGroupId': session.studyGroupId,
        'roundId': session.roundId,
        'groupAudioRole': session.groupAudioRole,
        'groupIds': session.groupIds,
        'answers': session.answers,
        'correct': session.correct,
        'total': session.total,
        'durationSec': session.durationSec,
        'partResults': {
          for (final part in partIds)
            '$part': {
              'correct': outcomes[part]!.correct,
              'total': outcomes[part]!.total,
            },
        },
        'startedAt': session.startedAt == null
            ? null
            : Timestamp.fromDate(session.startedAt!),
        'finishedAt': FieldValue.serverTimestamp(),
      }..removeWhere((_, value) => value == null);
      tx.set(sessionRef, sessionData);

      final streak = switch (stats.lastActiveDate) {
        final d when d == today => stats.streak,
        final d when d == yesterday => stats.streak + 1,
        _ => 1,
      };
      final day = stats.today?.date == today
          ? stats.today!
          : DayStats(date: today);

      // Write the complete byPart map from the transaction snapshot. Besides
      // avoiding nested-merge ambiguity, this handles multi-part exam sessions
      // without needing several increment operations in one document write.
      final byPart = {
        for (final entry in stats.byPart.entries)
          entry.key: {
            'answered': entry.value.answered,
            'correct': entry.value.correct,
            'wrong': entry.value.wrong,
          },
      };
      for (final part in partIds) {
        final prior = stats.byPart['$part'] ?? const PartStats();
        byPart['$part'] = {
          'answered': prior.answered + outcomes[part]!.total,
          'correct': prior.correct + outcomes[part]!.correct,
          'wrong': wrongCounts[part]!,
        };
      }

      // merge keeps the rest of the user doc (profile, settings)
      tx.set(userRef, {
        'stats': {
          'byPart': byPart,
          'streak': streak,
          'lastActiveDate': today,
          'today': {
            'date': today,
            'answered': day.answered + session.total,
            'correct': day.correct + session.correct,
          },
        },
      }, SetOptions(merge: true));
    });
  }
}

/// Aggregated activity for one local day, derived from finished sessions.
class ActivityDay {
  const ActivityDay({
    required this.date,
    this.answered = 0,
    this.correct = 0,
    this.durationSec = 0,
  });

  final DateTime date;
  final int answered;
  final int correct;
  final int durationSec;

  double get accuracy => answered == 0 ? 0 : correct / answered;
}

/// Local calendar week (Monday–Sunday) containing today, oldest first.
Future<List<ActivityDay>> loadActivityDays(
  ProgressRepository repository,
  String uid, {
  int days = 7,
}) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final first = today.subtract(Duration(days: today.weekday - 1));
  final sessions = await repository.sessionsBetween(uid, first, today);
  final buckets = {
    for (var i = 0; i < days; i++)
      dayKey(first.add(Duration(days: i))): ActivityDay(
        date: first.add(Duration(days: i)),
      ),
  };
  final answered = {for (final e in buckets.entries) e.key: 0};
  final correct = {for (final e in buckets.entries) e.key: 0};
  final duration = {for (final e in buckets.entries) e.key: 0};
  for (final session in sessions) {
    final finished = session.finishedAt;
    if (finished == null) continue;
    final key = dayKey(finished);
    if (!answered.containsKey(key)) continue;
    answered[key] = answered[key]! + session.total;
    correct[key] = correct[key]! + session.correct;
    duration[key] = duration[key]! + session.durationSec;
  }
  return [
    for (final entry in buckets.entries)
      ActivityDay(
        date: entry.value.date,
        answered: answered[entry.key] ?? 0,
        correct: correct[entry.key] ?? 0,
        durationSec: duration[entry.key] ?? 0,
      ),
  ];
}
