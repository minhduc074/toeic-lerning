import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'converters.dart';

/// Question bank models — mirror the `questionGroups` collection.
/// See docs/DESIGN.md §5.1.

part 'question_group.freezed.dart';
part 'question_group.g.dart';

enum GroupStatus { draft, review, published, archived }

enum SourceKind { test, generated }

enum ExplanationStatus { none, draft, reviewed }

@Freezed(fromJson: true, toJson: true)
abstract class QuestionOption with _$QuestionOption {
  const factory QuestionOption({required String key, required String text}) =
      _QuestionOption;

  factory QuestionOption.fromJson(Map<String, dynamic> json) =>
      _$QuestionOptionFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class VocabItem with _$VocabItem {
  const factory VocabItem({required String word, required String meaningVi}) =
      _VocabItem;

  factory VocabItem.fromJson(Map<String, dynamic> json) =>
      _$VocabItemFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class Question with _$Question {
  const Question._();

  const factory Question({
    required int no,
    @Default('') String prompt, // empty for P1/P2 (audio-only)
    @Default([]) List<QuestionOption> options,
    required String answer, // 'A' | 'B' | 'C' | 'D'
    String? explanation,
    String? explanationVi,
    @Default([]) List<VocabItem> vocab,
    @Default([]) List<String> tags,
  }) = _Question;

  /// `groupId#questionNo` identifies an answered question in user progress.
  String get key => '#$no';

  factory Question.fromJson(Map<String, dynamic> json) =>
      _$QuestionFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class Passage with _$Passage {
  const factory Passage({
    required String type, // 'email' | 'article' | 'notice' | 'chat' | ...
    String? title,
    required String body, // markdown-ish text
  }) = _Passage;

  factory Passage.fromJson(Map<String, dynamic> json) =>
      _$PassageFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class GroupSource with _$GroupSource {
  const factory GroupSource({
    required SourceKind kind,
    String? testId,
    int? qStart,
    int? qEnd,
  }) = _GroupSource;

  factory GroupSource.fromJson(Map<String, dynamic> json) =>
      _$GroupSourceFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
abstract class QuestionGroup with _$QuestionGroup {
  const QuestionGroup._();

  const factory QuestionGroup({
    required String id,
    required int part, // 1..7
    @Default(GroupStatus.draft) GroupStatus status,
    String? audioPath, // storage path e.g. 'audio/t01/p3/q032-034.mp3'
    @Default([]) List<String> imagePaths,
    @Default([]) List<Passage> passages,
    String? transcript,
    String? transcriptVi,
    @Default(ExplanationStatus.none) ExplanationStatus explanationStatus,
    String? explanationModel,
    @TimestampConverter() DateTime? explanationUpdatedAt,
    @Default([]) List<Question> questions,
    GroupSource? source,
    @Default(3) int difficulty, // 1..5
    /// Suggested audio recut range written from admin import review.
    /// Kept as a small map because this is an operations/handoff payload,
    /// not learner-facing content.
    Map<String, dynamic>? recut,
  }) = _QuestionGroup;

  int get questionCount => questions.length;
  bool get hasAudio => audioPath != null;

  factory QuestionGroup.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      QuestionGroup.fromJson({'id': doc.id, ...?doc.data()});

  factory QuestionGroup.fromJson(Map<String, dynamic> json) =>
      _$QuestionGroupFromJson(json);
}
