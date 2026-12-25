import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/input/keyboard_nav.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/core/ui/responsive.dart';
import 'package:toeic_app/features/home/account_sheet.dart';
import 'package:toeic_app/features/home/main_shell.dart';
import 'package:toeic_app/features/practice/group_view.dart';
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

  @override
  void answer(String groupId, int qno, String letter) {
    final s = state;
    if (s == null) return;
    state = s.copyWith(
      answers: {
        ...s.answers,
        SessionController.answerKey(groupId, qno): letter,
      },
    );
  }
}

void main() {
  group('shellTabDirection', () {
    test('maps arrows and WASD to previous/next', () {
      for (final key in [
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.keyA,
        LogicalKeyboardKey.keyW,
      ]) {
        expect(shellTabDirection(key), TabNavDirection.previous);
      }
      for (final key in [
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.keyD,
        LogicalKeyboardKey.keyS,
      ]) {
        expect(shellTabDirection(key), TabNavDirection.next);
      }
    });

    test('ignores modified keys', () {
      expect(
        shellTabDirection(LogicalKeyboardKey.arrowRight, control: true),
        isNull,
      );
      expect(shellTabDirection(LogicalKeyboardKey.keyD, shift: true), isNull);
      expect(
        shellTabDirection(LogicalKeyboardKey.arrowDown, alt: true),
        isNull,
      );
      expect(shellTabDirection(LogicalKeyboardKey.keyS, meta: true), isNull);
    });
  });

  group('practiceKeyAction', () {
    PracticeKeyAction? wide(LogicalKeyboardKey key, {bool control = false}) =>
        practiceKeyAction(
          key,
          wideWeb: true,
          review: false,
          audioAvailable: true,
          audioCanSeek: true,
          control: control,
        );

    test('wide web uses WASD/arrows for group navigation', () {
      expect(wide(LogicalKeyboardKey.keyA), PracticeKeyAction.previousGroup);
      expect(
        wide(LogicalKeyboardKey.arrowLeft),
        PracticeKeyAction.previousGroup,
      );
      expect(wide(LogicalKeyboardKey.keyD), PracticeKeyAction.nextGroup);
      expect(wide(LogicalKeyboardKey.arrowRight), PracticeKeyAction.nextGroup);
    });

    test('wide web digits answer and letters do not', () {
      expect(wide(LogicalKeyboardKey.digit1), PracticeKeyAction.answerA);
      expect(wide(LogicalKeyboardKey.numpad4), PracticeKeyAction.answerD);
      expect(wide(LogicalKeyboardKey.keyA), PracticeKeyAction.previousGroup);
      expect(wide(LogicalKeyboardKey.keyB), isNull);
    });

    test('wide web uses Ctrl+arrows for audio seek', () {
      expect(
        wide(LogicalKeyboardKey.arrowLeft, control: true),
        PracticeKeyAction.seekBack,
      );
      expect(
        wide(LogicalKeyboardKey.arrowRight, control: true),
        PracticeKeyAction.seekForward,
      );
    });

    test('narrow web keeps legacy A-D answers and arrow seek', () {
      expect(
        practiceKeyAction(
          LogicalKeyboardKey.keyA,
          wideWeb: false,
          review: false,
          audioAvailable: true,
          audioCanSeek: true,
        ),
        PracticeKeyAction.answerA,
      );
      expect(
        practiceKeyAction(
          LogicalKeyboardKey.arrowRight,
          wideWeb: false,
          review: false,
          audioAvailable: true,
          audioCanSeek: true,
        ),
        PracticeKeyAction.seekForward,
      );
    });

    test('review navigates but never answers', () {
      expect(
        practiceKeyAction(
          LogicalKeyboardKey.arrowLeft,
          wideWeb: true,
          review: true,
          audioAvailable: false,
          audioCanSeek: false,
        ),
        PracticeKeyAction.previousGroup,
      );
      expect(
        practiceKeyAction(
          LogicalKeyboardKey.digit1,
          wideWeb: true,
          review: true,
          audioAvailable: false,
          audioCanSeek: false,
        ),
        isNull,
      );
    });
  });

  testWidgets('wide web shell changes main tabs with arrows/WASD', (t) async {
    t.view.physicalSize = const Size(1200, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final container = ProviderContainer(
      overrides: [
        webPlatformProvider.overrideWithValue(true),
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        appUserProvider.overrideWith((ref) => Stream.value(null)),
      ],
    );
    addTearDown(container.dispose);

    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.learnerLight(),
          home: const MainShell(),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(container.read(mainTabProvider), 0);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pump();
    expect(container.read(mainTabProvider), 1);

    await t.sendKeyEvent(LogicalKeyboardKey.keyD);
    await t.pump();
    expect(container.read(mainTabProvider), 2);

    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pump();
    expect(container.read(mainTabProvider), 3);

    await t.sendKeyEvent(LogicalKeyboardKey.keyS);
    await t.pump();
    expect(container.read(mainTabProvider), 4);

    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pump();
    expect(container.read(mainTabProvider), 4);

    await t.sendKeyEvent(LogicalKeyboardKey.keyW);
    await t.pump();
    expect(container.read(mainTabProvider), 3);

    await t.sendKeyEvent(LogicalKeyboardKey.keyA);
    await t.pump();
    expect(container.read(mainTabProvider), 2);
  });

  testWidgets('wide web practice navigates groups and answers with digits', (
    t,
  ) async {
    t.view.physicalSize = const Size(1200, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final groups = [p5(101), p5(102)];
    final state = PracticeState(
      phase: PracticePhase.ready,
      part: 5,
      mode: SessionMode.test,
      source: SessionSource.fresh,
      count: 2,
      groups: groups,
      startedAt: DateTime(2026),
    );
    final container = ProviderContainer(
      overrides: [
        webLayoutProvider.overrideWithValue(true),
        sessionControllerProvider.overrideWith(() => _Fake(state)),
      ],
    );
    addTearDown(container.dispose);

    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.learnerLight(),
          home: const PracticeScreen(part: 5),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Part 5 · Câu 1/2'), findsOneWidget);

    await t.sendKeyEvent(LogicalKeyboardKey.keyA);
    await t.pump();
    expect(container.read(sessionControllerProvider)!.groupIndex, 0);
    expect(container.read(sessionControllerProvider)!.answers, isEmpty);

    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pump();
    expect(container.read(sessionControllerProvider)!.groupIndex, 1);
    expect(find.text('Part 5 · Câu 2/2'), findsOneWidget);

    await t.sendKeyEvent(LogicalKeyboardKey.digit1);
    await t.pump();
    expect(container.read(sessionControllerProvider)!.answers, {
      't01-p5-q102#102': 'A',
    });
  });

  testWidgets('account sheet shows the keyboard guide on wide web', (t) async {
    t.view.physicalSize = const Size(1200, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          webPlatformProvider.overrideWithValue(true),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          appUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(
          theme: AppTheme.learnerLight(),
          home: const Scaffold(body: AccountSheet()),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Phím tắt trên web'), findsOneWidget);
    await t.tap(find.text('Phím tắt trên web'));
    await t.pumpAndSettle();
    expect(find.text('Tab trước'), findsOneWidget);
    expect(find.text('Chọn đáp án'), findsOneWidget);
  });
}
