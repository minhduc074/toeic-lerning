// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'study_group.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GroupMember _$GroupMemberFromJson(Map<String, dynamic> json) => _GroupMember(
  name: json['name'] as String?,
  photoUrl: json['photoUrl'] as String?,
  joinedAt: const TimestampConverter().fromJson(json['joinedAt']),
  viaCode: json['viaCode'] as String?,
);

Map<String, dynamic> _$GroupMemberToJson(_GroupMember instance) =>
    <String, dynamic>{
      'name': instance.name,
      'photoUrl': instance.photoUrl,
      'joinedAt': const TimestampConverter().toJson(instance.joinedAt),
      'viaCode': instance.viaCode,
    };

_StudyGroup _$StudyGroupFromJson(Map<String, dynamic> json) => _StudyGroup(
  id: json['id'] as String,
  name: json['name'] as String,
  ownerUid: json['ownerUid'] as String,
  code: json['code'] as String,
  memberUids:
      (json['memberUids'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  members:
      (json['members'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, GroupMember.fromJson(e as Map<String, dynamic>)),
      ) ??
      const {},
  activeRoundId: json['activeRoundId'] as String?,
  createdAt: const TimestampConverter().fromJson(json['createdAt']),
  updatedAt: const TimestampConverter().fromJson(json['updatedAt']),
);

Map<String, dynamic> _$StudyGroupToJson(_StudyGroup instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'ownerUid': instance.ownerUid,
      'code': instance.code,
      'memberUids': instance.memberUids,
      'members': instance.members,
      'activeRoundId': instance.activeRoundId,
      'createdAt': const TimestampConverter().toJson(instance.createdAt),
      'updatedAt': const TimestampConverter().toJson(instance.updatedAt),
    };

_GroupRound _$GroupRoundFromJson(Map<String, dynamic> json) => _GroupRound(
  id: json['id'] as String,
  testId: json['testId'] as String,
  section: $enumDecode(_$ExamSectionEnumMap, json['section']),
  qStart: (json['qStart'] as num).toInt(),
  qEnd: (json['qEnd'] as num).toInt(),
  groupIds:
      (json['groupIds'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  questionCount: (json['questionCount'] as num?)?.toInt() ?? 0,
  leaderAudio: json['leaderAudio'] as bool? ?? false,
  status:
      $enumDecodeNullable(_$RoundStatusEnumMap, json['status']) ??
      RoundStatus.lobby,
  createdBy: json['createdBy'] as String?,
  createdAt: const TimestampConverter().fromJson(json['createdAt']),
  startedAt: const TimestampConverter().fromJson(json['startedAt']),
  closedAt: const TimestampConverter().fromJson(json['closedAt']),
);

Map<String, dynamic> _$GroupRoundToJson(_GroupRound instance) =>
    <String, dynamic>{
      'id': instance.id,
      'testId': instance.testId,
      'section': _$ExamSectionEnumMap[instance.section]!,
      'qStart': instance.qStart,
      'qEnd': instance.qEnd,
      'groupIds': instance.groupIds,
      'questionCount': instance.questionCount,
      'leaderAudio': instance.leaderAudio,
      'status': _$RoundStatusEnumMap[instance.status]!,
      'createdBy': instance.createdBy,
      'createdAt': const TimestampConverter().toJson(instance.createdAt),
      'startedAt': const TimestampConverter().toJson(instance.startedAt),
      'closedAt': const TimestampConverter().toJson(instance.closedAt),
    };

const _$ExamSectionEnumMap = {
  ExamSection.listening: 'listening',
  ExamSection.reading: 'reading',
};

const _$RoundStatusEnumMap = {
  RoundStatus.lobby: 'lobby',
  RoundStatus.running: 'running',
  RoundStatus.closed: 'closed',
};

_RoundParticipant _$RoundParticipantFromJson(Map<String, dynamic> json) =>
    _RoundParticipant(
      uid: json['uid'] as String,
      name: json['name'] as String?,
      photoUrl: json['photoUrl'] as String?,
      audioMode:
          $enumDecodeNullable(_$AudioRoleEnumMap, json['audioMode']) ??
          AudioRole.own,
      status:
          $enumDecodeNullable(_$ParticipantStatusEnumMap, json['status']) ??
          ParticipantStatus.joined,
      total: (json['total'] as num?)?.toInt() ?? 0,
      sessionId: json['sessionId'] as String?,
      showScore: json['showScore'] as bool? ?? false,
      correct: (json['correct'] as num?)?.toInt(),
      durationSec: (json['durationSec'] as num?)?.toInt(),
      joinedAt: const TimestampConverter().fromJson(json['joinedAt']),
      submittedAt: const TimestampConverter().fromJson(json['submittedAt']),
    );

Map<String, dynamic> _$RoundParticipantToJson(_RoundParticipant instance) =>
    <String, dynamic>{
      'uid': instance.uid,
      'name': instance.name,
      'photoUrl': instance.photoUrl,
      'audioMode': _$AudioRoleEnumMap[instance.audioMode]!,
      'status': _$ParticipantStatusEnumMap[instance.status]!,
      'total': instance.total,
      'sessionId': instance.sessionId,
      'showScore': instance.showScore,
      'correct': instance.correct,
      'durationSec': instance.durationSec,
      'joinedAt': const TimestampConverter().toJson(instance.joinedAt),
      'submittedAt': const TimestampConverter().toJson(instance.submittedAt),
    };

const _$AudioRoleEnumMap = {
  AudioRole.own: 'own',
  AudioRole.speaker: 'speaker',
  AudioRole.host: 'host',
};

const _$ParticipantStatusEnumMap = {
  ParticipantStatus.joined: 'joined',
  ParticipantStatus.doing: 'doing',
  ParticipantStatus.submitted: 'submitted',
};
