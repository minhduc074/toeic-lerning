import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/home/home_screen.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

Widget home() => ProviderScope(
  overrides: [
    authStateProvider.overrideWith((ref) => Stream.value(null)),
    appUserProvider.overrideWith((ref) => Stream.value(null)),
    pendingSessionProvider.overrideWith((ref) async => null),
  ],
  child: MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
);

void main() {
  const title = 'TOEIC Practice';
  const examHeader = 'LÀM THEO ĐỀ';

  testWidgets('exam section is hidden until the title is tapped 10 times', (
    t,
  ) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    expect(find.text(examHeader), findsNothing);

    for (var i = 0; i < 9; i++) {
      await t.tap(find.text(title));
    }
    await t.pumpAndSettle();
    expect(find.text(examHeader), findsNothing);

    await t.tap(find.text(title));
    await t.pumpAndSettle();
    expect(find.text(examHeader), findsOneWidget);
  });

  testWidgets('account menu unlocks the exam section on any platform', (
    t,
  ) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    expect(find.text(examHeader), findsNothing);

    await t.tap(find.byIcon(Icons.account_circle_outlined));
    await t.pumpAndSettle();
    await t.tap(find.text('Mở khóa làm theo đề'));
    await t.pumpAndSettle();
    expect(find.text(examHeader), findsOneWidget);
    expect(find.text('LISTENING'), findsOneWidget);

    await t.tap(find.byIcon(Icons.account_circle_outlined));
    await t.pumpAndSettle();
    expect(find.text('Mở khóa làm theo đề'), findsNothing);
  });

  testWidgets('locked accounts see no practice content', (t) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    expect(find.text('Tài khoản chưa được mở khóa'), findsOneWidget);
    expect(find.text('LISTENING'), findsNothing);
    expect(find.text('READING'), findsNothing);
    expect(find.text('P1'), findsNothing);
  });

  testWidgets('taps separated by a pause do not count as consecutive', (
    t,
  ) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    for (var i = 0; i < 9; i++) {
      await t.tap(find.text(title));
    }
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 3)));
    await t.tap(find.text(title));
    await t.pumpAndSettle();
    expect(find.text(examHeader), findsNothing);
  });
}
