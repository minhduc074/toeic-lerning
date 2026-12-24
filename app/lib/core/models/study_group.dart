import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'converters.dart';
import 'exam.dart';

/// Study groups: `studyGroups/{gid}`, `groupCodes/{code}`,
/// `studyGroups/{gid}/rounds/{rid}/participants/{uid}`.
/// See docs/DESIGN.md §18.

part 'study_group.freezed.dart';
part 'study_group.g.dart';

/// Members are stored in the group doc, so the group size is capped.
const maxGroupMembers = 50;

/// Rounds kept per group; older ones are pruned when a new round starts.
const maxGroupRounds = 20;

const maxGroupNameLength = 60;

/// Join codes are numeric so they are fast to type on phones. Leading zeroes
/// are significant, so the code is always handled as a string.
const joinCodeDigits = '0123456789';
const joinCodeLength = 6;

String generateJoinCode([Random? random]) {
  final rnd = random ?? Random.secure();
  return String.fromCharCodes([
    for (var i = 0; i < joinCodeLength; i++)
      joinCodeDigits.codeUnitAt(rnd.nextInt(joinCodeDigits.length)),
  ]);
}

/// Canonical form of a typed join code (spaces/dashes ignored), or null when
/// it is not exactly six digits.
String? normalizeJoinCode(String input) {
  final code = input.replaceAll(RegExp(r'[\s-]'), '');
  if (code.length != joinCodeLength) return null;
  return code.split('').every(joinCodeDigits.contains) ? code : null;
}

/// Official TOEIC question numbers of each part, for quick range chips.
const partQuestionRanges = <int, (int, int)>{
  1: (1, 6),
  2: (7, 31),
  3: (32, 70),
  4: (71, 100),
  5: (101, 130),
  6: (131, 146),
  7: (147, 200),
};

/// Stored names can be blank (accounts without a profile name), so the UI
/// always needs a non-empty label.
String groupMemberName(String? name) {
  final trimmed = name?.trim();
  return trimmed == null || trimmed.isEmpty ? 'Thành viên' : trimmed;
}

/// Picks the first non-empty name from profile, auth account and email.
String resolveGroupProfileName({
  String? profileName,
  String? authName,
  String? email,
}) {
  for (final candidate in [profileName, authName, email?.split('@').first]) {
    final trimmed = candidate?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
  }
  return 'Thành viên';
}

@Freezed(fromJson: true, toJson: true)
abstract class GroupMember with _$GroupMember {
  const factory GroupMember({
    String? name,
    String? photoUrl,
    @TimestampConverter() DateTime? joinedAt,

    /// Join code used to enter; rules require the group's current code.
    String? viaCode,
  }) = _GroupMember;

  factory GroupMember.fromJson(Map<String, dynamic> json) =>
      _$GroupMemberFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class StudyGroup with _$StudyGroup {
  const StudyGroup._();

  const factory StudyGroup({
    required String id,
    required String name,
    required String ownerUid,
    required String code,
    @Default([]) List<String> memberUids,
    @Default({}) Map<String, GroupMember> members,
    String? activeRoundId,
    @TimestampConverter() DateTime? createdAt,
    @TimestampConverter() DateTime? updatedAt,
  }) = _StudyGroup;

  bool isOwner(String? uid) => uid != null && uid == ownerUid;
  bool isMember(String? uid) => uid != null && memberUids.contains(uid);
  bool get isFull => memberUids.length >= maxGroupMembers;

  String memberName(String uid) => groupMemberName(members[uid]?.name);

  /// Owner first, then members in join order.
  List<String> get orderedMemberUids {
    final others = memberUids.where((u) => u != ownerUid).toList()
      ..sort((a, b) {
        final ja = members[a]?.joinedAt;
        final jb = members[b]?.joinedAt;
        if (ja == null || jb == null) return 0;
        return ja.compareTo(jb);
      });
    return [if (memberUids.contains(ownerUid)) ownerUid, ...others];
  }

  factory StudyGroup.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      StudyGroup.fromJson({'id': doc.id, ...?doc.data()});

  factory StudyGroup.fromJson(Map<String, dynamic> json) =>
      _$StudyGroupFromJson(json);
}

/// Public preview of a group behind a join code (`groupCodes/{code}`).
class GroupCodeInfo {
  const GroupCodeInfo({
    required this.code,
    required this.groupId,
    required this.name,
    this.ownerName,
  });

