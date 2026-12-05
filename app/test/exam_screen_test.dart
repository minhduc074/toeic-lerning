import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/practice/practice_screen.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

List<QuestionOption> opts() => [
  for (final (i, text) in ['one', 'two', 'three', 'four'].indexed)
    QuestionOption(key: 'ABCD'[i], text: text),
];

QuestionGroup p5(int no) => QuestionGroup(
  id: 't01-p5-q$no',
  part: 5,
  questions: [
    Question(
      no: no,
      prompt: 'Question $no ------.',
      options: opts(),
      answer: 'A',
    ),
  ],
  source: const GroupSource(
    kind: SourceKind.test,
    testId: 'E26-T01',
    qStart: 101,
    qEnd: 101,
  ),
);

class _Fake extends SessionController {
  _Fake(this.initial);
  final PracticeState initial;

  @override
  PracticeState? build() => initial;

  @override
  void goTo(int index) {
    final s = state;
    if (s == null || index < 0 || index >= s.groups.length) return;
    state = s.copyWith(groupIndex: index);
  }
}

Widget examApp(PracticeState state) => ProviderScope(
  overrides: [sessionControllerProvider.overrideWith(() => _Fake(state))],
  child: MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: const MediaQueryData(size: Size(400, 800)),
      child: const PracticeScreen(part: 5),
    ),
  ),
);

void main() {
  testWidgets('reading exam has a question map and early submit action', (
    t,
  ) async {
    final groups = [p5(101), p5(102), p5(103)];
    final state = PracticeState(
      phase: PracticePhase.ready,
      part: 5,
      mode: SessionMode.test,
      source: SessionSource.exam,
      count: groups.length,
      groups: groups,
      startedAt: DateTime.now(),
      section: ExamSection.reading,
      testId: 'E26-T01',
    );

    await t.pumpWidget(examApp(state));
    await t.pump();
    expect(find.text('T01 · P5 · Câu 1/3'), findsOneWidget);
    expect(find.text('Nộp'), findsOneWidget);

    await t.tap(find.byTooltip('Bảng câu hỏi'));
    await t.pumpAndSettle();
    expect(
      find.text('0/3 câu đã trả lời — chạm một số để nhảy tới.'),
      findsOneWidget,
    );
    await t.tap(find.text('103'));
    await t.pumpAndSettle();
    expect(find.text('T01 · P5 · Câu 3/3'), findsOneWidget);

    await t.tap(find.text('(A)'));
    await t.pump();
    await t.tap(find.text('Nộp bài'));
    await t.pumpAndSettle();
    expect(
      find.text('Còn 2 câu chưa trả lời, sẽ tính là sai.'),
      findsOneWidget,
    );
  });
}
