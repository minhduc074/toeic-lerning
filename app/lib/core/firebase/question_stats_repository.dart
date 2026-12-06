import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/question_stats.dart';

/// Reads/writes `questionStats/{groupId#no}` and per-user markers.
class QuestionStatsRepository {
  const QuestionStatsRepository(this._db);

  final FirebaseFirestore _db;

  static const _writeChunk = 50; // keeps each transaction well under 500 writes
  static const _readChunk = 30; // Firestore whereIn limit

  DocumentReference<Map<String, dynamic>> _stat(String key) =>
      _db.collection('questionStats').doc(key);

  /// Count each first attempt once per user. A marker doc
  /// `questionStats/{key}/answers/{uid}` is created in the same transaction as
  /// the counter increment, so a retry or a second session never double counts.
  Future<void> record({
    required String uid,
    required List<FirstAttempt> attempts,
  }) async {
    for (var i = 0; i < attempts.length; i += _writeChunk) {
      final chunk = attempts.sublist(i, min(i + _writeChunk, attempts.length));
      await _db.runTransaction((tx) async {
        final markers = [
          for (final a in chunk)
            await tx.get(_stat(a.key).collection('answers').doc(uid)),
        ];
        for (var j = 0; j < chunk.length; j++) {
          if (markers[j].exists) continue;
          final a = chunk[j];
          tx.set(_stat(a.key).collection('answers').doc(uid), {
            'correct': a.correct,
            'at': FieldValue.serverTimestamp(),
          });
          tx.set(_stat(a.key), {
            'attempts': FieldValue.increment(1),
            'correct': FieldValue.increment(a.correct ? 1 : 0),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      });
    }
  }

  Future<Map<String, QuestionStat>> byKeys(List<String> keys) async {
    final out = <String, QuestionStat>{};
    for (var i = 0; i < keys.length; i += _readChunk) {
      final chunk = keys.sublist(i, min(i + _readChunk, keys.length));
      final snap = await _db
          .collection('questionStats')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      for (final d in snap.docs) {
        out[d.id] = QuestionStat.fromDoc(d);
      }
    }
    return out;
  }
}
