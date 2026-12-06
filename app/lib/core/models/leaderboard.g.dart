// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'leaderboard.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LeaderboardEntry _$LeaderboardEntryFromJson(Map<String, dynamic> json) =>
    _LeaderboardEntry(
      uid: json['uid'] as String,
      correct: (json['correct'] as num).toInt(),
      total: (json['total'] as num).toInt(),
      durationSec: (json['durationSec'] as num).toInt(),
      sessionId: json['sessionId'] as String,
      displayName: json['displayName'] as String?,
      photoUrl: json['photoUrl'] as String?,
      anonymous: json['anonymous'] as bool? ?? false,
      updatedAt: const TimestampConverter().fromJson(json['updatedAt']),
    );

Map<String, dynamic> _$LeaderboardEntryToJson(_LeaderboardEntry instance) =>
    <String, dynamic>{
      'uid': instance.uid,
      'correct': instance.correct,
      'total': instance.total,
      'durationSec': instance.durationSec,
      'sessionId': instance.sessionId,
      'displayName': instance.displayName,
      'photoUrl': instance.photoUrl,
      'anonymous': instance.anonymous,
      'updatedAt': const TimestampConverter().toJson(instance.updatedAt),
    };
