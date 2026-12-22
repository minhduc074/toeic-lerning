import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/practice/group_view.dart';
import 'package:toeic_app/features/practice/landscape_mode.dart';
import 'package:toeic_app/features/practice/media_cache.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

List<QuestionOption> opts(List<String> t) => [
  for (final (i, s) in t.indexed) QuestionOption(key: 'ABCD'[i], text: s),
];

QuestionGroup listeningGroup(int part) => QuestionGroup(
  id: 't01-p$part-q032-033',
  part: part,
  audioPath: 'audio/t01/p$part/q032-033.mp3',
  imagePaths: const ['images/t01/p3/q033-graphic-v1.png'],
  questions: [
    Question(
      no: 32,
      prompt: 'What are the speakers discussing?',
      options: opts(['A thing', 'A place', 'A time', 'A person']),
      answer: 'A',
    ),
    Question(
      no: 33,
      prompt: 'Look at the graphic. Where is the meeting?',
      options: opts(['Room 1', 'Room 2', 'Room 3', 'Room 4']),
      answer: 'B',
    ),
  ],
);

QuestionGroup p7Group({List<String> images = const []}) => QuestionGroup(
  id: 't01-p7-q147-148',
  part: 7,
  imagePaths: images,
  passages: const [
    Passage(
      type: 'email',
      title: 'To: staff',
      body: 'The office will close early on Friday.',
    ),
  ],
  questions: [
    Question(
      no: 147,
      prompt: 'What is the purpose of the email?',
      options: opts(['To announce', 'To apply', 'To order', 'To cancel']),
      answer: 'A',
    ),
  ],
);

QuestionGroup p1Group() => QuestionGroup(
  id: 't01-p1-q001',
  part: 1,
  audioPath: 'audio/t01/p1/q001.mp3',
  imagePaths: const ['images/t01/p1/q001.jpg'],
  questions: [
    Question(no: 1, options: opts(['A', 'B', 'C', 'D']), answer: 'A'),
  ],
);

class _Fake extends SessionController {
  _Fake(this.initial);
  final PracticeState initial;
  @override
  PracticeState? build() => initial;
}

PracticeState stateFor(QuestionGroup g) => PracticeState(
  phase: PracticePhase.ready,
  part: g.part,
  mode: SessionMode.practice,
  source: SessionSource.fresh,
  count: 1,
  groups: [g],
  startedAt: DateTime(2026),
);

Widget app(QuestionGroup g, {required bool web, bool landscape = false}) =>
    ProviderScope(
      overrides: [
        sessionControllerProvider.overrideWith(() => _Fake(stateFor(g))),
        webLayoutProvider.overrideWithValue(web),
        if (landscape)
          landscapeModeProvider.overrideWith(
            () => LandscapeModeController(initial: true),
          ),
        practiceMediaCacheProvider.overrideWith(
          (ref) => PracticeMediaCache(
            resolveUrl: (_) async => throw StateError('offline'),
          ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: GroupView(group: g)),
      ),
    );

Future<void> pumpAt(
  WidgetTester t,
  QuestionGroup g,
  Size size, {
  required bool web,
  bool landscape = false,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(app(g, web: web, landscape: landscape));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('P3/P4 on wide web: graphic beside questions like P7', (
    t,
  ) async {
    for (final part in [3, 4]) {
      await pumpAt(t, listeningGroup(part), const Size(1000, 700), web: true);
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(find.byType(GroupImage), findsOneWidget);
      final imageX = t.getCenter(find.byType(GroupImage)).dx;
      final questionX = t
          .getCenter(find.text('32. What are the speakers discussing?'))
          .dx;
      expect(imageX, lessThan(questionX));
    }
  });

  testWidgets('P3 on wide non-web keeps image on top', (t) async {
    await pumpAt(t, listeningGroup(3), const Size(1000, 700), web: false);
    expect(find.byType(VerticalDivider), findsNothing);
    final imageY = t.getCenter(find.byType(GroupImage)).dy;
    final questionY = t
        .getCenter(find.text('32. What are the speakers discussing?'))
        .dy;
    expect(imageY, lessThan(questionY));
  });

  testWidgets('P3 on narrow web keeps image on top', (t) async {
    await pumpAt(t, listeningGroup(3), const Size(400, 800), web: true);
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('P1 on wide web keeps image on top', (t) async {
    await pumpAt(t, p1Group(), const Size(1000, 700), web: true);
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('P7 on wide screen still splits passage and questions', (
    t,
  ) async {
    await pumpAt(t, p7Group(), const Size(1000, 700), web: true);
    expect(find.byType(VerticalDivider), findsOneWidget);
    final passageX = t
        .getCenter(find.text('The office will close early on Friday.'))
        .dx;
    final questionX = t
        .getCenter(find.text('147. What is the purpose of the email?'))
        .dx;
    expect(passageX, lessThan(questionX));
  });

  testWidgets('P3/P4 phone landscape mode splits graphic beside questions', (
    t,
  ) async {
    for (final part in [3, 4]) {
      await pumpAt(
        t,
        listeningGroup(part),
        const Size(800, 400),
        web: false,
        landscape: true,
      );
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(find.byType(GroupImage), findsOneWidget);
      final imageX = t.getCenter(find.byType(GroupImage)).dx;
      final questionX = t
          .getCenter(find.text('32. What are the speakers discussing?'))
          .dx;
      expect(imageX, lessThan(questionX));
    }
  });

  testWidgets('P3 phone landscape without landscape mode keeps image on top', (
    t,
  ) async {
    await pumpAt(t, listeningGroup(3), const Size(800, 400), web: false);
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('P3 landscape mode in portrait keeps image on top', (t) async {
    await pumpAt(
      t,
      listeningGroup(3),
      const Size(400, 800),
      web: false,
      landscape: true,
    );
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('P1 landscape mode keeps image on top', (t) async {
    await pumpAt(
      t,
      p1Group(),
      const Size(800, 400),
      web: false,
      landscape: true,
    );
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('P7 landscape mode on phone splits passages and questions', (
    t,
  ) async {
    await pumpAt(
      t,
      p7Group(),
      const Size(700, 360),
      web: false,
      landscape: true,
    );
    expect(find.byType(VerticalDivider), findsOneWidget);
    final passageX = t
        .getCenter(find.text('The office will close early on Friday.'))
        .dx;
    final questionX = t
        .getCenter(find.text('147. What is the purpose of the email?'))
        .dx;
    expect(passageX, lessThan(questionX));
  });

  testWidgets('P7 multi-image landscape mode splits instead of tabs', (
    t,
  ) async {
    await pumpAt(
      t,
      p7Group(images: const ['images/t01/p7/a.png', 'images/t01/p7/b.png']),
      const Size(700, 360),
      web: false,
      landscape: true,
    );
    expect(find.byType(VerticalDivider), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
  });

  testWidgets('P7 phone landscape without landscape mode keeps tabs', (
    t,
  ) async {
    await pumpAt(t, p7Group(), const Size(700, 360), web: false);
    expect(find.byType(VerticalDivider), findsNothing);
    expect(find.byType(TabBar), findsOneWidget);
  });
}
