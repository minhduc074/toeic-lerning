import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/core/ui/horizontal_scroll_area.dart';
import 'package:toeic_app/features/practice/scope_store.dart';
import 'package:toeic_app/features/practice/setup_sheet.dart';

Widget sheetApp({Set<String>? initialScope}) => ProviderScope(
  overrides: [
    appUserProvider.overrideWith((ref) => Stream.value(null)),
    partScopeTestsProvider.overrideWith(
      (ref, part) async => const ['H201', 'H202', 'T01'],
    ),
  ],
  child: MaterialApp(
    theme: AppTheme.light(),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () =>
                showSessionSetup(context, 5, initialScope: initialScope),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('setup sheet lets the learner pick exam scope for both modes', (
    t,
  ) async {
    await t.pumpWidget(sheetApp());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.text('Phạm vi đề'), findsOneWidget);
    expect(find.text('Tất cả đề'), findsWidgets);
    expect(find.text('H2-01'), findsOneWidget);
    expect(find.text('H2-02'), findsOneWidget);
    expect(find.text('T01'), findsOneWidget);
    expect(find.text('Rút câu từ tất cả đề có Part 5.'), findsOneWidget);
    expect(find.byType(HorizontalScrollArea), findsOneWidget);

    await t.ensureVisible(find.text('H2-01'));
    await t.tap(find.text('H2-01'));
    await t.tap(find.text('H2-02'));
    await t.pump();
    expect(find.text('Chỉ rút câu từ: H2-01, H2-02.'), findsNothing);
    expect(await ScopeStore.load(5), {'H201', 'H202'});

    await t.ensureVisible(find.text('Thi thử'));
    await t.tap(find.text('Thi thử'));
    await t.pump();
    expect(find.text('Chỉ rút câu từ: H2-01, H2-02.'), findsNothing);

    await t.ensureVisible(find.text('Tất cả đề').last);
    await t.tap(find.text('Tất cả đề').last);
    await t.pump();
    expect(find.text('Rút câu từ tất cả đề có Part 5.'), findsOneWidget);
    expect(await ScopeStore.load(5), isEmpty);
  });

  testWidgets('setup sheet restores the scope saved on this device', (t) async {
    await ScopeStore.save(5, {'H201'});
    await t.pumpWidget(sheetApp());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.text('Chỉ rút câu từ: H2-01.'), findsNothing);
  });

  testWidgets('stale saved scope is ignored when the test is unavailable', (
    t,
  ) async {
    await ScopeStore.save(5, {'ARCHIVED'});
    await t.pumpWidget(sheetApp());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.text('Rút câu từ tất cả đề có Part 5.'), findsOneWidget);
  });
  testWidgets(
    'initial practice-tab scope is summarized without listing exams',
    (t) async {
      await t.pumpWidget(sheetApp(initialScope: {'H201', 'H202'}));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();

      expect(find.text('H2-01, H2-02'), findsWidgets);
      expect(find.text('Chỉ rút câu từ: H2-01, H2-02.'), findsNothing);
    },
  );

  testWidgets('wide layouts present setup as a centered dialog', (t) async {
    t.view.physicalSize = const Size(1200, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(sheetApp());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(t.getCenter(find.byType(Dialog)).dx, closeTo(600, 1));
    expect(find.text('Phạm vi đề'), findsOneWidget);
    expect(find.byType(HorizontalScrollArea), findsOneWidget);
  });

  testWidgets('setup sheet offers the attempted review source', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(sheetApp());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    await t.ensureVisible(find.text('Đã làm'));
    await t.tap(find.text('Đã làm'));
    await t.pump();

    expect(find.textContaining('không phân biệt đúng sai'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
