import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/models/app_user.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/offline/connectivity.dart';
import 'package:toeic_app/core/offline/offline_pack.dart';
import 'package:toeic_app/core/offline/offline_pack_repository.dart';
import 'package:toeic_app/core/offline/offline_pack_store_stub.dart';
import 'package:toeic_app/core/offline/offline_providers.dart';
import 'package:toeic_app/core/offline/offline_sync.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/exam/exam_setup.dart';
import 'package:toeic_app/features/home/home_screen.dart';
import 'package:toeic_app/features/offline/offline_packs_screen.dart';
import 'package:toeic_app/features/practice/landscape_mode.dart';
import 'package:toeic_app/features/practice/media_cache.dart';
import 'package:toeic_app/features/practice/practice_screen.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'u1';

  @override
  bool get isAnonymous => false;

  @override
  String? get displayName => 'An';

  @override
  String? get email => 'an@example.com';

  @override
  String? get photoURL => null;
}

QuestionGroup _group() => QuestionGroup(
  id: 'T01-p3-q032',
  part: 3,
  source: const GroupSource(kind: SourceKind.test, testId: 'T01'),
  questions: [
    Question(
      no: 32,
      prompt: 'What are the speakers discussing?',
      options: const [
        QuestionOption(key: 'A', text: 'One'),
        QuestionOption(key: 'B', text: 'Two'),
        QuestionOption(key: 'C', text: 'Three'),
        QuestionOption(key: 'D', text: 'Four'),
      ],
      answer: 'A',
    ),
  ],
);

Future<OfflinePackRepository> _repoWithT01Listening() async {
  final store = OfflinePackStoreImpl();
  final writer = await store.beginWrite(
    const OfflinePackKey('T01', ExamSection.listening),
  );
  await writer.commit(
    OfflinePackData(
      meta: OfflinePackMeta(
        testId: 'T01',
        section: ExamSection.listening,
        contentVersion: 1,
        downloadedAt: DateTime.utc(2026, 12, 22),
        sizeBytes: 10 * 1024 * 1024,
        groupCount: 1,
        questionCount: 3,
      ),
      groups: [_group()],
      media: writer.media,
    ),
  );
  final repo = OfflinePackRepository(store: store);
  await repo.init();
  return repo;
}

class _FakeSessionController extends SessionController {
  _FakeSessionController(this.initial);
  final PracticeState initial;

  @override
  PracticeState? build() => initial;
}

