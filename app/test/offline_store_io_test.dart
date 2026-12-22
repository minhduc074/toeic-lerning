import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/offline/offline_pack.dart';
import 'package:toeic_app/core/offline/offline_pack_store_io.dart';

OfflinePackData _pack(List<OfflineMediaRef> media, {int version = 1}) =>
    OfflinePackData(
      meta: OfflinePackMeta(
        testId: 'T01',
        section: ExamSection.listening,
        contentVersion: version,
        downloadedAt: DateTime.utc(2026, 12, 22),
        sizeBytes: media.fold(0, (sum, ref) => sum + ref.size),
        groupCount: 0,
        questionCount: 0,
      ),
      groups: const [],
      media: media,
    );

void main() {
  late Directory temp;
  late OfflinePackStoreImpl store;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('toeic_offline_test_');
    store = OfflinePackStoreImpl(root: temp);
    await store.init();
  });

  tearDown(() {
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  test('writes media and manifest atomically, reloads from disk', () async {
    final writer = await store.beginWrite(
      const OfflinePackKey('T01', ExamSection.listening),
    );
    await writer.addMedia(
      'audio/t01/p3/q032-034.mp3',
      Uint8List.fromList([1, 2, 3, 4]),
    );
    await writer.addMedia(
      'images/t01/p3/q033-graphic-v1.png',
      Uint8List.fromList([9, 8]),
    );
    final pack = _pack(writer.media);
    await writer.commit(pack);

    expect(await store.readMediaBytes('audio/t01/p3/q032-034.mp3'),
        Uint8List.fromList([1, 2, 3, 4]));
    expect(await store.readMediaBytes('images/t01/p3/q033-graphic-v1.png'),
        Uint8List.fromList([9, 8]));
    expect(
      await store.mediaUri('audio/t01/p3/q032-034.mp3'),
      startsWith('file://'),
    );
    expect(await store.totalBytes(), 6);

    final reloaded = OfflinePackStoreImpl(root: temp);
    final packs = await reloaded.init();
    expect(packs, hasLength(1));
    expect(packs.single.meta.testId, 'T01');
    expect(
      await reloaded.readMediaBytes('audio/t01/p3/q032-034.mp3'),
      Uint8List.fromList([1, 2, 3, 4]),
    );
  });

  test('replaces an existing pack and deletes it', () async {
    final first = await store.beginWrite(
      const OfflinePackKey('T01', ExamSection.listening),
    );
    await first.addMedia('audio/a.mp3', Uint8List.fromList([1]));
    await first.commit(_pack(first.media, version: 1));

    final second = await store.beginWrite(
      const OfflinePackKey('T01', ExamSection.listening),
    );
    await second.addMedia('audio/b.mp3', Uint8List.fromList([2, 3]));
    await second.commit(_pack(second.media, version: 2));

    expect(await store.readMediaBytes('audio/a.mp3'), isNull);
    expect(
      await store.readMediaBytes('audio/b.mp3'),
      Uint8List.fromList([2, 3]),
    );
    expect((await store.init()).single.meta.contentVersion, 2);

    await store.deletePack(
      const OfflinePackKey('T01', ExamSection.listening),
    );
    expect(await store.init(), isEmpty);
    expect(
      temp.listSync().whereType<Directory>(),
      isEmpty,
    );
  });

  test('aborted writes leave no files and cleanup removes temp dirs', () async {
    final writer = await store.beginWrite(
      const OfflinePackKey('T02', ExamSection.reading),
    );
    await writer.addMedia('images/x.png', Uint8List.fromList([1]));
    await writer.abort();
    expect(await store.init(), isEmpty);
    expect(temp.listSync(), isEmpty);

    Directory('${temp.path}/.tmp_leftover').createSync();
    expect(await store.init(), isEmpty);
    expect(Directory('${temp.path}/.tmp_leftover').existsSync(), isFalse);
  });
}
