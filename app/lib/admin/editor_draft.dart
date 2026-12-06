import 'package:flutter/material.dart';

import '../core/models/question_group.dart';

class VocabDraft {
  VocabDraft({String word = '', String meaningVi = ''})
    : word = TextEditingController(text: word),
      meaningVi = TextEditingController(text: meaningVi);

  final TextEditingController word;
  final TextEditingController meaningVi;

  void attach(VoidCallback listener) {
    word.addListener(listener);
    meaningVi.addListener(listener);
  }

  void dispose() {
    word.dispose();
    meaningVi.dispose();
  }
}

class OptionDraft {
  OptionDraft(this.key, {String text = ''})
    : text = TextEditingController(text: text);

  final String key;
  final TextEditingController text;

  void attach(VoidCallback listener) => text.addListener(listener);
  void dispose() => text.dispose();
}

class QuestionDraft {
  QuestionDraft({int no = 1, this.answer = 'A'})
    : no = TextEditingController(text: '$no'),
      prompt = TextEditingController(),
      explanation = TextEditingController(),
      explanationVi = TextEditingController(),
      tags = TextEditingController(),
      options = [
        for (final key in const ['A', 'B', 'C', 'D']) OptionDraft(key),
      ],
      vocab = [];

  factory QuestionDraft.fromQuestion(Question q) {
    final draft = QuestionDraft(no: q.no, answer: q.answer)
      ..prompt.text = q.prompt
      ..explanation.text = q.explanation ?? ''
      ..explanationVi.text = q.explanationVi ?? ''
      ..tags.text = q.tags.join(', ');
    for (final option in draft.options) {
      option.text.text =
          q.options.where((o) => o.key == option.key).firstOrNull?.text ?? '';
    }
    draft.vocab
      ..clear()
      ..addAll([
        for (final v in q.vocab)
          VocabDraft(word: v.word, meaningVi: v.meaningVi),
      ]);
    return draft;
  }

  final TextEditingController no;
  final TextEditingController prompt;
  final TextEditingController explanation;
  final TextEditingController explanationVi;
  final TextEditingController tags;
  String answer;
  final List<OptionDraft> options;
  final List<VocabDraft> vocab;

  void attach(VoidCallback listener) {
    for (final ctl in [no, prompt, explanation, explanationVi, tags]) {
      ctl.addListener(listener);
    }
    for (final o in options) {
      o.attach(listener);
    }
    for (final v in vocab) {
      v.attach(listener);
    }
  }

  Question toQuestion() {
    final parsedTags = tags.text
        .split(RegExp(r'[,;]'))
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList();
    return Question(
      no: int.tryParse(no.text.trim()) ?? 0,
      prompt: prompt.text.trim(),
      options: [
        for (final o in options)
          if (o.text.text.trim().isNotEmpty)
            QuestionOption(key: o.key, text: o.text.text.trim()),
      ],
      answer: answer,
      explanation: explanation.text.trim().isEmpty
          ? null
          : explanation.text.trim(),
      explanationVi: explanationVi.text.trim().isEmpty
          ? null
          : explanationVi.text.trim(),
      vocab: [
        for (final v in vocab)
          if (v.word.text.trim().isNotEmpty &&
              v.meaningVi.text.trim().isNotEmpty)
            VocabItem(
              word: v.word.text.trim(),
              meaningVi: v.meaningVi.text.trim(),
            ),
      ],
      tags: parsedTags,
    );
  }

  void dispose() {
    for (final ctl in [no, prompt, explanation, explanationVi, tags]) {
      ctl.dispose();
    }
    for (final o in options) {
      o.dispose();
    }
    for (final v in vocab) {
      v.dispose();
    }
  }
}

class PassageDraft {
  PassageDraft({String type = 'article', String title = '', String body = ''})
    : type = TextEditingController(text: type),
      title = TextEditingController(text: title),
      body = TextEditingController(text: body);

  factory PassageDraft.fromPassage(Passage p) =>
      PassageDraft(type: p.type, title: p.title ?? '', body: p.body);

  final TextEditingController type;
  final TextEditingController title;
  final TextEditingController body;

  void attach(VoidCallback listener) {
    type.addListener(listener);
    title.addListener(listener);
    body.addListener(listener);
  }

  Passage toPassage() => Passage(
    type: type.text.trim().isEmpty ? 'article' : type.text.trim(),
    title: title.text.trim().isEmpty ? null : title.text.trim(),
    body: body.text.trim(),
  );

  void dispose() {
    type.dispose();
    title.dispose();
    body.dispose();
  }
}

/// Mutable form state for the editor. Controllers are the source of truth;
/// [toGroup] materializes an immutable freezed model for saving/preview.
class GroupDraft {
  GroupDraft._({
    required this.isNew,
    required this.id,
    required this.part,
    required this.status,
    required this.difficulty,
    required this.sourceKind,
    required this.audioPath,
    required this.transcript,
    required this.transcriptVi,
    required this.testId,
    required this.qStart,
    required this.qEnd,
    required this.imagePaths,
    required this.passages,
    required this.questions,
    required this.explanationStatus,
    this.explanationModel,
    this.explanationUpdatedAt,
    this.recut,
  });

