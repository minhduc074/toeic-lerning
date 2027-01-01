import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

QuestionGroup examGroup(
  String id,
  int part,
  List<int> qnos, {
  String testId = 'T01',
}) => QuestionGroup(
  id: id,
  part: part,
  questions: [for (final no in qnos) Question(no: no, answer: 'A')],
  source: GroupSource(
    kind: SourceKind.test,
    testId: testId,
    qStart: qnos.first,
    qEnd: qnos.last,
  ),
);

void main() {
  test('exam catalog groups test-sourced questions by section', () {
    final catalog = buildExamCatalog([
      examGroup('t01-p1-q001', 1, [1]),
      examGroup('t01-p3-q032-034', 3, [32, 33, 34]),
      examGroup('t01-p5-q101', 5, [101]),
      examGroup('t01-p7-q147-148', 7, [147, 148]),
      examGroup('t02-p5-q101', 5, [101], testId: 'T02'),
      const QuestionGroup(id: 'gen-1', part: 5, questions: []),
    ]);

    expect(catalog, hasLength(2));
    final t01 = catalog.firstWhere((t) => t.testId == 'T01');
    expect(t01.title, 'Đề luyện 01');
    expect(t01.shortLabel, 'T01');
    expect(t01.statusFor(ExamSection.listening).questionCount, 4);
    expect(t01.statusFor(ExamSection.listening).partCount, 2);
    expect(t01.statusFor(ExamSection.reading).questionCount, 3);
    expect(
      t01.statusFor(ExamSection.reading).isComplete(ExamSection.reading),
      isFalse,
    );
  });

  test('exam titles use neutral labels even for prefixed source ids', () {
    expect(examTestTitle('X26-T01'), 'Đề luyện 01');
    expect(examTestShortLabel('X26-T01'), 'T01');
  });

  test('H2 test ids keep their own labels and do not map to T01', () {
    expect(examTestTitle('H201'), 'Đề H2 01');
    expect(examTestShortLabel('H201'), 'H2-01');
    expect(examTestTitle('H210'), 'Đề H2 10');
  });

  test('dedupeExamGroups prefers larger overlapping passage groups', () {
    final groups = dedupeExamGroups([
      examGroup('t01-p7-q151', 7, [151]),
      examGroup('t01-p7-q151-152', 7, [151, 152]),
      examGroup('t01-p7-q152', 7, [152]),
      examGroup('t01-p7-q153', 7, [153]),
    ]);

    expect(groups.map((g) => g.id), ['t01-p7-q151-152', 't01-p7-q153']);
    expect(groups.expand((g) => g.questions.map((q) => q.no)), [151, 152, 153]);
  });

  test('groupsInRange keeps in-range questions and drops empty groups', () {
    final groups = groupsInRange(
      [
        examGroup('t01-p3-q032-034', 3, [32, 33, 34]),
        examGroup('t01-p3-q047-049', 3, [47, 48, 49]),
        examGroup('t01-p3-q050-052', 3, [50, 51, 52]),
      ],
      from: 33,
      to: 49,
    );

    expect(groups.map((g) => g.id), ['t01-p3-q032-034', 't01-p3-q047-049']);
    expect(groups.first.questions.map((q) => q.no), [33, 34]);
    expect(groups.last.questions.map((q) => q.no), [47, 48, 49]);
  });

  test('groupsInRange without bounds keeps the whole section', () {
    final groups = [
      examGroup('t01-p1-q001', 1, [1]),
      examGroup('t01-p5-q101', 5, [101]),
    ];

    expect(groupsInRange(groups).map((g) => g.id), [
      't01-p1-q001',
      't01-p5-q101',
    ]);
  });

  test('exam sections use TOEIC question numbering', () {
    expect(ExamSection.listening.firstQuestionNo, 1);
    expect(ExamSection.listening.lastQuestionNo, 100);
    expect(ExamSection.reading.firstQuestionNo, 101);
    expect(ExamSection.reading.lastQuestionNo, 200);
  });

  test('outcomesByPart scores mixed-part sessions independently', () {
    final groups = [
      examGroup('t01-p1-q001', 1, [1, 2]),
      examGroup('t01-p5-q101', 5, [101]),
    ];
    final outcomes = outcomesByPart(groups, {
      't01-p1-q001#1': 'A',
      // q2/q101 intentionally unanswered: they count as wrong, but the
      // partially answered group still belongs in the attempted review pool.
    });

    expect(outcomes.keys, [1, 5]);
    expect(outcomes[1]!.correct, 1);
    expect(outcomes[1]!.total, 2);
    expect(outcomes[1]!.wrongQuestionKeys, {'t01-p1-q001#2'});
    expect(outcomes[1]!.correctQuestionKeys, {'t01-p1-q001#1'});
    expect(outcomes[1]!.attemptedGroupIds, {'t01-p1-q001'});
    expect(outcomes[5]!.correct, 0);
    expect(outcomes[5]!.wrongQuestionKeys, {'t01-p5-q101#101'});
    expect(outcomes[5]!.attemptedGroupIds, isEmpty);
  });

  test('examCatalogFromMeta parses the cheap metadata document', () {
    final catalog = examCatalogFromMeta({
      'tests': {
        'T01': {
          'sections': {
            'listening': {
              'groupCount': 54,
              'questionCount': 100,
              'partCount': 4,
            },
            'reading': {'groupCount': 49, 'questionCount': 100, 'partCount': 3},
          },
        },
      },
    });

    expect(catalog, hasLength(1));
    expect(catalog.single.testId, 'T01');
    expect(catalog.single.statusFor(ExamSection.listening).groupCount, 54);
    expect(
      catalog.single
          .statusFor(ExamSection.reading)
          .isComplete(ExamSection.reading),
      isTrue,
    );
  });
}
