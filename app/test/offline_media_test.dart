import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/offline/offline_pack.dart';
import 'package:toeic_app/core/offline/offline_pack_repository.dart';
import 'package:toeic_app/core/offline/offline_pack_store_stub.dart';
import 'package:toeic_app/features/practice/audio_media_store.dart';
import 'package:toeic_app/features/practice/media_cache.dart';

class _MemoryAudioStore implements AudioMediaStore {
  final entries = <String, String>{};
  final bytes = <String, Uint8List>{};

  @override
  Future<String?> get(String key) async => entries[key];

  @override
  Future<String> put(String key, Uint8List data, String contentType) async =>
      entries[key] = 'memory-store:$key';

  @override
  Future<Uint8List?> getBytes(String key) async => bytes[key];

  @override
  Future<void> putBytes(String key, Uint8List data) async => bytes[key] = data;
}

class _FailingClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    throw StateError('network unavailable');
  }
}

Future<OfflinePackRepository> _offlineWithMedia() async {
  final store = OfflinePackStoreImpl();
  final writer = await store.beginWrite(
    const OfflinePackKey('T01', ExamSection.listening),
  );
  await writer.addMedia(
    'audio/t01/p3/q032-034.mp3',
    Uint8List.fromList([1, 2, 3, 4]),
  );
  await writer.addMedia(
    'images/t01/p3/q033-graphic-v1.png',
    Uint8List.fromList([9, 8, 7]),
  );
  await writer.commit(
    OfflinePackData(
      meta: OfflinePackMeta(
        testId: 'T01',
        section: ExamSection.listening,
        contentVersion: 1,
        downloadedAt: DateTime.utc(2026, 12, 22),
        sizeBytes: 7,
        groupCount: 1,
        questionCount: 3,
      ),
      groups: const [],
      media: writer.media,
    ),
  );
  final repo = OfflinePackRepository(store: store);
  await repo.init();
  return repo;
}

void main() {
  test('media cache serves downloaded audio and images without network', () async {
    final offline = await _offlineWithMedia();
    var resolveCalls = 0;
    final cache = PracticeMediaCache(
      resolveUrl: (path) async {
        resolveCalls++;
        return 'https://example.test/$path';
      },
      client: _FailingClient(),
      audioStore: _MemoryAudioStore(),
      offline: offline,
    );
    addTearDown(cache.dispose);

    final audio = await cache.prepareAudio('audio/t01/p3/q032-034.mp3');
    expect(audio.uri, 'memory:audio/t01/p3/q032-034.mp3');
    expect(audio.cached, isTrue);

    final image = await cache.prepareImage(
      'images/t01/p3/q033-graphic-v1.png',
    );
    expect(image.bytes, Uint8List.fromList([9, 8, 7]));
    expect(resolveCalls, 0);

    final missing = await cache.prepareAudio('audio/t01/p3/missing.mp3');
    expect(missing.cached, isFalse);
    expect(resolveCalls, 1);

    cache.clearMemory();
    final again = await cache.prepareAudio('audio/t01/p3/q032-034.mp3');
    expect(again.uri, 'memory:audio/t01/p3/q032-034.mp3');
  });
}
