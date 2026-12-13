import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/exam.dart';
import '../models/study_group.dart';

/// Name/photo a user shares with the groups they join.
typedef GroupProfile = ({String uid, String? name, String? photoUrl});

/// Reads/writes study groups, join codes, rounds and participants
/// (DESIGN §18). Membership checks live in `firestore.rules`.
class StudyGroupRepository {
  StudyGroupRepository(this._db, {Random? random})
    : _random = random ?? Random.secure();

  final FirebaseFirestore _db;
  final Random _random;

  static const _codeAttempts = 5;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _db.collection('studyGroups');

  CollectionReference<Map<String, dynamic>> get _codes =>
      _db.collection('groupCodes');

  CollectionReference<Map<String, dynamic>> _rounds(String gid) =>
      _groups.doc(gid).collection('rounds');

  CollectionReference<Map<String, dynamic>> _participants(
    String gid,
    String rid,
  ) => _rounds(gid).doc(rid).collection('participants');

  static Map<String, Object?> _memberData(GroupProfile me, String code) => {
    'name': me.name,
    'photoUrl': me.photoUrl,
    'joinedAt': FieldValue.serverTimestamp(),
    'viaCode': code,
  };

  // ---- groups --------------------------------------------------------------

  /// Groups the user belongs to, most recently active first.
  Stream<List<StudyGroup>> watchMyGroups(String uid, {int limit = 20}) =>
      _groups
          .where('memberUids', arrayContains: uid)
          .orderBy('updatedAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((s) => [for (final d in s.docs) StudyGroup.fromDoc(d)]);

  /// Live group doc; null once it is deleted. Errors (permission denied)
  /// after the user leaves or is removed.
  Stream<StudyGroup?> watchGroup(String gid) => _groups
      .doc(gid)
      .snapshots()
      .map((d) => d.exists ? StudyGroup.fromDoc(d) : null);

  /// Group preview behind a join code, or null when the code is unknown.
  Future<GroupCodeInfo?> lookupCode(String code) async {
    final snap = await _codes.doc(code).get();
    return snap.exists ? GroupCodeInfo.fromDoc(snap) : null;
  }

  /// Runs [write] with a fresh unused join code; retries on collisions.
  Future<String> _withNewCode(
    void Function(Transaction tx, String code) write,
  ) async {
    for (var attempt = 0; attempt < _codeAttempts; attempt++) {
      final code = generateJoinCode(_random);
      final codeRef = _codes.doc(code);
      final created = await _db.runTransaction<bool>((tx) async {
        if ((await tx.get(codeRef)).exists) return false;
        write(tx, code);
        return true;
      });
      if (created) return code;
    }
    throw StateError('Không tạo được mã nhóm, thử lại sau.');
  }

  /// Creates a group owned by [me] and returns its id.
  Future<String> createGroup({
    required GroupProfile me,
    required String name,
  }) async {
    final ref = _groups.doc();
    await _withNewCode((tx, code) {
      tx.set(ref, {
        'name': name,
        'ownerUid': me.uid,
        'code': code,
        'memberUids': [me.uid],
        'members': {me.uid: _memberData(me, code)},
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.set(_codes.doc(code), {
        'groupId': ref.id,
        'ownerUid': me.uid,
        'name': name,
        'ownerName': me.name,
      });
    });
    return ref.id;
  }

  /// Adds [me] to the group behind [info]. Idempotent for current members.
  /// Fails with permission-denied when the code changed or the group is full.
  Future<void> join({required GroupCodeInfo info, required GroupProfile me}) =>
      _groups.doc(info.groupId).update({
        'memberUids': FieldValue.arrayUnion([me.uid]),
        'members.${me.uid}': _memberData(me, info.code),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// Leave (self) or kick (owner). The owner cannot remove themselves.
  Future<void> removeMember(String gid, String uid) => _groups.doc(gid).update({
    'memberUids': FieldValue.arrayRemove([uid]),
    'members.$uid': FieldValue.delete(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> rename(StudyGroup group, String name) {
    final batch = _db.batch()
      ..update(_groups.doc(group.id), {
        'name': name,
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..update(_codes.doc(group.code), {'name': name});
    return batch.commit();
  }

  /// Replaces the join code; the old one stops working (also for members who
  /// were removed and still know the group id).
  Future<String> rotateCode(StudyGroup group) => _withNewCode((tx, code) {
    tx.set(_codes.doc(code), {
      'groupId': group.id,
      'ownerUid': group.ownerUid,
      'name': group.name,
      'ownerName': group.memberName(group.ownerUid),
    });
    tx.delete(_codes.doc(group.code));
    tx.update(_groups.doc(group.id), {
      'code': code,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });

  /// Hands the group to another current member.
  Future<void> transferOwnership(StudyGroup group, String newOwnerUid) {
    final batch = _db.batch()
      ..update(_groups.doc(group.id), {
        'ownerUid': newOwnerUid,
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..update(_codes.doc(group.code), {
        'ownerUid': newOwnerUid,
        'ownerName': group.memberName(newOwnerUid),
      });
    return batch.commit();
  }

  /// Deletes the group with its rounds/participants and join code. There
  /// are no Cloud Functions, so subcollections are removed from the client.
  Future<void> deleteGroup(StudyGroup group) async {
    final rounds = await _rounds(group.id).get();
    for (final round in rounds.docs) {
      await _deleteRound(round.reference);
    }
    final batch = _db.batch()
      ..delete(_codes.doc(group.code))
      ..delete(_groups.doc(group.id));
    await batch.commit();
  }

  Future<void> _deleteRound(DocumentReference<Map<String, dynamic>> ref) async {
    final people = await ref.collection('participants').get();
    final batch = _db.batch();
    for (final p in people.docs) {
      batch.delete(p.reference);
    }
    batch.delete(ref);
    await batch.commit();
  }

  // ---- rounds --------------------------------------------------------------

  /// Opens a new round (closing the previous open one) and returns its id.
  Future<String> createRound({
    required StudyGroup group,
    required String createdBy,
    required String testId,
    required ExamSection section,
    required int qStart,
    required int qEnd,
    required List<String> groupIds,
    required int questionCount,
    required bool leaderAudio,
  }) async {
    final ref = _rounds(group.id).doc();
    final batch = _db.batch()
      ..set(ref, {
        'testId': testId,
        'section': section.name,
        'qStart': qStart,
        'qEnd': qEnd,
        'groupIds': groupIds,
        'questionCount': questionCount,
        'leaderAudio': leaderAudio && section == ExamSection.listening,
        'status': RoundStatus.lobby.name,
        'createdBy': createdBy,
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..update(_groups.doc(group.id), {
        'activeRoundId': ref.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    final previous = group.activeRoundId;
    if (previous != null) {
      batch.update(_rounds(group.id).doc(previous), {
        'status': RoundStatus.closed.name,
        'closedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    _pruneRounds(group.id).ignore();
    return ref.id;
  }

  /// Keeps the newest [maxGroupRounds] rounds. Best effort.
  Future<void> _pruneRounds(String gid) async {
    final snap = await _rounds(
      gid,
    ).orderBy('createdAt', descending: true).limit(maxGroupRounds + 10).get();
    for (final old in snap.docs.skip(maxGroupRounds)) {
      await _deleteRound(old.reference);
    }
  }

  Future<void> startRound(String gid, String rid) =>
      _rounds(gid).doc(rid).update({
        'status': RoundStatus.running.name,
        'startedAt': FieldValue.serverTimestamp(),
      });

  Future<void> closeRound(StudyGroup group, String rid) {
    final batch = _db.batch()
      ..update(_rounds(group.id).doc(rid), {
        'status': RoundStatus.closed.name,
        'closedAt': FieldValue.serverTimestamp(),
      });
    if (group.activeRoundId == rid) {
      batch.update(_groups.doc(group.id), {
        'activeRoundId': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }

  Stream<GroupRound?> watchRound(String gid, String rid) => _rounds(
    gid,
  ).doc(rid).snapshots().map((d) => d.exists ? GroupRound.fromDoc(d) : null);

  /// Latest rounds of a group, newest first (group history).
  Stream<List<GroupRound>> watchRecentRounds(String gid, {int limit = 10}) =>
      _rounds(gid)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((s) => [for (final d in s.docs) GroupRound.fromDoc(d)]);

  // ---- participants --------------------------------------------------------

  Stream<List<RoundParticipant>> watchParticipants(String gid, String rid) =>
      _participants(gid, rid).snapshots().map(
        (s) => [for (final d in s.docs) RoundParticipant.fromDoc(d)],
      );

  /// Enters the round lobby (or changes the audio choice when re-entering).
  /// A submitted participant keeps their result untouched.
  Future<void> joinRound({
    required String gid,
    required String rid,
    required GroupProfile me,
    required AudioRole audioMode,
  }) {
    final ref = _participants(gid, rid).doc(me.uid);
    return _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        tx.set(ref, {
          'name': me.name,
          'photoUrl': me.photoUrl,
          'audioMode': audioMode.name,
          'status': ParticipantStatus.joined.name,
          'total': 0,
          'showScore': false,
          'joinedAt': FieldValue.serverTimestamp(),
        });
      } else if (RoundParticipant.fromDoc(snap).status !=
          ParticipantStatus.submitted) {
        tx.update(ref, {'audioMode': audioMode.name});
      }
    });
  }

  Future<void> setAudioMode(
    String gid,
    String rid,
    String uid,
    AudioRole audioMode,
  ) => _participants(gid, rid).doc(uid).update({'audioMode': audioMode.name});

  /// The participant opened the questions.
  Future<void> markDoing({
    required String gid,
    required String rid,
    required String uid,
    required String sessionId,
    required int total,
  }) => _participants(gid, rid).doc(uid).update({
    'status': ParticipantStatus.doing.name,
    'sessionId': sessionId,
    'total': total,
  });

  /// Records a finished attempt. The score is written only when
  /// [showScore] is on; otherwise it stays in the user's own session.
  Future<void> submit({
    required String gid,
    required String rid,
    required GroupProfile me,
    required AudioRole audioMode,
    required String sessionId,
    required int total,
    required int correct,
    required int durationSec,
    bool showScore = false,
  }) => _participants(gid, rid).doc(me.uid).set({
    'name': me.name,
    'photoUrl': me.photoUrl,
    'audioMode': audioMode.name,
    'status': ParticipantStatus.submitted.name,
    'sessionId': sessionId,
    'total': total,
    'submittedAt': FieldValue.serverTimestamp(),
    ..._scoreFields(showScore, correct, durationSec),
  }, SetOptions(merge: true));

  /// Shows/hides the user's score on the round board. Hiding deletes the
  /// score fields from the shared document.
  Future<void> setShowScore({
    required String gid,
    required String rid,
    required String uid,
    required bool show,
    int? correct,
    int? durationSec,
  }) => _participants(
    gid,
    rid,
  ).doc(uid).update(_scoreFields(show, correct, durationSec));

  static Map<String, Object?> _scoreFields(
    bool show,
    int? correct,
    int? durationSec,
  ) => {
    'showScore': show,
    'correct': show ? correct : FieldValue.delete(),
    'durationSec': show ? durationSec : FieldValue.delete(),
  };
}
