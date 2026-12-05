import 'package:cloud_firestore/cloud_firestore.dart';

/// Question bank models — mirror the `questionGroups` collection.
/// See docs/DESIGN.md §5.1.

enum GroupStatus { draft, review, published, archived }

enum SourceKind { test, generated }

class QuestionOption {
  const QuestionOption({required this.key, required this.text});

  final String key; // 'A' | 'B' | 'C' | 'D'
  final String text;

  factory QuestionOption.fromJson(Map<String, dynamic> j) =>
      QuestionOption(key: j['key'] as String, text: (j['text'] ?? '') as String);

  Map<String, dynamic> toJson() => {'key': key, 'text': text};
}

class VocabItem {
  const VocabItem({required this.word, required this.meaningVi});

  final String word;
  final String meaningVi;

  factory VocabItem.fromJson(Map<String, dynamic> j) => VocabItem(
      word: j['word'] as String, meaningVi: (j['meaningVi'] ?? '') as String);

  Map<String, dynamic> toJson() => {'word': word, 'meaningVi': meaningVi};
}

class Question {
  const Question({
    required this.no,
    this.prompt = '',
    this.options = const [],
    required this.answer,
    this.explanation,
    this.explanationVi,
    this.vocab = const [],
    this.tags = const [],
  });

  final int no;
  final String prompt; // empty for P1/P2 (audio-only)
  final List<QuestionOption> options;
  final String answer; // 'A' | 'B' | 'C' | 'D'
  final String? explanation;
  final String? explanationVi;
  final List<VocabItem> vocab;
  final List<String> tags;

  String get key => '#$no'; // groupId + key is unique per user progress

  factory Question.fromJson(Map<String, dynamic> j) => Question(
        no: j['no'] as int,
        prompt: (j['prompt'] ?? '') as String,
        options: [
          for (final o in (j['options'] as List? ?? []))
            QuestionOption.fromJson(Map<String, dynamic>.from(o as Map))
        ],
        answer: j['answer'] as String,
        explanation: j['explanation'] as String?,
        explanationVi: j['explanationVi'] as String?,
        vocab: [
          for (final v in (j['vocab'] as List? ?? []))
            VocabItem.fromJson(Map<String, dynamic>.from(v as Map))
        ],
        tags: [
          for (final t in (j['tags'] as List? ?? [])) t as String,
        ],
      );

  Map<String, dynamic> toJson() => {
        'no': no,
        'prompt': prompt,
        'options': [for (final o in options) o.toJson()],
        'answer': answer,
        if (explanation != null) 'explanation': explanation,
        if (explanationVi != null) 'explanationVi': explanationVi,
        if (vocab.isNotEmpty) 'vocab': [for (final v in vocab) v.toJson()],
        if (tags.isNotEmpty) 'tags': tags,
      };
}

class Passage {
  const Passage({required this.type, this.title, required this.body});

  final String type; // 'email' | 'article' | 'notice' | 'chat' | ...
  final String? title;
  final String body; // markdown-ish text

  factory Passage.fromJson(Map<String, dynamic> j) => Passage(
        type: (j['type'] ?? 'article') as String,
        title: j['title'] as String?,
        body: (j['body'] ?? '') as String,
      );

  Map<String, dynamic> toJson() =>
      {'type': type, if (title != null) 'title': title, 'body': body};
}

class QuestionGroup {
  const QuestionGroup({
    required this.id,
    required this.part,
    this.status = GroupStatus.draft,
    this.audioPath,
    this.imagePaths = const [],
    this.passages = const [],
    this.transcript,
    this.questions = const [],
    this.source,
    this.difficulty = 3,
  });

  final String id;
  final int part; // 1..7
  final GroupStatus status;
  final String? audioPath; // storage path e.g. 'audio/t01/p3/q032-034.mp3'
  final List<String> imagePaths;
  final List<Passage> passages;
  final String? transcript;
  final List<Question> questions;
  final ({SourceKind kind, String? testId, int? qStart, int? qEnd})? source;
  final int difficulty; // 1..5

  int get questionCount => questions.length;

  /// Parts that play an audio clip per group.
  bool get hasAudio => audioPath != null;

  factory QuestionGroup.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      QuestionGroup.fromJson(doc.id, doc.data() ?? const {});

  factory QuestionGroup.fromJson(String id, Map<String, dynamic> j) {
    final s = j['source'] as Map<String, dynamic>?;
    return QuestionGroup(
      id: id,
      part: j['part'] as int,
      status: GroupStatus.values.firstWhere(
        (e) => e.name == j['status'],
        orElse: () => GroupStatus.draft,
      ),
      audioPath: j['audioPath'] as String?,
      imagePaths: [
        for (final p in (j['imagePaths'] as List? ?? [])) p as String
      ],
      passages: [
        for (final p in (j['passages'] as List? ?? []))
          Passage.fromJson(Map<String, dynamic>.from(p as Map))
      ],
      transcript: j['transcript'] as String?,
      questions: [
        for (final q in (j['questions'] as List? ?? []))
          Question.fromJson(Map<String, dynamic>.from(q as Map))
      ],
      source: s == null
          ? null
          : (
              kind: SourceKind.values.firstWhere(
                  (e) => e.name == s['kind'],
                  orElse: () => SourceKind.test),
              testId: s['testId'] as String?,
              qStart: s['qStart'] as int?,
              qEnd: s['qEnd'] as int?,
            ),
      difficulty: (j['difficulty'] ?? 3) as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'part': part,
        'status': status.name,
        if (audioPath != null) 'audioPath': audioPath,
        if (imagePaths.isNotEmpty) 'imagePaths': imagePaths,
        if (passages.isNotEmpty)
          'passages': [for (final p in passages) p.toJson()],
        if (transcript != null) 'transcript': transcript,
        'questions': [for (final q in questions) q.toJson()],
        'questionCount': questionCount,
        if (source != null)
          'source': {
            'kind': source!.kind.name,
            if (source!.testId != null) 'testId': source!.testId,
            if (source!.qStart != null) 'qStart': source!.qStart,
            if (source!.qEnd != null) 'qEnd': source!.qEnd,
          },
        'difficulty': difficulty,
      };
}
