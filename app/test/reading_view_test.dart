import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/practice/group_view.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

List<QuestionOption> opts(List<String> t) => [
  for (final (i, s) in t.indexed) QuestionOption(key: 'ABCD'[i], text: s),
];

final p5 = QuestionGroup(
  id: 't01-p5-q101',
  part: 5,
  questions: [
    Question(
      no: 101,
      prompt:
          'The lecture will take place at 6:00 P.M., ------ which attendees may ask questions.',
      options: opts(['across', 'after', 'inside', 'among']),
      answer: 'B',
    ),
  ],
);

final p6 = QuestionGroup(
  id: 't01-p6-q131-134',
  part: 6,
  passages: const [
    Passage(
      type: 'email',
      title: 'To: staff',
      body: 'We are ------ to announce (132) new hours.',
    ),
  ],
  questions: [
    Question(
      no: 131,
      options: opts(['pleased', 'please', 'pleasing', 'pleasure']),
      answer: 'A',
    ),
    Question(no: 132, options: opts(['our', 'us', 'we', 'ours']), answer: 'A'),
  ],
);

class _Fake extends SessionController {
  _Fake(this.initial);
  final PracticeState initial;
  @override
  PracticeState? build() => initial;
}

PracticeState stateFor(QuestionGroup g, SessionMode mode) => PracticeState(
  phase: PracticePhase.ready,
  part: g.part,
  mode: mode,
  source: SessionSource.fresh,
  count: 1,
  groups: [g],
  startedAt: DateTime(2026),
);

Widget app(
  QuestionGroup g, {
  SessionMode mode = SessionMode.practice,
  Size size = const Size(400, 800),
}) => ProviderScope(
  overrides: [
    sessionControllerProvider.overrideWith(() => _Fake(stateFor(g, mode))),
  ],
  child: MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(body: GroupView(group: g)),
    ),
  ),
);

void main() {
  testWidgets('P5: blank fills with the correct option after answering', (
    t,
  ) async {
    await t.pumpWidget(app(p5));
    expect(
      find.textContaining('101. The lecture', findRichText: true),
      findsOneWidget,
    );
    await t.tap(find.text('(A)'));
    await t.pump();
    expect(find.textContaining('Sai — đáp án là (B)'), findsOneWidget);
    // blank chip shows the wrong pick struck out + the right word
    expect(
      find.textContaining('across after', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('P6: numbered + unnumbered blanks render as chips', (t) async {
    await t.pumpWidget(app(p6));
    final chips = t
        .widgetList<BlankChip>(find.byType(BlankChip))
        .map((c) => c.qno);
    expect(chips, [131, 132]);
    await t.tap(find.text('(A)').first);
    await t.pump();
    expect(
      find.textContaining('131 pleased', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('test mode hides feedback and allows changing the answer', (
    t,
  ) async {
    await t.pumpWidget(app(p5, mode: SessionMode.test));
    await t.tap(find.text('(A)'));
    await t.pump();
    await t.tap(find.text('(B)'));
    await t.pump();
    expect(find.textContaining('đáp án là'), findsNothing);
    expect(find.textContaining('after', findRichText: true), findsWidgets);
  });
}