  factory GroupDraft.create({int part = 1}) {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return GroupDraft._(
      isNew: true,
      id: TextEditingController(text: 'gen-$stamp'),
      part: part,
      status: GroupStatus.draft,
      difficulty: 3,
      sourceKind: SourceKind.generated,
      audioPath: TextEditingController(),
      transcript: TextEditingController(),
      transcriptVi: TextEditingController(),
      testId: TextEditingController(),
      qStart: TextEditingController(),
      qEnd: TextEditingController(),
      imagePaths: [],
      passages: [],
      questions: [QuestionDraft(no: 1)],
      explanationStatus: ExplanationStatus.none,
    );
  }

  factory GroupDraft.fromGroup(QuestionGroup g) {
    return GroupDraft._(
      isNew: false,
      id: TextEditingController(text: g.id),
      part: g.part,
      status: g.status,
      difficulty: g.difficulty,
      sourceKind: g.source?.kind ?? SourceKind.generated,
      audioPath: TextEditingController(text: g.audioPath ?? ''),
      transcript: TextEditingController(text: g.transcript ?? ''),
      transcriptVi: TextEditingController(text: g.transcriptVi ?? ''),
      testId: TextEditingController(text: g.source?.testId ?? ''),
      qStart: TextEditingController(text: g.source?.qStart?.toString() ?? ''),
      qEnd: TextEditingController(text: g.source?.qEnd?.toString() ?? ''),
      imagePaths: [...g.imagePaths],
      passages: [for (final p in g.passages) PassageDraft.fromPassage(p)],
      questions: [for (final q in g.questions) QuestionDraft.fromQuestion(q)],
      explanationStatus: g.explanationStatus,
      explanationModel: g.explanationModel,
      explanationUpdatedAt: g.explanationUpdatedAt,
      recut: g.recut == null ? null : Map<String, dynamic>.from(g.recut!),
    );
  }

  final bool isNew;
  final TextEditingController id;
  int part;
  GroupStatus status;
  int difficulty;
  SourceKind sourceKind;
  final TextEditingController audioPath;
  final TextEditingController transcript;
  final TextEditingController transcriptVi;
  final TextEditingController testId;
  final TextEditingController qStart;
  final TextEditingController qEnd;
  final List<String> imagePaths;
  final List<PassageDraft> passages;
  final List<QuestionDraft> questions;
  ExplanationStatus explanationStatus;
  final String? explanationModel;
  final DateTime? explanationUpdatedAt;
  final Map<String, dynamic>? recut;

  void attach(VoidCallback listener) {
    for (final ctl in [
      id,
      audioPath,
      transcript,
      transcriptVi,
      testId,
      qStart,
      qEnd,
    ]) {
      ctl.addListener(listener);
    }
    for (final p in passages) {
      p.attach(listener);
    }
    for (final q in questions) {
      q.attach(listener);
    }
  }

  QuestionGroup toGroup() {
    final qs = int.tryParse(qStart.text.trim());
    final qe = int.tryParse(qEnd.text.trim());
    final builtQuestions = questions.map((q) => q.toQuestion()).toList()
      ..sort((a, b) => a.no.compareTo(b.no));
    return QuestionGroup(
      id: id.text.trim(),
      part: part,
      status: status,
      audioPath: audioPath.text.trim().isEmpty ? null : audioPath.text.trim(),
      imagePaths: [...imagePaths],
      passages: [
        for (final p in passages)
          if (p.body.text.trim().isNotEmpty) p.toPassage(),
      ],
      transcript: transcript.text.trim().isEmpty
          ? null
          : transcript.text.trim(),
      transcriptVi: transcriptVi.text.trim().isEmpty
          ? null
          : transcriptVi.text.trim(),
      explanationStatus: explanationStatus,
      explanationModel: explanationModel,
      explanationUpdatedAt: explanationUpdatedAt,
      questions: builtQuestions,
      source: GroupSource(
        kind: sourceKind,
        testId: testId.text.trim().isEmpty ? null : testId.text.trim(),
        qStart: qs,
        qEnd: qe,
      ),
      difficulty: difficulty,
      recut: recut == null ? null : Map<String, dynamic>.from(recut!),
    );
  }

  void dispose() {
    for (final ctl in [
      id,
      audioPath,
      transcript,
      transcriptVi,
      testId,
      qStart,
      qEnd,
    ]) {
      ctl.dispose();
    }
    for (final p in passages) {
      p.dispose();
    }
    for (final q in questions) {
      q.dispose();
    }
  }
}

List<String> validateDraft(GroupDraft draft) {
  final errors = <String>[];
  if (draft.id.text.trim().isEmpty) errors.add('ID không được trống');
  if (draft.id.text.contains('/')) errors.add('ID không được chứa dấu /');
  if (draft.questions.isEmpty) errors.add('Cần ít nhất 1 câu hỏi');
  if (draft.questions.length > 5) errors.add('Tối đa 5 câu hỏi/group');
  final numbers = <int>{};
  for (final q in draft.questions) {
    final no = int.tryParse(q.no.text.trim());
    if (no == null || no <= 0) {
      errors.add('Số câu không hợp lệ: "${q.no.text}"');
    } else if (!numbers.add(no)) {
      errors.add('Trùng số câu $no');
    }
    if (!RegExp(r'^[A-D]$').hasMatch(q.answer)) {
      errors.add('Câu ${q.no.text}: đáp án phải là A–D');
    }
    if (draft.part == 2 && q.answer == 'D') {
      errors.add('Câu ${q.no.text}: Part 2 chỉ có đáp án A–C');
    }
  }
  return errors;
}
