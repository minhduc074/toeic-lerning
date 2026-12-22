import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/group_repository.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/offline/offline_content_repository.dart';
import 'package:toeic_app/core/offline/offline_pack.dart';
import 'package:toeic_app/core/offline/offline_pack_repository.dart';
import 'package:toeic_app/core/offline/offline_pack_store_stub.dart';

class _FakeGroups extends Fake implements GroupRepository {
  _FakeGroups({this.fail = false});

  final bool fail;
  int calls = 0;

  @override
  Future<List<ExamTestInfo>> examCatalog() async {
    calls++;
    if (fail) throw StateError('offline');
    return const [
      ExamTestInfo(
        testId: 'T09',
        sections: {
          ExamSection.reading: ExamSectionStatus(
            groupCount: 1,
            questionCount: 1,
            partCount: 1,
          ),
        },
      ),
    ];
  }

  @override
  Future<List<QuestionGroup>> publishedExamGroups(
    String testId,
    ExamSection section,
  ) async {
    calls++;
    if (fail) throw StateError('offline');
    return [_remoteGroup()];
  }

  @override
  Future<List<String>> publishedGroupIds(int part) async {
    calls++;
    if (fail) throw StateError('offline');
    return ['remote-group'];
  }

  @override
  Future<List<QuestionGroup>> groupsByIds(List<String> ids) async {
    calls++;
    if (fail) throw StateError('offline');
    return [_remoteGroup()];
  }
}

QuestionGroup _remoteGroup() => QuestionGroup(
  id: 'remote-group',
  part: 3,
  questions: const [Question(no: 32, answer: 'A')],
);

QuestionGroup _packGroup() => QuestionGroup(
  id: 'T01-p3-q032',
  part: 3,
  source: const GroupSource(kind: SourceKind.test, testId: 'T01'),
  questions: const [Question(no: 32, answer: 'A')],
);

Future<OfflinePackRepository> _packsWithT01() async {
  final store = OfflinePackStoreImpl();
  final writer = await store.beginWrite(
    const OfflinePackKey('T01', ExamSection.listening),
  );
  await writer.commit(
    OfflinePackData(
      meta: OfflinePackMeta(
        testId: 'T01',
        section: ExamSection.listening,
        contentVersion: 2,
        downloadedAt: DateTime.utc(2026, 12, 22),
        sizeBytes: 10,
        groupCount: 1,
        questionCount: 1,
      ),
      groups: [_packGroup()],
      media: writer.media,
    ),
  );
  final repo = OfflinePackRepository(store: store);
  await repo.init();
  return repo;
}

void main() {
  test('offline content resolves exams, random pool and groups from packs', () async {
    final packs = await _packsWithT01();
    final groups = _FakeGroups(fail: true);
    final content = ContentRepository(
      groups: groups,
      packs: packs,
      isOnline: () async => false,
    );

    final catalog = await content.examCatalog();
    expect(catalog, hasLength(1));
    expect(catalog.single.testId, 'T01');
    expect(
      catalog.single.statusFor(ExamSection.listening).questionCount,
      1,
    );

    final exam = await content.publishedExamGroups(
      'T01',
      ExamSection.listening,
    );
    expect(exam.single.id, 'T01-p3-q032');

    await expectLater(
      content.publishedExamGroups('T02', ExamSection.listening),
      throwsA(
        isA<OfflineUnavailableException>().having(
          (e) => e.message,
          'message',
          contains('chưa tải'),
        ),
      ),
    );

    expect(await content.publishedGroupIds(3), ['T01-p3-q032']);
    expect(await content.publishedGroupIds(5), isEmpty);
    expect(
      (await content.groupsByIds(['T01-p3-q032', 'missing']))
          .map((g) => g.id)
          .toList(),
      ['T01-p3-q032'],
    );
    expect(groups.calls, 0);
  });

  test('online content uses Firestore and falls back to packs on error', () async {
    final packs = await _packsWithT01();
    final okGroups = _FakeGroups();
    final online = ContentRepository(
      groups: okGroups,
      packs: packs,
      isOnline: () async => true,
    );

    expect((await online.examCatalog()).single.testId, 'T09');
    expect(
      (await online.publishedExamGroups('T01', ExamSection.listening))
          .single
          .id,
      'remote-group',
    );
    expect(await online.publishedGroupIds(3), ['remote-group']);
    expect(
      (await online.groupsByIds(['remote-group'])).single.id,
      'remote-group',
    );
    expect(okGroups.calls, 4);

    final failing = _FakeGroups(fail: true);
    final fallback = ContentRepository(
      groups: failing,
      packs: packs,
      isOnline: () async => true,
    );
    expect((await fallback.examCatalog()).single.testId, 'T01');
    expect(
      (await fallback.publishedExamGroups('T01', ExamSection.listening))
          .single
          .id,
      'T01-p3-q032',
    );
    expect(await fallback.publishedGroupIds(3), ['T01-p3-q032']);
    expect(
      (await fallback.groupsByIds(['T01-p3-q032'])).single.id,
      'T01-p3-q032',
    );
  });
}
