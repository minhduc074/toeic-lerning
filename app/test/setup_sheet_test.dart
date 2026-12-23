import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/practice/setup_sheet.dart';

Widget sheetApp() => ProviderScope(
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
            onPressed: () => showSessionSetup(context, 5),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('setup sheet lets the learner pick exam scope for both modes', (
    t,
  ) async {
    await t.pumpWidget(sheetApp());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.text('Phạm vi đề'), findsOneWidget);
    expect(find.text('Tất cả đề'), findsOneWidget);
    expect(find.text('H2-01'), findsOneWidget);
    expect(find.text('H2-02'), findsOneWidget);
    expect(find.text('T01'), findsOneWidget);
    expect(find.text('Rút câu từ tất cả đề có Part 5.'), findsOneWidget);

    await t.ensureVisible(find.text('H2-01'));
    await t.tap(find.text('H2-01'));
    await t.tap(find.text('H2-02'));
    await t.pump();
    expect(find.text('Chỉ rút câu từ: H2-01, H2-02.'), findsOneWidget);

    await t.ensureVisible(find.text('Thi thử'));
    await t.tap(find.text('Thi thử'));
    await t.pump();
    expect(find.text('Chỉ rút câu từ: H2-01, H2-02.'), findsOneWidget);

    await t.ensureVisible(find.text('Tất cả đề'));
    await t.tap(find.text('Tất cả đề'));
    await t.pump();
    expect(find.text('Rút câu từ tất cả đề có Part 5.'), findsOneWidget);
  });
}
