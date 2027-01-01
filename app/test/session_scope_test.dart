import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toeic_app/core/firebase/group_repository.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/models/part_index.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/offline/offline_content_repository.dart';
import 'package:toeic_app/core/offline/offline_pack_repository.dart';
import 'package:toeic_app/core/offline/offline_pack_store_stub.dart';
import 'package:toeic_app/core/offline/offline_progress_service.dart';
import 'package:toeic_app/core/offline/offline_providers.dart';
import 'package:toeic_app/features/practice/audio_media_store.dart';
import 'package:toeic_app/features/practice/media_cache.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'u1';

  @override
  bool get isAnonymous => false;
}

class _MemoryAudioStore implements AudioMediaStore {
  @override
  Future<String?> get(String key) async => null;

  @override
  Future<String> put(String key, Uint8List bytes, String contentType) async =>
      'memory:$key';

  @override
  Future<Uint8List?> getBytes(String key) async => null;

  @override
  Future<void> putBytes(String key, Uint8List data) async {}
}

class _FakeProgress extends Fake implements OfflineProgressService {
  _FakeProgress(this.progress);

  final PartProgress progress;

  @override
  Future<PartProgress> get(String uid, int part) async => progress;
}

class _FakeGroups extends Fake implements GroupRepository {
  _FakeGroups(this.groups, this.index);

  final List<QuestionGroup> groups;
  final PartIndex index;

  @override
  Future<PartIndex> publishedPartIndex(int part) async => index;

  @override
  Future<List<QuestionGroup>> groupsByIds(List<String> ids) async {
    final byId = {for (final group in groups) group.id: group};
    return [
      for (final id in ids)
        if (byId[id] case final group?) group,
    ];
  }
}

QuestionGroup group(String id, String testId) => QuestionGroup(
  id: id,
  part: 5,
  source: GroupSource(kind: SourceKind.test, testId: testId),
  questions: const [Question(no: 101, answer: 'A')],
);

Future<ProviderContainer> containerFor({
  required PartIndex index,
  required List<QuestionGroup> groups,
  required PartProgress progress,
}) async {
  SharedPreferences.setMockInitialValues({});
  final packs = OfflinePackRepository(store: OfflinePackStoreImpl());
  await packs.init();
  final content = ContentRepository(
    groups: _FakeGroups(groups, index),
    packs: packs,
    isOnline: () async => true,
  );
  final cache = PracticeMediaCache(
    resolveUrl: (_) async => 'https://media.test/x',
    audioStore: _MemoryAudioStore(),
    offline: packs,
  );
  final container = ProviderContainer(
    overrides: [
      authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
      contentRepositoryProvider.overrideWithValue(content),
      offlineProgressServiceProvider.overrideWithValue(_FakeProgress(progress)),
      offlinePackRepositoryProvider.overrideWithValue(packs),
      practiceMediaCacheProvider.overrideWithValue(cache),
    ],
  );
  addTearDown(container.dispose);
  final sub = container.listen(authStateProvider, (_, _) {});
  addTearDown(sub.close);
  await container.read(authStateProvider.future);
  return container;
}

void main() {
  final groups = [
    group('h201-a', 'H201'),
    group('h201-b', 'H201'),
    group('h202-a', 'H202'),
    group('h202-b', 'H202'),
    group('t01-a', 'T01'),
  ];
  const index = PartIndex(
    groupIds: ['h201-a', 'h201-b', 'h202-a', 'h202-b', 't01-a'],
    byTest: {
      'H201': ['h201-a', 'h201-b'],
      'H202': ['h202-a', 'h202-b'],
      'T01': ['t01-a'],
    },
  );

  test('random start only samples the selected tests', () async {
    final container = await containerFor(
      index: index,
      groups: groups,
      progress: const PartProgress(),
    );
    final controller = container.read(sessionControllerProvider.notifier);
    await controller.start(
      part: 5,
      mode: SessionMode.test,
      count: 2,
      testIds: const {'H202'},
    );

    final state = container.read(sessionControllerProvider)!;
    expect(state.phase, PracticePhase.ready, reason: state.error);
    expect(state.mode, SessionMode.test);
    expect(state.groups.map((g) => g.id).toSet(), {'h202-a', 'h202-b'});
    expect(state.resetSeen, isFalse);
  });

  test('scoped fresh does not reset the whole-part seen cycle', () async {
    final container = await containerFor(
      index: index,
      groups: groups,
      progress: const PartProgress(
        seenGroupIds: {'h201-a', 'h201-b', 'h202-a', 'h202-b'},
      ),
    );
    final controller = container.read(sessionControllerProvider.notifier);
    await controller.start(
      part: 5,
      mode: SessionMode.practice,
      count: 1,
      testIds: const {'H202'},
    );

    final state = container.read(sessionControllerProvider)!;
    expect(state.groups.single.id, startsWith('h202-'));
    expect(state.resetSeen, isFalse);
  });

  test(
    'unscoped fresh still resets the cycle when the part is exhausted',
    () async {
      final container = await containerFor(
        index: index,
        groups: groups,
        progress: const PartProgress(
          seenGroupIds: {'h201-a', 'h201-b', 'h202-a', 'h202-b', 't01-a'},
        ),
      );
      final controller = container.read(sessionControllerProvider.notifier);
      await controller.start(part: 5, mode: SessionMode.practice, count: 2);

      final state = container.read(sessionControllerProvider)!;
      expect(state.groups, hasLength(2));
      expect(state.resetSeen, isTrue);
    },
  );

  test(
    'attempted start samples only attempted groups inside the scope',
    () async {
      final container = await containerFor(
        index: index,
        groups: groups,
        progress: const PartProgress(attemptedGroupIds: {'h202-a', 't01-a'}),
      );
      final controller = container.read(sessionControllerProvider.notifier);
      await controller.start(
        part: 5,
        mode: SessionMode.practice,
        count: 5,
        source: SessionSource.attempted,
        testIds: const {'H202'},
      );

      final state = container.read(sessionControllerProvider)!;
      expect(state.phase, PracticePhase.ready, reason: state.error);
      expect(state.groups.map((g) => g.id), ['h202-a']);
      expect(state.resetSeen, isFalse);
    },
  );

  test('attempted start explains when nothing has been recorded yet', () async {
    final container = await containerFor(
      index: index,
      groups: groups,
      progress: const PartProgress(),
    );
    final controller = container.read(sessionControllerProvider.notifier);
    await controller.start(
      part: 5,
      mode: SessionMode.practice,
      count: 2,
      source: SessionSource.attempted,
    );

    final state = container.read(sessionControllerProvider)!;
    expect(state.phase, PracticePhase.error);
    expect(state.error, contains('Chưa có câu đã làm'));
    expect(state.error, contains('sau bản cập nhật này'));
  });
}
