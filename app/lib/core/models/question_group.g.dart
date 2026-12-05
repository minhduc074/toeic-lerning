// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'question_group.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_QuestionOption _$QuestionOptionFromJson(Map<String, dynamic> json) =>
    _QuestionOption(key: json['key'] as String, text: json['text'] as String);

Map<String, dynamic> _$QuestionOptionToJson(_QuestionOption instance) =>
    <String, dynamic>{'key': instance.key, 'text': instance.text};

_VocabItem _$VocabItemFromJson(Map<String, dynamic> json) => _VocabItem(
  word: json['word'] as String,
  meaningVi: json['meaningVi'] as String,
);

Map<String, dynamic> _$VocabItemToJson(_VocabItem instance) =>
    <String, dynamic>{'word': instance.word, 'meaningVi': instance.meaningVi};

_Question _$QuestionFromJson(Map<String, dynamic> json) => _Question(
  no: (json['no'] as num).toInt(),
  prompt: json['prompt'] as String? ?? '',
  options:
      (json['options'] as List<dynamic>?)
          ?.map((e) => QuestionOption.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  answer: json['answer'] as String,
  explanation: json['explanation'] as String?,
  explanationVi: json['explanationVi'] as String?,
  vocab:
      (json['vocab'] as List<dynamic>?)
          ?.map((e) => VocabItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
);

Map<String, dynamic> _$QuestionToJson(_Question instance) => <String, dynamic>{
  'no': instance.no,
  'prompt': instance.prompt,
  'options': instance.options,
  'answer': instance.answer,
  'explanation': instance.explanation,
  'explanationVi': instance.explanationVi,
  'vocab': instance.vocab,
  'tags': instance.tags,
};

_Passage _$PassageFromJson(Map<String, dynamic> json) => _Passage(
  type: json['type'] as String,
  title: json['title'] as String?,
  body: json['body'] as String,
);

Map<String, dynamic> _$PassageToJson(_Passage instance) => <String, dynamic>{
  'type': instance.type,
  'title': instance.title,
  'body': instance.body,
};

_GroupSource _$GroupSourceFromJson(Map<String, dynamic> json) => _GroupSource(
  kind: $enumDecode(_$SourceKindEnumMap, json['kind']),
  testId: json['testId'] as String?,
  qStart: (json['qStart'] as num?)?.toInt(),
  qEnd: (json['qEnd'] as num?)?.toInt(),
);

Map<String, dynamic> _$GroupSourceToJson(_GroupSource instance) =>
    <String, dynamic>{
      'kind': _$SourceKindEnumMap[instance.kind]!,
      'testId': instance.testId,
      'qStart': instance.qStart,
      'qEnd': instance.qEnd,
    };

const _$SourceKindEnumMap = {
  SourceKind.test: 'test',
  SourceKind.generated: 'generated',
};

_QuestionGroup _$QuestionGroupFromJson(Map<String, dynamic> json) =>
    _QuestionGroup(
      id: json['id'] as String,
      part: (json['part'] as num).toInt(),
      status:
          $enumDecodeNullable(_$GroupStatusEnumMap, json['status']) ??
          GroupStatus.draft,
      audioPath: json['audioPath'] as String?,
      imagePaths:
          (json['imagePaths'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      passages:
          (json['passages'] as List<dynamic>?)
              ?.map((e) => Passage.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      transcript: json['transcript'] as String?,
      transcriptVi: json['transcriptVi'] as String?,
      explanationStatus:
          $enumDecodeNullable(
            _$ExplanationStatusEnumMap,
            json['explanationStatus'],
          ) ??
          ExplanationStatus.none,
      explanationModel: json['explanationModel'] as String?,
      explanationUpdatedAt: const TimestampConverter().fromJson(
        json['explanationUpdatedAt'],
      ),
      questions:
          (json['questions'] as List<dynamic>?)
              ?.map((e) => Question.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      source: json['source'] == null
          ? null
          : GroupSource.fromJson(json['source'] as Map<String, dynamic>),
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 3,
      recut: json['recut'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$QuestionGroupToJson(
  _QuestionGroup instance,
) => <String, dynamic>{
  'id': instance.id,
  'part': instance.part,
  'status': _$GroupStatusEnumMap[instance.status]!,
  'audioPath': instance.audioPath,
  'imagePaths': instance.imagePaths,
  'passages': instance.passages,
  'transcript': instance.transcript,
  'transcriptVi': instance.transcriptVi,
  'explanationStatus': _$ExplanationStatusEnumMap[instance.explanationStatus]!,
  'explanationModel': instance.explanationModel,
  'explanationUpdatedAt': const TimestampConverter().toJson(
    instance.explanationUpdatedAt,
  ),
  'questions': instance.questions,
  'source': instance.source,
  'difficulty': instance.difficulty,
  'recut': instance.recut,
};

const _$GroupStatusEnumMap = {
  GroupStatus.draft: 'draft',
  GroupStatus.review: 'review',
  GroupStatus.published: 'published',
  GroupStatus.archived: 'archived',
};

const _$ExplanationStatusEnumMap = {
  ExplanationStatus.none: 'none',
  ExplanationStatus.draft: 'draft',
  ExplanationStatus.reviewed: 'reviewed',
};
