import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/practice_session.dart';

/// Last known `partProgress/{part}` per user, used when offline. Updated on
/// every successful server read and after offline sessions.
class LocalProgressStore {
  static const _prefix = 'offline.progress.v1';

  String _key(String uid, int part) => '$_prefix.$uid.$part';

  Future<PartProgress?> load(String uid, int part) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(uid, part));
    if (raw == null) return null;
    try {
      return PartProgress.fromJson(
        (jsonDecode(raw) as Map).cast<String, dynamic>(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String uid, int part, PartProgress progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(uid, part), jsonEncode(progress.toJson()));
  }

  Future<PartProgress> applyOutcome(
    String uid,
    int part,
    PartOutcome outcome, {
    required bool resetSeen,
    required bool singlePart,
  }) async {
    final current = await load(uid, part) ?? const PartProgress();
    final updated = applyPartOutcome(
      current,
      outcome,
      resetSeen: resetSeen,
      singlePart: singlePart,
    );
    await save(uid, part, updated);
    return updated;
  }
}

/// Mirrors `ProgressRepository.saveSession` progress rules.
PartProgress applyPartOutcome(
  PartProgress current,
  PartOutcome outcome, {
  required bool resetSeen,
  required bool singlePart,
}) {
  final newlySeen = outcome.groupIds.toSet();
  final reset = resetSeen && singlePart;
  final seen = reset ? newlySeen : {...current.seenGroupIds, ...newlySeen};
  final wrong = {...current.wrongQuestionKeys, ...outcome.wrongQuestionKeys}
    ..removeAll(outcome.correctQuestionKeys);
  final attempted = {
    ...current.attemptedGroupIds,
    ...outcome.attemptedGroupIds,
  };
  return current.copyWith(
    seenGroupIds: seen,
    attemptedGroupIds: attempted,
    wrongQuestionKeys: wrong,
    cycle: reset ? current.cycle + 1 : current.cycle,
  );
}
