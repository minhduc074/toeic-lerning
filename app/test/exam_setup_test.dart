import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/exam/exam_setup.dart';

Widget sheetApp() => ProviderScope(
  overrides: [
    examCatalogProvider.overrideWith(
      (ref) async => const [
        ExamTestInfo(
          testId: 'T01',
          sections: {
            ExamSection.listening: ExamSectionStatus(
              groupCount: 54,
              questionCount: 100,
              partCount: 4,
            ),
          },
        ),
      ],
    ),
  ],
  child: MaterialApp(
    theme: AppTheme.light(),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => showExamSetup(context, ExamSection.listening),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('question range defaults to the whole section and validates', (
    t,
  ) async {
    await t.pumpWidget(sheetApp());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Làm toàn bộ Listening.'), findsOneWidget);
    expect(find.text('Đề luyện 01'), findsOneWidget);
    expect(find.text('Đủ 100 câu thi'), findsOneWidget);
    expect(find.textContaining('54 bộ'), findsNothing);

    await t.enterText(find.widgetWithText(TextField, 'Đến câu'), '49');
    await t.pump();
    expect(
      find.text('Chỉ làm câu 1–49. Chọn đề bên dưới để bắt đầu.'),
      findsOneWidget,
    );

    await t.enterText(find.widgetWithText(TextField, 'Từ câu'), '50');
    await t.pump();
    expect(
      find.text('Câu bắt đầu phải nhỏ hơn hoặc bằng câu kết thúc.'),
      findsOneWidget,
    );

    await t.enterText(find.widgetWithText(TextField, 'Đến câu'), '150');
    await t.pump();
    expect(find.text('Chọn trong khoảng câu 1–100.'), findsOneWidget);

    await t.tap(find.text('Cả đề'));
    await t.pump();
    expect(find.text('Làm toàn bộ Listening.'), findsOneWidget);
  });

  testWidgets('wide layouts present exam setup as a centered dialog', (
    t,
  ) async {
    t.view.physicalSize = const Size(1200, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(sheetApp());
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(t.getCenter(find.byType(Dialog)).dx, closeTo(600, 1));
    expect(find.text('Phạm vi câu'), findsOneWidget);
  });
}