  final String code;
  final String groupId;
  final String name;
  final String? ownerName;

  factory GroupCodeInfo.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return GroupCodeInfo(
      code: doc.id,
      groupId: data['groupId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      ownerName: data['ownerName'] as String?,
    );
  }
}

enum RoundStatus { lobby, running, closed }

@Freezed(fromJson: true, toJson: true)
abstract class GroupRound with _$GroupRound {
  const GroupRound._();

  const factory GroupRound({
    required String id,
    required String testId,
    required ExamSection section,
    required int qStart,
    required int qEnd,

    /// Fixed at creation so every member gets the same questions.
    @Default([]) List<String> groupIds,
    @Default(0) int questionCount,

    /// The owner's device plays the audio aloud for the room (listening).
    @Default(false) bool leaderAudio,
    @Default(RoundStatus.lobby) RoundStatus status,
    String? createdBy,
    @TimestampConverter() DateTime? createdAt,
    @TimestampConverter() DateTime? startedAt,
    @TimestampConverter() DateTime? closedAt,
  }) = _GroupRound;

  bool get isOpen => status != RoundStatus.closed;

  bool get isFullSection =>
      qStart == section.firstQuestionNo && qEnd == section.lastQuestionNo;

  /// e.g. `T03 · Listening · câu 32–70`.
  String get label =>
      '${examTestShortLabel(testId)} · ${section.label} · câu $qStart–$qEnd';

  factory GroupRound.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      GroupRound.fromJson({'id': doc.id, ...?doc.data()});

  factory GroupRound.fromJson(Map<String, dynamic> json) =>
      _$GroupRoundFromJson(json);
}

/// How a participant hears the audio: own device (one play), the owner's
/// speaker (no player), or the owner's device itself (full player).
enum AudioRole { own, speaker, host }

enum ParticipantStatus { joined, doing, submitted }

@Freezed(fromJson: true, toJson: true)
abstract class RoundParticipant with _$RoundParticipant {
  const RoundParticipant._();

  const factory RoundParticipant({
    required String uid,
    String? name,
    String? photoUrl,
    @Default(AudioRole.own) AudioRole audioMode,
    @Default(ParticipantStatus.joined) ParticipantStatus status,
    @Default(0) int total,
    String? sessionId,

    /// Off by default. While off, [correct]/[durationSec] are absent from the
    /// document itself (not only hidden in the UI).
    @Default(false) bool showScore,
    int? correct,
    int? durationSec,
    @TimestampConverter() DateTime? joinedAt,
    @TimestampConverter() DateTime? submittedAt,
  }) = _RoundParticipant;

  bool get submitted => status == ParticipantStatus.submitted;
  bool get scoreVisible => showScore && correct != null;

  factory RoundParticipant.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) => RoundParticipant.fromJson({'uid': doc.id, ...?doc.data()});

  factory RoundParticipant.fromJson(Map<String, dynamic> json) =>
      _$RoundParticipantFromJson(json);
}

/// Result board order: visible scores first (more correct, then faster),
/// then submitted-but-hidden, then members still working; names break ties.
List<RoundParticipant> sortRoundResults(Iterable<RoundParticipant> people) {
  int tier(RoundParticipant p) => p.scoreVisible
      ? 0
      : p.submitted
      ? 1
      : 2;
  String nameOf(RoundParticipant p) => (p.name ?? '').toLowerCase();
  return people.toList()..sort((a, b) {
    final byTier = tier(a).compareTo(tier(b));
    if (byTier != 0) return byTier;
    if (tier(a) == 0) {
      final byCorrect = b.correct!.compareTo(a.correct!);
      if (byCorrect != 0) return byCorrect;
      final byTime = (a.durationSec ?? 1 << 30).compareTo(
        b.durationSec ?? 1 << 30,
      );
      if (byTime != 0) return byTime;
    }
    return nameOf(a).compareTo(nameOf(b));
  });
}
