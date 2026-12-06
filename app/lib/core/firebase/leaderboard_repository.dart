import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/leaderboard.dart';

/// Reads/writes `examLeaderboards/{board}/entries/{uid}`.
class LeaderboardRepository {
  const LeaderboardRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _entries(String board) =>
      _db.collection('examLeaderboards').doc(board).collection('entries');

  /// Keep the user's best entry for [board]. Runs in its own transaction so a
  /// rules rejection here can never block saving the session itself.
  Future<void> submit({
    required String uid,
    required String board,
    required LeaderboardEntry entry,
  }) async {
    final ref = _entries(board).doc(uid);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final previous = snap.exists ? LeaderboardEntry.fromDoc(snap) : null;
      if (!entry.beats(previous)) return;
      tx.set(ref, {
        'correct': entry.correct,
        'total': entry.total,
        'durationSec': entry.durationSec,
        'sessionId': entry.sessionId,
        'anonymous': entry.anonymous,
        if (!entry.anonymous && entry.displayName != null)
          'displayName': entry.displayName,
        if (!entry.anonymous && entry.photoUrl != null)
          'photoUrl': entry.photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Top [limit] entries, best first (correct desc, then faster).
  Future<List<LeaderboardEntry>> top(String board, {int limit = 20}) async {
    final snap = await _entries(board)
        .orderBy('correct', descending: true)
        .orderBy('durationSec')
        .limit(limit)
        .get();
    return [for (final d in snap.docs) LeaderboardEntry.fromDoc(d)];
  }

  Future<LeaderboardEntry?> mine(String board, String uid) async {
    final snap = await _entries(board).doc(uid).get();
    return snap.exists ? LeaderboardEntry.fromDoc(snap) : null;
  }

  /// 1-based rank of [entry] in [board], via two count aggregations.
  Future<int> rankOf(String board, LeaderboardEntry entry) async {
    final col = _entries(board);
    final counts = await Future.wait([
      col.where('correct', isGreaterThan: entry.correct).count().get(),
      col
          .where('correct', isEqualTo: entry.correct)
          .where('durationSec', isLessThan: entry.durationSec)
          .count()
          .get(),
    ]);
    return 1 + (counts[0].count ?? 0) + (counts[1].count ?? 0);
  }

  /// Apply the privacy toggle to the user's existing entries in [boards].
  /// Hiding deletes the name and photo from the document itself.
  Future<void> setAnonymous({
    required String uid,
    required List<String> boards,
    required bool anonymous,
    String? displayName,
    String? photoUrl,
  }) async {
    final refs = [for (final b in boards) _entries(b).doc(uid)];
    final snaps = await Future.wait([for (final r in refs) r.get()]);
    final batch = _db.batch();
    var writes = 0;
    for (final snap in snaps.where((s) => s.exists)) {
      batch.update(snap.reference, {
        'anonymous': anonymous,
        'displayName': anonymous || displayName == null
            ? FieldValue.delete()
            : displayName,
        'photoUrl': anonymous || photoUrl == null
            ? FieldValue.delete()
            : photoUrl,
      });
      writes++;
    }
    if (writes > 0) await batch.commit();
  }
}
