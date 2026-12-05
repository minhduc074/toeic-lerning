import 'package:cloud_firestore/cloud_firestore.dart';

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
  Future<void> saveSession({
    required String uid,
    required PracticeSession session,
    required int part,
    required Set<String> newlySeenGroupIds,
    required Set<String> wrongQuestionKeys,
    required bool resetSeen,
    required int correct,
    required int total,
  }) async {
    final progressRef = _progressDoc(uid, part);
    final sessionRef = _sessions(uid).doc(session.id);
    final userRef = _db.collection('users').doc(uid);

    await _db.runTransaction((tx) async {
      final progSnap = await tx.get(progressRef);
      final prog = PartProgress.fromDoc(progSnap);

      final seen = resetSeen
          ? newlySeenGroupIds
          : {...prog.seenGroupIds, ...newlySeenGroupIds};
      final wrong = {...prog.wrongQuestionKeys, ...wrongQuestionKeys};

      tx.set(progressRef, {
        'seenGroupIds': seen.toList()..sort(),
        'wrongQuestionKeys': wrong.toList()..sort(),
        'cycle': resetSeen ? prog.cycle + 1 : prog.cycle,
      });

      tx.set(sessionRef, {
        'part': session.part,
        'mode': session.mode.name,
        'source': session.source.name,
        'groupIds': session.groupIds,
        'answers': session.answers,
        'correct': correct,
        'total': total,
        'durationSec': session.durationSec,
        'startedAt': session.startedAt == null
            ? null
            : Timestamp.fromDate(session.startedAt!),
        'finishedAt': FieldValue.serverTimestamp(),
      });

      // aggregate stats on the user doc: stats.byPart.<part>.{answered,correct}
      tx.update(userRef, {
        'stats.byPart.$part.answered': FieldValue.increment(total),
        'stats.byPart.$part.correct': FieldValue.increment(correct),
      });
    });
  }
}
