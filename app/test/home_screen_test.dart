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
  final accountName = find.byKey(const ValueKey('account-name'));

  Future<void> tapAccountName(WidgetTester t, int times) async {
    await t.tap(find.byIcon(Icons.account_circle_outlined));
    await t.pumpAndSettle();
    for (var i = 0; i < times; i++) {
      await t.tap(accountName);
    }
    await t.pumpAndSettle();
  }

  testWidgets('ten taps on the account name in the menu unlock exams', (
    t,
  ) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    expect(find.text(examHeader), findsNothing);

    await tapAccountName(t, 9);
    expect(find.text(examHeader), findsNothing);

    await t.tap(accountName);
    await t.pumpAndSettle();
    expect(find.text(examHeader), findsOneWidget);
    expect(find.text('LISTENING'), findsOneWidget);
  });

  testWidgets('taps on the title do not unlock exams', (t) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    for (var i = 0; i < 10; i++) {
      await t.tap(find.text(title));
    }
    await t.pumpAndSettle();
    expect(find.text(examHeader), findsNothing);
  });

  testWidgets('unlock entry is not shown in the account menu', (t) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.account_circle_outlined));
    await t.pumpAndSettle();
    expect(find.text('Đăng xuất'), findsOneWidget);
    expect(find.textContaining('Mở khóa'), findsNothing);
  });

  testWidgets('locked accounts see no practice content', (t) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    expect(find.text('Chưa có dữ liệu'), findsOneWidget);
    expect(find.text('LISTENING'), findsNothing);
    expect(find.text('READING'), findsNothing);
    expect(find.text('P1'), findsNothing);
  });

  testWidgets('taps separated by a pause do not count as consecutive', (
    t,
  ) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    await tapAccountName(t, 9);
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 3)));
    await t.tap(accountName);
    await t.pumpAndSettle();
    expect(find.text(examHeader), findsNothing);
  });
}
