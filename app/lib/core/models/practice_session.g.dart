// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'practice_session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PracticeSession _$PracticeSessionFromJson(Map<String, dynamic> json) =>
    _PracticeSession(
      id: json['id'] as String,
      part: (json['part'] as num).toInt(),
      mode: $enumDecode(_$SessionModeEnumMap, json['mode']),
      source: const SessionSourceConverter().fromJson(json['source']),
      section: json['section'] as String?,
      testId: json['testId'] as String?,
      qStart: (json['qStart'] as num?)?.toInt(),
      qEnd: (json['qEnd'] as num?)?.toInt(),
      studyGroupId: json['studyGroupId'] as String?,
      roundId: json['roundId'] as String?,
      groupAudioRole: json['groupAudioRole'] as String?,
      parts:
          (json['parts'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
      groupIds:
          (json['groupIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      answers:
          (json['answers'] as Map<String, dynamic>?)?.map(
            (k, e) => MapEntry(k, e as String),
          ) ??
          const {},
      correct: (json['correct'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      durationSec: (json['durationSec'] as num?)?.toInt() ?? 0,
      startedAt: const TimestampConverter().fromJson(json['startedAt']),
      finishedAt: const TimestampConverter().fromJson(json['finishedAt']),
    );

Map<String, dynamic> _$PracticeSessionToJson(_PracticeSession instance) =>
    <String, dynamic>{
      'id': instance.id,
      'part': instance.part,
      'mode': _$SessionModeEnumMap[instance.mode]!,
      'source': const SessionSourceConverter().toJson(instance.source),
      'section': instance.section,
      'testId': instance.testId,
      'qStart': instance.qStart,
      'qEnd': instance.qEnd,
      'studyGroupId': instance.studyGroupId,
      'roundId': instance.roundId,
      'groupAudioRole': instance.groupAudioRole,
      'parts': instance.parts,
      'groupIds': instance.groupIds,
      'answers': instance.answers,
      'correct': instance.correct,
      'total': instance.total,
      'durationSec': instance.durationSec,
      'startedAt': const TimestampConverter().toJson(instance.startedAt),
      'finishedAt': const TimestampConverter().toJson(instance.finishedAt),
    };

const _$SessionModeEnumMap = {
  SessionMode.practice: 'practice',
  SessionMode.test: 'test',
};

_PartProgress _$PartProgressFromJson(Map<String, dynamic> json) =>
    _PartProgress(
      seenGroupIds: json['seenGroupIds'] == null
          ? const {}
          : const StringSetConverter().fromJson(json['seenGroupIds']),
      attemptedGroupIds: json['attemptedGroupIds'] == null
          ? const {}
          : const StringSetConverter().fromJson(json['attemptedGroupIds']),
      wrongQuestionKeys: json['wrongQuestionKeys'] == null
          ? const {}
          : const StringSetConverter().fromJson(json['wrongQuestionKeys']),
      cycle: (json['cycle'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$PartProgressToJson(_PartProgress instance) =>
    <String, dynamic>{
      'seenGroupIds': const StringSetConverter().toJson(instance.seenGroupIds),
      'attemptedGroupIds': const StringSetConverter().toJson(
        instance.attemptedGroupIds,
      ),
      'wrongQuestionKeys': const StringSetConverter().toJson(
        instance.wrongQuestionKeys,
      ),
      'cycle': instance.cycle,
    };
