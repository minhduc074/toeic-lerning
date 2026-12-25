import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'converters.dart';

/// `users/{uid}/sessions/{id}` + `partProgress/{part}`.
/// See docs/DESIGN.md §5.1.

part 'practice_session.freezed.dart';
part 'practice_session.g.dart';

enum SessionMode { practice, test }

enum SessionSource { fresh, mixed, wrong, exam }

/// Backward-compatible session source decoding. Early builds wrote the fresh
/// source as `new`; current code writes the enum name `fresh`.
class SessionSourceConverter implements JsonConverter<SessionSource, Object?> {
  const SessionSourceConverter();

  @override
  SessionSource fromJson(Object? json) => switch (json) {
    'new' || 'fresh' => SessionSource.fresh,
    'mixed' => SessionSource.mixed,
    'wrong' => SessionSource.wrong,
    'exam' => SessionSource.exam,
    _ => SessionSource.fresh,
  };

  @override
  Object? toJson(SessionSource source) => source.name;
}

/// Per-part outcome of a finished session. Normal sessions have one entry;
/// full exam sessions have one entry per part in the section.
class PartOutcome {
  const PartOutcome({
    required this.groupIds,
    required this.correct,
    required this.total,
    required this.wrongQuestionKeys,
    required this.correctQuestionKeys,
  });

  final List<String> groupIds;
  final int correct;
  final int total;
  final Set<String> wrongQuestionKeys;
  final Set<String> correctQuestionKeys;
}

@Freezed(fromJson: true, toJson: true)
abstract class PracticeSession with _$PracticeSession {
  const factory PracticeSession({
    required String id,
    required int part,
    required SessionMode mode,
    @SessionSourceConverter() required SessionSource source,

    /// For full-exam sessions: `listening`/`reading` and the source exam id
    /// (e.g. `T01`). Null for ordinary part practice.
    String? section,
    String? testId,

    /// Question-number range of a partial exam session (null = whole section).
    int? qStart,
    int? qEnd,
    String? studyGroupId,
    String? roundId,
    String? groupAudioRole,

    /// Parts actually represented in [groupIds] (normally just `[part]`).
    @Default([]) List<int> parts,
    @Default([]) List<String> groupIds,

    /// `groupId#questionNo` → chosen option key.
    @Default({}) Map<String, String> answers,
    @Default(0) int correct,
    @Default(0) int total,
    @Default(0) int durationSec,
    @TimestampConverter() DateTime? startedAt,
    @TimestampConverter() DateTime? finishedAt,
  }) = _PracticeSession;

  factory PracticeSession.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      PracticeSession.fromJson({'id': doc.id, ...?doc.data()});

  factory PracticeSession.fromJson(Map<String, dynamic> json) =>
      _$PracticeSessionFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class PartProgress with _$PartProgress {
  const factory PartProgress({
    @StringSetConverter() @Default({}) Set<String> seenGroupIds,

    /// `groupId#questionNo` of questions answered wrong.
    @StringSetConverter() @Default({}) Set<String> wrongQuestionKeys,
    @Default(0) int cycle,
  }) = _PartProgress;

  factory PartProgress.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      PartProgress.fromJson(doc.data() ?? const {});

  factory PartProgress.fromJson(Map<String, dynamic> json) =>
      _$PartProgressFromJson(json);
}
