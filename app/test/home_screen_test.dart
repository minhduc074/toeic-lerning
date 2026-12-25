import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/home/home_screen.dart';
import 'package:toeic_app/features/home/main_shell.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

Widget home() => ProviderScope(
  overrides: [
    authStateProvider.overrideWith((ref) => Stream.value(null)),
    appUserProvider.overrideWith((ref) => Stream.value(null)),
    pendingSessionProvider.overrideWith((ref) async => null),
  ],
  child: MaterialApp(theme: AppTheme.learnerLight(), home: const HomeScreen()),
);

void main() {
  const title = 'Chào bạn';
  final accountName = find.byKey(const ValueKey('account-name'));

  Future<void> tapAccountName(WidgetTester t, int times) async {
    await t.tap(find.byKey(const ValueKey('account-avatar')));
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
    expect(find.textContaining('Listening'), findsNothing);

    await tapAccountName(t, 9);
    expect(find.textContaining('Listening'), findsNothing);

    await t.tap(accountName);
    await t.pump();
    expect(find.text('Chưa có dữ liệu'), findsNothing);

    // Close the account sheet before switching to the newly unlocked exam tab.
    await t.tap(find.byTooltip('Đóng'));
    await t.pumpAndSettle();
    await t.tap(find.text('Làm theo đề').first);
    await t.pumpAndSettle();
    expect(find.textContaining('Listening'), findsWidgets);
  });

  testWidgets('taps on the title do not unlock exams', (t) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    for (var i = 0; i < 10; i++) {
      await t.tap(find.text(title));
    }
    await t.pumpAndSettle();
    expect(find.textContaining('Listening'), findsNothing);
  });

  testWidgets('unlock entry is not shown in the account menu', (t) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('account-avatar')));
    await t.pumpAndSettle();
    expect(find.text('Đăng xuất'), findsOneWidget);
    expect(find.textContaining('Mở khóa'), findsNothing);
  });

  testWidgets('locked accounts see no practice content', (t) async {
    await t.pumpWidget(home());
    await t.pumpAndSettle();
    expect(find.text('Chưa có dữ liệu'), findsOneWidget);
    expect(find.text('Listening'), findsNothing);
    expect(find.text('Reading'), findsNothing);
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
    expect(find.textContaining('Listening'), findsNothing);
  });

  testWidgets('sidebar fits short landscape screens without overflow', (
    t,
  ) async {
    t.view.physicalSize = const Size(900, 340);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          appUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(
          theme: AppTheme.learnerLight(),
          home: const Scaffold(body: MainSidebar()),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Luyện tập'), findsOneWidget);
    expect(find.text('Tài khoản'), findsOneWidget);
  });
}
