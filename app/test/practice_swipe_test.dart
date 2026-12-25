import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/core/ui/swipe_navigation_surface.dart';
import 'package:toeic_app/features/practice/group_view.dart';
import 'package:toeic_app/features/practice/media_cache.dart';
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
);

QuestionGroup p7(int no) => QuestionGroup(
  id: 't01-p7-q$no',
  part: 7,
  passages: const [
    Passage(
      type: 'email',
      title: 'To: staff',
      body: 'The office will close early on Friday.',
    ),
  ],
  questions: [
    Question(
      no: no,
      prompt: 'What is the purpose of the email?',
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

  @override
  void goTo(int index) {
    final s = state;
    if (s == null || index < 0 || index >= s.groups.length) return;
    state = s.copyWith(groupIndex: index);
  }
}

PracticeState stateFor(
  List<QuestionGroup> groups, {
  SessionMode mode = SessionMode.test,
  SessionSource source = SessionSource.fresh,
}) => PracticeState(
  phase: PracticePhase.ready,
  part: groups.first.part,
  mode: mode,
  source: source,
  count: groups.length,
  groups: groups,
  startedAt: DateTime(2026),
);

Future<ProviderContainer> pumpPractice(
  WidgetTester t,
  PracticeState state,
) async {
  t.view.physicalSize = const Size(390, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);

  final container = ProviderContainer(
    overrides: [
      sessionControllerProvider.overrideWith(() => _Fake(state)),
      webLayoutProvider.overrideWithValue(false),
      practiceMediaCacheProvider.overrideWith(
        (ref) => PracticeMediaCache(
          resolveUrl: (_) async => throw StateError('offline'),
        ),
      ),
    ],
  );
  addTearDown(container.dispose);

  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.learnerLight(),
        home: PracticeScreen(part: state.part),
      ),
    ),
  );
  await t.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('content swipe navigates groups and last group does not submit', (
    t,
  ) async {
    final groups = [p5(101), p5(102)];
    final container = await pumpPractice(t, stateFor(groups));
    final content = find.byType(SwipeNavigationSurface).first;

    await t.drag(content, const Offset(-160, 0));
    await t.pumpAndSettle();
    expect(container.read(sessionControllerProvider)!.groupIndex, 1);
    expect(find.text('Part 5 · Câu 2/2'), findsOneWidget);

    await t.drag(content, const Offset(-160, 0));
    await t.pumpAndSettle();
    expect(container.read(sessionControllerProvider)!.groupIndex, 1);
    expect(
      container.read(sessionControllerProvider)!.phase,
      PracticePhase.ready,
    );

    await t.drag(content, const Offset(160, 0));
    await t.pumpAndSettle();
    expect(container.read(sessionControllerProvider)!.groupIndex, 0);
  });

  testWidgets('practice mode blocks forward swipe until group is answered', (
    t,
  ) async {
    final groups = [p5(101), p5(102)];
    final container = await pumpPractice(
      t,
      stateFor(groups, mode: SessionMode.practice),
    );

    await t.drag(
      find.byType(SwipeNavigationSurface).first,
      const Offset(-160, 0),
    );
    await t.pumpAndSettle();
    expect(container.read(sessionControllerProvider)!.groupIndex, 0);
  });

  testWidgets('bottom navigation swipe changes groups', (t) async {
    final groups = [p5(101), p5(102)];
    final container = await pumpPractice(t, stateFor(groups));

    await t.drag(
      find.byType(SwipeNavigationSurface).last,
      const Offset(-160, 0),
    );
    await t.pumpAndSettle();
    expect(container.read(sessionControllerProvider)!.groupIndex, 1);

    await t.drag(
      find.byType(SwipeNavigationSurface).last,
      const Offset(160, 0),
    );
    await t.pumpAndSettle();
    expect(container.read(sessionControllerProvider)!.groupIndex, 0);
  });

  testWidgets(
    'P7 content swipe changes tab, not group; nav swipe changes group',
    (t) async {
      final groups = [p7(147), p7(148)];
      final container = await pumpPractice(t, stateFor(groups));

      final tabBar = t.widget<TabBar>(find.byType(TabBar));
      expect(tabBar.controller!.index, 0);
      expect(container.read(sessionControllerProvider)!.groupIndex, 0);

      await t.drag(
        find.byType(SwipeNavigationSurface).first,
        const Offset(-240, 0),
      );
      await t.pumpAndSettle();
      expect(container.read(sessionControllerProvider)!.groupIndex, 0);
      expect(t.widget<TabBar>(find.byType(TabBar)).controller!.index, 1);

      await t.drag(
        find.byType(SwipeNavigationSurface).last,
        const Offset(-160, 0),
      );
      await t.pumpAndSettle();
      expect(container.read(sessionControllerProvider)!.groupIndex, 1);
      expect(t.widget<TabBar>(find.byType(TabBar)).controller!.index, 1);
    },
  );
}
