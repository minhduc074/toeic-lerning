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

  /// Persist a finished session and update progress + stats atomically.
  ///
  /// Random-without-repeat: newly seen groups are unioned into seenGroupIds;
  /// when the caller resets a cycle it passes [resetSeen] so seen is replaced.
  /// Wrong keys: add [wrongQuestionKeys], drop [correctQuestionKeys]
  /// (a question answered right again leaves the review list).
  Future<void> saveSession({
    required String uid,
    required PracticeSession session,
    required Set<String> wrongQuestionKeys,
    required Set<String> correctQuestionKeys,
    required bool resetSeen,
    DateTime? now,
  }) async {
    final part = session.part;
    final progressRef = _progressDoc(uid, part);
    final sessionRef = _sessions(uid).doc(session.id);
    final userRef = _db.collection('users').doc(uid);
    final today = dayKey(now ?? DateTime.now());
    final yesterday = dayKey(
      (now ?? DateTime.now()).subtract(const Duration(days: 1)),
    );

    await _db.runTransaction((tx) async {
      final progSnap = await tx.get(progressRef);
      final userSnap = await tx.get(userRef);
      final prog = PartProgress.fromDoc(progSnap);
      final stats = UserStats.fromJson(
        (userSnap.data()?['stats'] as Map?)?.cast<String, dynamic>() ??
            const {},
      );

      final newlySeen = session.groupIds.toSet();
      final seen = resetSeen ? newlySeen : {...prog.seenGroupIds, ...newlySeen};
      final wrong = {...prog.wrongQuestionKeys, ...wrongQuestionKeys}
        ..removeAll(correctQuestionKeys);

      tx.set(progressRef, {
        'seenGroupIds': seen.toList()..sort(),
        'wrongQuestionKeys': wrong.toList()..sort(),
        'cycle': resetSeen ? prog.cycle + 1 : prog.cycle,
      });

      tx.set(sessionRef, {
        'part': part,
        'mode': session.mode.name,
        'source': session.source == SessionSource.fresh
            ? 'new'
            : session.source.name,
        'groupIds': session.groupIds,
        'answers': session.answers,
        'correct': session.correct,
        'total': session.total,
        'durationSec': session.durationSec,
        'startedAt': session.startedAt == null
            ? null
            : Timestamp.fromDate(session.startedAt!),
        'finishedAt': FieldValue.serverTimestamp(),
      });

      final streak = switch (stats.lastActiveDate) {
        final d when d == today => stats.streak,
        final d when d == yesterday => stats.streak + 1,
        _ => 1,
      };
      final day = stats.today?.date == today
          ? stats.today!
          : DayStats(date: today);

      // merge keeps the rest of the user doc (profile, settings, other parts)
      tx.set(userRef, {
        'stats': {
          'byPart': {
            '$part': {
              'answered': FieldValue.increment(session.total),
              'correct': FieldValue.increment(session.correct),
              'wrong': wrong.length,
            },
          },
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
