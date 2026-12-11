import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/features/practice/audio_media_store.dart';
import 'package:toeic_app/features/practice/media_cache.dart';

class _MemoryAudioStore implements AudioMediaStore {
  final entries = <String, String>{};
  final bytes = <String, Uint8List>{};

  @override
  Future<String?> get(String key) async => entries[key];

  @override
  Future<String> put(String key, Uint8List bytes, String contentType) async {
    return entries[key] = 'memory:$key';
  }

  @override
  Future<Uint8List?> getBytes(String key) async => bytes[key];

  @override
  Future<void> putBytes(String key, Uint8List data) async => bytes[key] = data;
}

class _Client extends http.BaseClient {
  _Client({this.statusCode = 200});

  final int statusCode;
  final requestedUrls = <String>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requestedUrls.add(request.url.toString());
    return http.StreamedResponse(
      Stream.value(const [1, 2, 3]),
      statusCode,
      request: request,
    );
  }
}

QuestionGroup _group(String id) => QuestionGroup(
  id: id,
  part: 1,
  audioPath: 'audio/$id.mp3',
  imagePaths: ['images/$id.jpg'],
  questions: const [Question(no: 1, answer: 'A')],
);

void main() {
  test('preloads current group before upcoming and previous groups', () async {
    final client = _Client();
    final resolutionOrder = <String>[];
    final cache = PracticeMediaCache(
      resolveUrl: (path) async {
        resolutionOrder.add(path);
        return 'https://media.test/$path';
      },
      client: client,
      audioStore: _MemoryAudioStore(),
      maxConcurrent: 1,
    );

    cache.preloadGroups([
      _group('g0'),
      _group('g1'),
      _group('g2'),
    ], currentIndex: 1);

    // Awaiting the lowest-priority job (using its existing priority so the
    // await itself cannot reorder the queue) proves every earlier job ran in
    // priority order with maxConcurrent=1.
    await cache.prepareImage('images/g0.jpg', priority: 20001);

    expect(resolutionOrder, [
      'audio/g1.mp3',
      'images/g1.jpg',
      'audio/g2.mp3',
      'images/g2.jpg',
      'audio/g0.mp3',
      'images/g0.jpg',
    ]);
    cache.dispose();
  });

  test('audio byte failure falls back to the remote playable URL', () async {
    final client = _Client(statusCode: 500);
    final cache = PracticeMediaCache(
      resolveUrl: (path) async => 'https://media.test/$path',
      client: client,
      audioStore: _MemoryAudioStore(),
    );

    final prepared = await cache.prepareAudio('audio/broken.mp3');

    expect(prepared.cached, isFalse);
    expect(prepared.uri, 'https://media.test/audio/broken.mp3');
    cache.dispose();
  });

  test(
    'image bytes persist in the store and skip the network next time',
    () async {
      final store = _MemoryAudioStore();
      final first = _Client();
      final cold = PracticeMediaCache(
        resolveUrl: (path) async => 'https://media.test/$path',
        client: first,
        audioStore: store,
      );
      await cold.prepareImage('images/x.jpg');
      expect(first.requestedUrls, hasLength(1));
      cold.dispose();

      final second = _Client();
      final warm = PracticeMediaCache(
        resolveUrl: (path) async => 'https://media.test/$path',
        client: second,
        audioStore: store,
      );
      final image = await warm.prepareImage('images/x.jpg');
      expect(second.requestedUrls, isEmpty);
      expect(image.bytes, orderedEquals([1, 2, 3]));
      warm.dispose();
    },
  );

  test('successful audio download returns a platform cache URI', () async {
    final cache = PracticeMediaCache(
      resolveUrl: (path) async => 'https://media.test/$path',
      client: _Client(),
      audioStore: _MemoryAudioStore(),
    );

    final prepared = await cache.prepareAudio('audio/ok.mp3');

    expect(prepared.cached, isTrue);
    expect(prepared.uri, startsWith('memory:'));
    cache.dispose();
  });
}