PracticeState _state(QuestionGroup group, {bool exam = false}) =>
    PracticeState(
      phase: PracticePhase.ready,
      part: group.part,
      mode: exam ? SessionMode.test : SessionMode.practice,
      source: exam ? SessionSource.exam : SessionSource.fresh,
      count: 1,
      section: exam ? ExamSection.listening : null,
      testId: exam ? 'T01' : null,
      groups: [group],
      startedAt: DateTime(2026),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('offline screen shows installed packs and deletes them', (t) async {
    final repo = await _repoWithT01Listening();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          examCatalogProvider.overrideWith(
            (ref) async => const [
              ExamTestInfo(
                testId: 'T01',
                sections: {
                  ExamSection.listening: ExamSectionStatus(
                    groupCount: 1,
                    questionCount: 3,
                    partCount: 1,
                  ),
                },
              ),
            ],
          ),
          offlinePackRepositoryProvider.overrideWithValue(repo),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
          offlineContentVersionProvider.overrideWith((ref) async => 1),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const OfflinePacksScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Đề tải về'), findsOneWidget);
    expect(find.text('Đề luyện 01'), findsOneWidget);
    expect(find.textContaining('Đã tải · 10.0 MB'), findsOneWidget);
    expect(find.text('Chưa tải'), findsOneWidget);

    await t.tap(find.byTooltip('Xoá đề đã tải'));
    await t.pumpAndSettle();
    expect(find.text('Xoá đề đã tải?'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Xoá'));
    await t.pumpAndSettle();

    expect(find.textContaining('Đã tải ·'), findsNothing);
    expect(find.text('Chưa tải'), findsNWidgets(2));
    expect(repo.installedPacks, isEmpty);
  });

  testWidgets('offline screen disables downloading without network', (t) async {
    final repo = OfflinePackRepository(store: OfflinePackStoreImpl());
    await repo.init();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          examCatalogProvider.overrideWith(
            (ref) async => const [
              ExamTestInfo(
                testId: 'T01',
                sections: {
                  ExamSection.listening: ExamSectionStatus(
                    groupCount: 1,
                    questionCount: 3,
                    partCount: 1,
                  ),
                },
              ),
            ],
          ),
          offlinePackRepositoryProvider.overrideWithValue(repo),
          onlineProvider.overrideWith((ref) => Stream.value(false)),
          offlineContentVersionProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const OfflinePacksScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.textContaining('Đang offline'), findsOneWidget);
    expect(find.text('Chưa tải · cần mạng'), findsNWidgets(2));
    final buttons = t.widgetList<FilledButton>(
      find.widgetWithText(FilledButton, 'Tải'),
    );
    expect(buttons, isNotEmpty);
    expect(buttons.every((button) => button.onPressed == null), isTrue);
  });

  testWidgets('exam picker marks downloaded section and disables missing offline', (
    t,
  ) async {
    final repo = await _repoWithT01Listening();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          examCatalogProvider.overrideWith(
            (ref) async => const [
              ExamTestInfo(
                testId: 'T01',
                sections: {
                  ExamSection.listening: ExamSectionStatus(
                    groupCount: 1,
                    questionCount: 3,
                    partCount: 1,
                  ),
                },
              ),
            ],
          ),
          offlinePackRepositoryProvider.overrideWithValue(repo),
          onlineProvider.overrideWith((ref) => Stream.value(false)),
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
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.textContaining('Đã tải offline'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_done), findsOneWidget);
  });

  testWidgets('practice shows "Làm đề đó" for a downloaded test question', (
    t,
  ) async {
    final repo = await _repoWithT01Listening();
    final group = _group();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(
            () => _FakeSessionController(_state(group)),
          ),
          offlinePackRepositoryProvider.overrideWithValue(repo),
          practiceMediaCacheProvider.overrideWith(
            (ref) => PracticeMediaCache(
              resolveUrl: (_) async => throw StateError('offline'),
            ),
          ),
          landscapeModeProvider.overrideWith(
            () => LandscapeModeController(initial: false),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const PracticeScreen(part: 3),
        ),
      ),
    );
    await t.pump();

    expect(find.text('Làm đề đó'), findsOneWidget);
    expect(find.text('Câu này thuộc T01 · Listening'), findsOneWidget);
  });

  testWidgets('"Làm đề đó" is hidden while already doing that exam', (t) async {
    final repo = await _repoWithT01Listening();
    final group = _group();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          sessionControllerProvider.overrideWith(
            () => _FakeSessionController(_state(group, exam: true)),
          ),
          offlinePackRepositoryProvider.overrideWithValue(repo),
          practiceMediaCacheProvider.overrideWith(
            (ref) => PracticeMediaCache(
              resolveUrl: (_) async => throw StateError('offline'),
            ),
          ),
          landscapeModeProvider.overrideWith(
            () => LandscapeModeController(initial: false),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const PracticeScreen(part: 3),
        ),
      ),
    );
    await t.pump();

    expect(find.text('Làm đề đó'), findsNothing);
  });

  testWidgets('home lists downloaded packs and pending sync results', (t) async {
    final repo = await _repoWithT01Listening();
    final pending = PendingResult(
      id: 's1',
      createdAt: DateTime.utc(2026, 12, 22),
      session: const PracticeSession(
        id: 's1',
        part: 1,
        mode: SessionMode.test,
        source: SessionSource.exam,
        section: 'listening',
        testId: 'T01',
        parts: [1],
        groupIds: ['g1'],
        answers: {'g1#1': 'A'},
        correct: 1,
        total: 1,
        durationSec: 5,
      ),
      outcomes: {
        1: const PartOutcome(
          groupIds: ['g1'],
          correct: 1,
          total: 1,
          wrongQuestionKeys: {},
          correctQuestionKeys: {'g1#1'},
        ),
      },
      resetSeen: false,
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
          appUserProvider.overrideWith(
            (ref) => Stream.value(
              const AppUser(
                uid: 'u1',
                displayName: 'An',
                examsUnlocked: true,
              ),
            ),
          ),
          pendingSessionProvider.overrideWith((ref) async => null),
          pendingResultsProvider.overrideWith((ref) async => [pending]),
          offlinePackRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('1 kết quả đang chờ đồng bộ'), findsOneWidget);
    expect(find.text('ĐỀ ĐÃ TẢI'), findsOneWidget);
    expect(find.text('T01 · Listening'), findsNothing);

    await t.tap(find.text('ĐỀ ĐÃ TẢI'));
    await t.pumpAndSettle();
    expect(find.text('T01 · Listening'), findsOneWidget);

    await t.tap(find.text('ĐỀ ĐÃ TẢI'));
    await t.pumpAndSettle();
    expect(find.text('T01 · Listening'), findsNothing);
  });
}
