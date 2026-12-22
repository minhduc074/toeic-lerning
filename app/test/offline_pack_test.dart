import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/offline/offline_pack.dart';
import 'package:toeic_app/core/offline/offline_pack_crypto.dart';
import 'package:toeic_app/core/offline/offline_pack_repository.dart';
import 'package:toeic_app/core/offline/offline_pack_store_stub.dart';

QuestionGroup _group({
  String id = 'T01-p3-q032',
  ExplanationStatus explanationStatus = ExplanationStatus.draft,
}) => QuestionGroup(
  id: id,
  part: 3,
  audioPath: 'audio/t01/p3/q032-034.mp3',
  imagePaths: const ['images/t01/p3/q033-graphic-v1.png'],
  passages: const [Passage(type: 'email', title: 'Hi', body: 'Body')],
  transcript: 'W: Hi',
  transcriptVi: 'W: Chào',
  explanationStatus: explanationStatus,
  questions: [
    Question(
      no: 32,
      prompt: 'What are the speakers discussing?',
      options: const [
        QuestionOption(key: 'A', text: 'One'),
        QuestionOption(key: 'B', text: 'Two'),
      ],
      answer: 'A',
      explanation: 'Because A.',
      explanationVi: 'Vì A.',
      vocab: const [VocabItem(word: 'hi', meaningVi: 'chào')],
      tags: const ['detail'],
    ),
  ],
  source: const GroupSource(kind: SourceKind.test, testId: 'T01', qStart: 32),
  difficulty: 4,
);

class _FakeSource implements OfflinePackSource {
  _FakeSource(this.groups);

  final List<QuestionGroup> groups;

  @override
  Future<int?> currentContentVersion() async => 7;

  @override
  Future<List<QuestionGroup>> examGroups(
    String testId,
    ExamSection section,
  ) async => groups;

  @override
  Future<String> mediaUrl(String storagePath) async =>
      'https://example.test/$storagePath';
}

