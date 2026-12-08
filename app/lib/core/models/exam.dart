import 'question_group.dart';

/// A full exam section (listening = parts 1–4, reading = parts 5–7).
enum ExamSection { listening, reading }

extension ExamSectionX on ExamSection {
  List<int> get parts => switch (this) {
    ExamSection.listening => const [1, 2, 3, 4],
    ExamSection.reading => const [5, 6, 7],
  };

  String get label => switch (this) {
    ExamSection.listening => 'Listening',
    ExamSection.reading => 'Reading',
  };

  String get homeSubtitle => switch (this) {
    ExamSection.listening => '100 câu · nghe 1 lần · nộp bài mới xem đáp án',
    ExamSection.reading => '100 câu · 75 phút · nộp bài mới xem đáp án',
  };

  String get behaviorDescription => switch (this) {
    ExamSection.listening =>
      'Audio nghe 1 lần, không quay lại câu trước. Đáp án chỉ hiện sau khi nộp bài.',
    ExamSection.reading =>
      'Làm trong 75 phút, được quay lại sửa đáp án. Đáp án chỉ hiện sau khi nộp bài.',
  };

  int get expectedQuestions => 100;

  /// TOEIC numbering: Listening 1–100, Reading 101–200.
  int get firstQuestionNo => this == ExamSection.listening ? 1 : 101;

  int get lastQuestionNo => firstQuestionNo + expectedQuestions - 1;

  /// Real-test budget for a complete reading section. Listening is paced by
  /// the audio, so it has no independent countdown.
  int? get budgetSec => this == ExamSection.reading ? 75 * 60 : null;
}

ExamSection? examSectionForPart(int part) {
  if (part >= 1 && part <= 4) return ExamSection.listening;
  if (part >= 5 && part <= 7) return ExamSection.reading;
  return null;
}

class ExamSectionStatus {
  const ExamSectionStatus({
    required this.groupCount,
    required this.questionCount,
    required this.partCount,
  });

  static const empty = ExamSectionStatus(
    groupCount: 0,
    questionCount: 0,
    partCount: 0,
  );

  final int groupCount;
  final int questionCount;
  final int partCount;

  bool get isEmpty => questionCount == 0;

  bool isComplete(ExamSection section) =>
      questionCount >= section.expectedQuestions &&
      partCount >= section.parts.length;
}

class ExamTestInfo {
  const ExamTestInfo({required this.testId, required this.sections});

  final String testId;
  final Map<ExamSection, ExamSectionStatus> sections;

  String get title => examTestTitle(testId);
  String get shortLabel => examTestShortLabel(testId);

  ExamSectionStatus statusFor(ExamSection section) =>
      sections[section] ?? ExamSectionStatus.empty;
}

String examTestTitle(String testId) {
  final normalized = testId.toUpperCase();
  final hacker = RegExp(r'^H2(\d{2})$').firstMatch(normalized);
  if (hacker != null) return 'Đề H2 ${hacker.group(1)}';
  final generic = RegExp(r'(?:^|-)T?(\d+)$').firstMatch(normalized);
  if (generic != null) {
    final n = int.parse(generic.group(1)!);
    return 'Đề luyện ${n.toString().padLeft(2, '0')}';
  }
  return testId;
}

String examTestShortLabel(String? testId) {
  if (testId == null) return '';
  final normalized = testId.toUpperCase();
  final hacker = RegExp(r'^H2(\d{2})$').firstMatch(normalized);
  if (hacker != null) return 'H2-${hacker.group(1)}';
  final m = RegExp(r'(?:^|-)T?(\d+)$').firstMatch(normalized);
  return m == null
      ? testId
      : 'T${int.parse(m.group(1)!).toString().padLeft(2, '0')}';
}

ExamSectionStatus _summarize(Iterable<QuestionGroup> groups) {
  final qnos = <int>{};
  final parts = <int>{};
  var count = 0;
  for (final g in groups) {
    count++;
    parts.add(g.part);
    qnos.addAll(g.questions.map((q) => q.no));
  }
  return ExamSectionStatus(
    groupCount: count,
    questionCount: qnos.length,
    partCount: parts.length,
  );
}

