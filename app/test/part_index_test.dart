import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/group_repository.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/part_index.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/offline/offline_content_repository.dart';
import 'package:toeic_app/core/offline/offline_pack.dart';
import 'package:toeic_app/core/offline/offline_pack_repository.dart';
import 'package:toeic_app/core/offline/offline_pack_store_stub.dart';

QuestionGroup group(
  String id,
  int part, {
  String? testId,
  SourceKind kind = SourceKind.test,
}) => QuestionGroup(
  id: id,
  part: part,
  questions: [Question(no: 101, answer: 'A')],
  source: testId == null
      ? const GroupSource(kind: SourceKind.generated)
      : GroupSource(kind: kind, testId: testId),
);

class _FakeGroups extends Fake implements GroupRepository {
  _FakeGroups({required this.index, this.examGroups = const {}});

  final PartIndex index;
  final Map<String, List<QuestionGroup>> examGroups;
  final examCalls = <String>[];

  @override
  Future<PartIndex> publishedPartIndex(int part) async => index;

  @override
  Future<List<QuestionGroup>> publishedExamGroups(
    String testId,
    ExamSection section,
  ) async {
    examCalls.add(testId);
    final groups = examGroups[testId];
    if (groups == null) throw StateError('missing $testId');
    return groups;
  }
}

Future<OfflinePackRepository> _packsWithT01AndH201() async {
  final store = OfflinePackStoreImpl();
  for (final testId in ['T01', 'H201']) {
    final writer = await store.beginWrite(
      OfflinePackKey(testId, ExamSection.reading),
    );
    await writer.commit(
      OfflinePackData(
        meta: OfflinePackMeta(
          testId: testId,
          section: ExamSection.reading,
          contentVersion: 1,
          downloadedAt: DateTime.utc(2026, 12, 22),
          sizeBytes: 1,
          groupCount: 1,
          questionCount: 1,
        ),
        groups: [
          group('$testId-p5-q101', 5, testId: testId),
          group('$testId-p6-q131-134', 6, testId: testId),
        ],
        media: writer.media,
      ),
    );
  }
  final repo = OfflinePackRepository(store: store);
  await repo.init();
  return repo;
}

void main() {
  test('PartIndex parses groupIds and byTest from metadata', () {
    final index = PartIndex.fromMeta({
      'groupIds': ['a', 'b', 'c', 'd'],
      'byTest': {
        'H201': ['a', 'b'],
        'H202': ['c'],
        'bad': 'ignored',
      },
    });

    expect(index.groupIds, ['a', 'b', 'c', 'd']);
    expect(index.testIds, ['H201', 'H202']);
    expect(index.idsForTests({'H201', 'H202'}), ['a', 'b', 'c']);
    expect(index.idsForTests({'H202'}), ['c']);
    expect(index.idsForTests(const {}), ['a', 'b', 'c', 'd']);
  });

  test('PartIndex builds byTest from groups and skips generated groups', () {
    final index = PartIndex.fromGroups([
      group('gen-p5-q101', 5),
      group('b2t02-p5-q101', 5, testId: 'H202'),
      group('b2t01-p5-q101', 5, testId: 'H201'),
      group('b2t01-p5-q102', 5, testId: 'H201'),
    ]);

    expect(index.groupIds, [
      'b2t01-p5-q101',
      'b2t01-p5-q102',
      'b2t02-p5-q101',
      'gen-p5-q101',
    ]);
    expect(index.byTest, {
      'H201': ['b2t01-p5-q101', 'b2t01-p5-q102'],
      'H202': ['b2t02-p5-q101'],
    });
  });

  test('scopedGroupIds filters metadata by selected tests', () async {
    final content = ContentRepository(
      groups: _FakeGroups(
        index: const PartIndex(
          groupIds: ['g1', 'g2', 'g3'],
          byTest: {
            'H201': ['g1', 'g2'],
            'H202': ['g3'],
          },
        ),
      ),
      packs: OfflinePackRepository(store: OfflinePackStoreImpl()),
      isOnline: () async => true,
    );

    expect(await content.scopedGroupIds(5, {'H201'}), ['g1', 'g2']);
    expect(await content.scopedGroupIds(5, {'H201', 'H202'}), [
      'g1',
      'g2',
      'g3',
    ]);
    expect(await content.scopedGroupIds(5, const {}), ['g1', 'g2', 'g3']);
  });

  test('scopedGroupIds falls back to exam groups for stale metadata', () async {
    final fake = _FakeGroups(
      index: const PartIndex(groupIds: ['g1', 'g2']),
      examGroups: {
        'H201': [
          group('g1', 5, testId: 'H201'),
          group('other-part', 6, testId: 'H201'),
        ],
        'H202': [group('g2', 5, testId: 'H202')],
      },
    );
    final content = ContentRepository(
      groups: fake,
      packs: OfflinePackRepository(store: OfflinePackStoreImpl()),
      isOnline: () async => true,
    );

    expect(await content.scopedGroupIds(5, {'H201', 'H202'}), ['g1', 'g2']);
    expect(fake.examCalls, ['H201', 'H202']);
  });

  test('offline packs expose part index and scoped ids', () async {
    final packs = await _packsWithT01AndH201();
    final index = packs.partIndexForPart(5);
    expect(index.groupIds, ['H201-p5-q101', 'T01-p5-q101']);
    expect(index.byTest.keys.toSet(), {'H201', 'T01'});
    expect(packs.scopedGroupIdsForPart(5, {'H201'}), ['H201-p5-q101']);
    expect(packs.scopedGroupIdsForPart(5, {'H201', 'T01'}), [
      'H201-p5-q101',
      'T01-p5-q101',
    ]);

    final content = ContentRepository(
      groups: _FakeGroups(index: const PartIndex(groupIds: [])),
      packs: packs,
      isOnline: () async => false,
    );
    expect(await content.scopedGroupIds(5, {'H201'}), ['H201-p5-q101']);
  });
}