void main() {
  test('pack manifest roundtrip strips non-learner data and draft explanations', () {
    final group = _group();
    final data = OfflinePackData(
      meta: OfflinePackMeta(
        testId: 'T01',
        section: ExamSection.listening,
        contentVersion: 3,
        downloadedAt: DateTime.utc(2026, 12, 22),
        sizeBytes: 123,
        groupCount: 1,
        questionCount: 1,
      ),
      groups: [group],
      media: const [
        OfflineMediaRef(
          path: 'audio/t01/p3/q032-034.mp3',
          sha256: 'abc',
          size: 100,
          contentType: 'audio/mpeg',
        ),
      ],
    );
    final json = data.toManifestJson();
    final encoded = jsonEncode(json);
    final decoded = OfflinePackData.fromManifestJson(
      (jsonDecode(encoded) as Map).cast<String, dynamic>(),
    );

    expect(decoded.meta.testId, 'T01');
    expect(decoded.meta.section, ExamSection.listening);
    expect(decoded.meta.contentVersion, 3);
    expect(decoded.groups, hasLength(1));
    final restored = decoded.groups.single;
    expect(restored.id, 'T01-p3-q032');
    expect(restored.audioPath, group.audioPath);
    expect(restored.imagePaths, group.imagePaths);
    expect(restored.transcript, 'W: Hi');
    expect(restored.transcriptVi, 'W: Chào');
    expect(restored.questions.single.answer, 'A');
    expect(restored.questions.single.options, hasLength(2));
    expect(restored.questions.single.explanation, isNull);
    expect(restored.questions.single.explanationVi, isNull);
    expect(restored.questions.single.vocab, isEmpty);
    expect(restored.source?.testId, 'T01');
    expect(decoded.media.single.path, group.audioPath);
  });

  test('reviewed explanations are kept in the pack', () {
    final json = offlineGroupJson(
      _group(explanationStatus: ExplanationStatus.reviewed),
    );
    final question = (json['questions'] as List).single as Map;
    expect(question['explanation'], 'Because A.');
    expect(question['explanationVi'], 'Vì A.');
    expect(question['vocab'], hasLength(1));
  });

  test('pack key derivation is stable, 32 bytes and section-specific', () {
    final listening = offlinePackKeyBytes(
      const OfflinePackKey('T01', ExamSection.listening),
    );
    final reading = offlinePackKeyBytes(
      const OfflinePackKey('T01', ExamSection.reading),
    );
    expect(listening, hasLength(32));
    expect(
      listening,
      offlinePackKeyBytes(
        const OfflinePackKey('T01', ExamSection.listening),
      ),
    );
    expect(listening, isNot(equals(reading)));
    expect(
      offlinePackKeyFromId('T01:listening'),
      const OfflinePackKey('T01', ExamSection.listening),
    );
    expect(offlinePackKeyFromId('broken'), isNull);
  });

  test('download stores pack, media, progress and can be deleted', () async {
    final store = OfflinePackStoreImpl();
    final source = _FakeSource([_group()]);
    final requested = <String>[];
    final client = MockClient((request) async {
      requested.add(request.url.toString());
      final isAudio = request.url.path.endsWith('.mp3');
      return http.Response.bytes(
        isAudio ? Uint8List.fromList([1, 2, 3, 4]) : Uint8List.fromList([9, 8]),
        200,
      );
    });
    final repo = OfflinePackRepository(
      store: store,
      source: source,
      client: client,
      concurrency: 2,
    );
    addTearDown(repo.dispose);
    await repo.init();

    final progress = <OfflineDownloadProgress>[];
    final pack = await repo.download(
      const OfflinePackKey('T01', ExamSection.listening),
      onProgress: progress.add,
    );

    expect(pack.meta.contentVersion, 7);
    expect(pack.meta.groupCount, 1);
    expect(pack.meta.questionCount, 1);
    expect(pack.meta.sizeBytes, 6);
    expect(pack.media, hasLength(2));
    expect(requested, hasLength(2));
    expect(progress.last.doneFiles, 2);
    expect(progress.last.totalFiles, 2);
    expect(progress.last.doneBytes, 6);

    expect(repo.installedPacks, hasLength(1));
    expect(repo.groupIdsForPart(3), ['T01-p3-q032']);
    expect(repo.groupsByIds(['T01-p3-q032']).single.id, 'T01-p3-q032');
    expect(
      await repo.mediaBytes('audio/t01/p3/q032-034.mp3'),
      Uint8List.fromList([1, 2, 3, 4]),
    );
    expect(
      await repo.mediaUri('images/t01/p3/q033-graphic-v1.png'),
      'memory:images/t01/p3/q033-graphic-v1.png',
    );
    expect(repo.totalBytes, 6);
    expect((await store.init()).single.meta.testId, 'T01');

    await repo.delete(const OfflinePackKey('T01', ExamSection.listening));
    expect(repo.installedPacks, isEmpty);
    expect(await store.init(), isEmpty);
  });

  test('download cancellation aborts without leaving a pack', () async {
    final store = OfflinePackStoreImpl();
    final repo = OfflinePackRepository(
      store: store,
      source: _FakeSource([_group()]),
      client: MockClient(
        (_) async => http.Response.bytes(Uint8List.fromList([1]), 200),
      ),
    );
    addTearDown(repo.dispose);
    await repo.init();

    await expectLater(
      repo.download(
        const OfflinePackKey('T01', ExamSection.listening),
        isCancelled: () => true,
      ),
      throwsA(isA<OfflineDownloadCancelled>()),
    );
    expect(repo.installedPacks, isEmpty);
    expect(await store.init(), isEmpty);
  });

  test('download failure aborts without leaving a pack', () async {
    final store = OfflinePackStoreImpl();
    final repo = OfflinePackRepository(
      store: store,
      source: _FakeSource([_group()]),
      client: MockClient((_) async => http.Response('nope', 500)),
    );
    addTearDown(repo.dispose);
    await repo.init();

    await expectLater(
      repo.download(const OfflinePackKey('T01', ExamSection.listening)),
      throwsA(isA<OfflinePackException>()),
    );
    expect(repo.installedPacks, isEmpty);
    expect(await store.init(), isEmpty);
  });

  test('empty exam cannot be downloaded', () async {
    final repo = OfflinePackRepository(
      store: OfflinePackStoreImpl(),
      source: _FakeSource(const []),
      client: MockClient((_) async => http.Response('', 200)),
    );
    addTearDown(repo.dispose);
    await expectLater(
      repo.download(const OfflinePackKey('T01', ExamSection.listening)),
      throwsA(isA<OfflinePackException>()),
    );
  });
}