/// Removes groups whose question numbers overlap an earlier group in exam
/// order. Extraction retries can leave duplicate single-question and
/// multi-question versions of the same P7 passage; prefer the larger group at
/// the same starting question so the exam never asks a question twice.
List<QuestionGroup> dedupeExamGroups(Iterable<QuestionGroup> groups) {
  int startOf(QuestionGroup g) =>
      g.questions.map((q) => q.no).fold(1 << 30, (a, b) => a < b ? a : b);

  final ordered = groups.toList()
    ..sort((a, b) {
      final byStart = startOf(a).compareTo(startOf(b));
      if (byStart != 0) return byStart;
      final bySize = b.questions.length.compareTo(a.questions.length);
      if (bySize != 0) return bySize;
      return a.id.compareTo(b.id);
    });

  final covered = <int>{};
  final result = <QuestionGroup>[];
  for (final group in ordered) {
    final qnos = group.questions.map((q) => q.no).toList();
    if (qnos.any(covered.contains)) continue;
    covered.addAll(qnos);
    result.add(group);
  }
  return result;
}

/// Keeps only questions numbered [from]..[to] (inclusive) and drops groups
/// left without any. A group straddling the range keeps its media but only
/// the in-range questions. Null bounds keep everything.
List<QuestionGroup> groupsInRange(
  Iterable<QuestionGroup> groups, {
  int? from,
  int? to,
}) {
  if (from == null || to == null) return groups.toList();
  bool inRange(Question q) => q.no >= from && q.no <= to;
  return [
    for (final g in groups)
      if (g.questions.any(inRange))
        g.copyWith(questions: g.questions.where(inRange).toList()),
  ];
}

/// Parses the cheap exam picker metadata document (`meta/exams`).
///
/// Shape: `{tests: {<testId>: {sections: {<section>: {groupCount,
/// questionCount, partCount}}}}}`. Unknown/malformed entries are ignored.
List<ExamTestInfo> examCatalogFromMeta(Map<String, dynamic> data) {
  int readInt(Object? v) => v is int ? v : int.tryParse('$v') ?? 0;
  final rawTests = data['tests'];
  if (rawTests is! Map) return const [];
  final out = <ExamTestInfo>[];
  for (final entry in rawTests.entries) {
    final testId = entry.key.toString();
    final test = entry.value;
    if (testId.isEmpty || test is! Map) continue;
    final rawSections = test['sections'];
    if (rawSections is! Map) continue;
    final sections = <ExamSection, ExamSectionStatus>{};
    for (final section in ExamSection.values) {
      final raw = rawSections[section.name];
      if (raw is! Map) continue;
      sections[section] = ExamSectionStatus(
        groupCount: readInt(raw['groupCount']),
        questionCount: readInt(raw['questionCount']),
        partCount: readInt(raw['partCount']),
      );
    }
    if (sections.isNotEmpty) {
      out.add(ExamTestInfo(testId: testId, sections: sections));
    }
  }
  out.sort((a, b) => a.testId.compareTo(b.testId));
  return out;
}

/// Builds the exam picker catalog from published bank groups. Groups without
/// `source.testId` (generated questions, malformed imports) are not exams.
List<ExamTestInfo> buildExamCatalog(Iterable<QuestionGroup> groups) {
  final byTest = <String, Map<ExamSection, List<QuestionGroup>>>{};
  for (final g in groups) {
    final source = g.source;
    final testId = source?.testId?.trim();
    final section = examSectionForPart(g.part);
    if (source?.kind != SourceKind.test ||
        testId == null ||
        testId.isEmpty ||
        section == null) {
      continue;
    }
    byTest.putIfAbsent(testId, () => {}).putIfAbsent(section, () => []).add(g);
  }

  final ids = byTest.keys.toList()..sort();
  return [
    for (final id in ids)
      ExamTestInfo(
        testId: id,
        sections: {
          for (final section in ExamSection.values)
            if (byTest[id]![section] case final groups?)
              if (groups.isNotEmpty) section: _summarize(groups),
        },
      ),
  ];
}

/// Firestore-serializable `tests` map for `meta/exams`.
Map<String, dynamic> examCatalogToMetaTests(List<ExamTestInfo> catalog) {
  return {
    for (final test in catalog)
      test.testId: {
        'sections': {
          for (final entry in test.sections.entries)
            entry.key.name: {
              'groupCount': entry.value.groupCount,
              'questionCount': entry.value.questionCount,
              'partCount': entry.value.partCount,
            },
        },
      },
  };
}
