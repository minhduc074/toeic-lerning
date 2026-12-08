import '../core/models/question_group.dart';

/// Test folder/id normalization. Imported docs use ids like `t01-p3-q032`,
/// while `source.testId` can be a display form ending in `T01`.
String normalizedTestId(QuestionGroup group) {
  final prefix = group.id.split('-').first.toLowerCase();
  if (RegExp(r'^t\d{2}$').hasMatch(prefix)) return prefix;
  final source = group.source?.testId ?? '';
  final m = RegExp(r't(\d{2})$', caseSensitive: false).firstMatch(source);
  if (m != null) return 't${m.group(1)}'.toLowerCase();
  final h = RegExp(r'^h\d{3}$', caseSensitive: false).firstMatch(source);
  if (h != null) return source.toLowerCase();
  return group.source?.kind == SourceKind.generated ? 'generated' : 'khác';
}

String partName(int part) => switch (part) {
  1 => 'Photographs',
  2 => 'Question–Response',
  3 => 'Conversations',
  4 => 'Talks',
  5 => 'Incomplete Sentences',
  6 => 'Text Completion',
  7 => 'Reading Comprehension',
  _ => 'Part $part',
};

String groupRange(QuestionGroup group) {
  final qstart = group.source?.qStart ?? group.questions.firstOrNull?.no;
  final qend = group.source?.qEnd ?? group.questions.lastOrNull?.no;
  if (qstart == null) return group.id;
  return qend == null || qend == qstart ? 'Câu $qstart' : 'Câu $qstart–$qend';
}

String searchBlob(QuestionGroup group) {
  final b = StringBuffer()
    ..writeln(group.id)
    ..writeln(group.transcript ?? '')
    ..writeln(group.transcriptVi ?? '')
    ..writeln(group.source?.testId ?? '');
  for (final p in group.passages) {
    b
      ..writeln(p.type)
      ..writeln(p.title ?? '')
      ..writeln(p.body);
  }
  for (final q in group.questions) {
    b
      ..writeln(q.no)
      ..writeln(q.prompt)
      ..writeln(q.explanation ?? '')
      ..writeln(q.explanationVi ?? '')
      ..writeln(q.tags.join(' '));
    for (final o in q.options) {
      b
        ..writeln(o.key)
        ..writeln(o.text);
    }
  }
  return b.toString().toLowerCase();
}

/// Whether this part uses a listening transcript (DESIGN §8.5).
bool expectsTranscript(QuestionGroup group) => group.part <= 4;

/// Whether this part expects per-question explanations. P1/P2 only require
/// transcripts; P3–P7 have explanation content per question.
bool expectsExplanation(QuestionGroup group) => group.part >= 3;

bool missingTranscriptEn(QuestionGroup group) =>
    expectsTranscript(group) && (group.transcript?.trim().isEmpty ?? true);

bool missingTranscriptVi(QuestionGroup group) =>
    expectsTranscript(group) && (group.transcriptVi?.trim().isEmpty ?? true);

bool missingExplanationContent(QuestionGroup group) {
  if (!expectsExplanation(group)) return false;
  if (group.questions.isEmpty) return true;
  return group.questions.any(
    (q) =>
        (q.explanation?.trim().isEmpty ?? true) ||
        (q.explanationVi?.trim().isEmpty ?? true),
  );
}

/// Any reviewable generated content in the group. `explanationStatus` gates
/// both transcriptVi and per-question explanations in the learner app.
bool hasExplanationReviewContent(QuestionGroup group) {
  if (group.transcriptVi?.trim().isNotEmpty ?? false) return true;
  return group.questions.any(
    (q) =>
        (q.explanation?.trim().isNotEmpty ?? false) ||
        (q.explanationVi?.trim().isNotEmpty ?? false),
  );
}

/// Content warnings shown in import review / editor. These are validation
/// warnings, not hard blockers: admins can still save a draft while extraction
/// is incomplete.
List<String> contentWarnings(QuestionGroup group) {
  final warnings = <String>[];
  final part = group.part;
  final count = group.questions.length;

  final expected = switch (part) {
    1 || 2 || 5 => 1,
    3 || 4 => 3,
    6 => 4,
    _ => null,
  };
  if (expected != null && count != expected) {
    warnings.add('Part $part thường có $expected câu/group, hiện có $count');
  }
  if (part == 7 && (count < 2 || count > 5)) {
    warnings.add('Part 7 thường có 2–5 câu/group, hiện có $count');
  }
  if (count == 0) warnings.add('Group chưa có câu hỏi');
  if (part <= 4 && group.audioPath?.isNotEmpty != true) {
    warnings.add('Part listening thiếu audio');
  }
  if (part <= 4 && (group.transcript?.trim().isEmpty ?? true)) {
    warnings.add('Thiếu transcript');
  }
  if (part == 1 && group.imagePaths.isEmpty) {
    warnings.add('Part 1 thiếu ảnh');
  }
  if ((part == 6 || part == 7) && group.passages.isEmpty) {
    warnings.add('Part reading thiếu passage');
  }

  for (final q in group.questions) {
    if (!RegExp(r'^[A-D]$').hasMatch(q.answer)) {
      warnings.add('Câu ${q.no}: đáp án không hợp lệ (${q.answer})');
    }
    if (part >= 3 && q.prompt.trim().isEmpty) {
      warnings.add('Câu ${q.no}: thiếu prompt');
    }
    if (part >= 3 && q.options.length != 4) {
      warnings.add('Câu ${q.no}: có ${q.options.length}/4 phương án');
    }
    if (part == 2 && q.options.isNotEmpty && q.options.length != 3) {
      warnings.add('Câu ${q.no}: Part 2 nên có 3 phương án');
    }
    if (part == 1 && q.options.isNotEmpty && q.options.length != 4) {
      warnings.add('Câu ${q.no}: Part 1 nên có 4 phương án nghe');
    }
    if (q.options.any((o) => o.key == q.answer) == false &&
        q.options.isNotEmpty) {
      warnings.add('Câu ${q.no}: đáp án ${q.answer} không có trong phương án');
    }
  }
  return warnings.toSet().toList();
}

String statusLabel(GroupStatus status) => switch (status) {
  GroupStatus.draft => 'draft',
  GroupStatus.review => 'review',
  GroupStatus.published => 'published',
  GroupStatus.archived => 'archived',
};
