import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/exam/exam_setup.dart';
import 'package:toeic_app/features/home/practice_tab.dart';
import 'package:toeic_app/features/practice/setup_sheet.dart';

Widget practiceTabApp() => ProviderScope(
  overrides: [
    authStateProvider.overrideWith((ref) => Stream.value(null)),
    appUserProvider.overrideWith((ref) => Stream.value(null)),
    examCatalogProvider.overrideWith(
      (ref) async => const [ExamTestInfo(testId: 'T01', sections: {})],
    ),
    partScopeTestsProvider.overrideWith((ref, part) async => const ['T01']),
  ],
  child: MaterialApp(
    theme: AppTheme.learnerLight(),
    home: const Scaffold(body: PracticeTab()),
  ),
);

void main() {
  testWidgets('attempted review card opens setup with attempted source', (
    t,
  ) async {
    t.view.physicalSize = const Size(500, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(practiceTabApp());
    await t.pumpAndSettle();

    await t.tap(find.text('T01'));
    await t.pump();

    expect(find.text('Ôn câu đã làm'), findsOneWidget);
    await t.tap(find.text('Ôn câu đã làm'));
    await t.pumpAndSettle();

    final partTile = find.widgetWithText(ListTile, 'Incomplete Sentences');
    expect(partTile, findsOneWidget);
    await t.tap(partTile);
    await t.pumpAndSettle();

    expect(find.text('Luyện Part 5'), findsOneWidget);
    final segmented = t.widget<SourceSegmented>(find.byType(SourceSegmented));
    expect(segmented.source, SessionSource.attempted);
    expect(find.text('5 câu · Luyện tập · T01'), findsOneWidget);
  });
}
