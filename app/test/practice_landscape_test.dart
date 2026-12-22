import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/practice/group_view.dart';
import 'package:toeic_app/features/practice/landscape_mode.dart';
import 'package:toeic_app/features/practice/media_cache.dart';
import 'package:toeic_app/features/practice/practice_screen.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

List<QuestionOption> opts() => [
  for (final (i, text) in ['one', 'two', 'three', 'four'].indexed)
    QuestionOption(key: 'ABCD'[i], text: text),
];

QuestionGroup groupFor(int part) => QuestionGroup(
  id: 't01-p$part-q032',
  part: part,
  audioPath: part <= 4 ? 'audio/t01/p$part/q032.mp3' : null,
  imagePaths: part == 3 ? const ['images/t01/p3/q033-graphic-v1.png'] : const [],
  questions: [
    Question(
      no: part == 3 ? 32 : 101,
      prompt: part == 3
          ? 'What are the speakers discussing?'
          : 'The meeting is ------ Friday.',
      options: opts(),
      answer: 'A',
    ),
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

Widget app(QuestionGroup g, {bool web = false, bool landscape = false}) =>
    ProviderScope(
      overrides: [
        sessionControllerProvider.overrideWith(() => _Fake(stateFor(g))),
        webLayoutProvider.overrideWithValue(web),
        landscapeModeProvider.overrideWith(
          () => LandscapeModeController(initial: landscape),
        ),
        practiceMediaCacheProvider.overrideWith(
          (ref) => PracticeMediaCache(
            resolveUrl: (_) async => throw StateError('offline'),
          ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: PracticeScreen(part: g.part),
      ),
    );

Future<void> pumpAt(
  WidgetTester t,
  QuestionGroup g,
  Size size, {
  bool web = false,
  bool landscape = false,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(app(g, web: web, landscape: landscape));
  await t.pump();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('P3 shows the landscape toggle and flips it on/off', (t) async {
    await pumpAt(t, groupFor(3), const Size(400, 800));
    expect(find.byTooltip('Xoay ngang'), findsOneWidget);

    await t.tap(find.byTooltip('Xoay ngang'));
    await t.pump();
    expect(find.byTooltip('Tắt xoay ngang'), findsOneWidget);

    await t.tap(find.byTooltip('Tắt xoay ngang'));
    await t.pump();
    expect(find.byTooltip('Xoay ngang'), findsOneWidget);
  });

  testWidgets('P5 has no landscape toggle', (t) async {
    await pumpAt(t, groupFor(5), const Size(400, 800));
    expect(find.byTooltip('Xoay ngang'), findsNothing);
  });

  testWidgets('wide web hides the landscape toggle', (t) async {
    await pumpAt(t, groupFor(3), const Size(1000, 700), web: true);
    expect(find.byTooltip('Xoay ngang'), findsNothing);
  });

  testWidgets('narrow web shows the landscape toggle', (t) async {
    await pumpAt(t, groupFor(3), const Size(400, 800), web: true);
    expect(find.byTooltip('Xoay ngang'), findsOneWidget);
  });
}
