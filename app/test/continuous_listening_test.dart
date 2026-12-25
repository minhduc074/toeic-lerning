import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/features/practice/continuous_listening.dart';
import 'package:toeic_app/features/practice/media_cache.dart';

QuestionGroup listeningGroup(int no) => QuestionGroup(
  id: 't01-p1-q$no',
  part: 1,
  audioPath: 'audio/t01/p1/q00$no.mp3',
  questions: [
    Question(
      no: no,
      options: const [
        QuestionOption(key: 'A', text: 'A'),
        QuestionOption(key: 'B', text: 'B'),
      ],
      answer: 'A',
    ),
  ],
);

class _FakeEngine implements ContinuousAudioEngine {
  final _index = StreamController<int?>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _completed = StreamController<bool>.broadcast();
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration?>.broadcast();

  final List<String> sources = [];
  Duration initialPosition = Duration.zero;
  bool playing = false;
  bool disposed = false;
  int playCalls = 0;
  int pauseCalls = 0;

  @override
  Stream<int?> get currentIndexStream => _index.stream;

  @override
  Stream<bool> get playingStream => _playing.stream;

  @override
  Stream<bool> get completedStream => _completed.stream;

  @override
  Stream<Duration> get positionStream => _position.stream;

  @override
  Stream<Duration?> get durationStream => _duration.stream;

  @override
  Future<void> setFirstSource(
    String uri, {
    Duration initialPosition = Duration.zero,
  }) async {
    sources.add(uri);
    this.initialPosition = initialPosition;
  }

  @override
  Future<void> appendSource(String uri) async {
    sources.add(uri);
  }

  @override
  Future<void> play() async {
    playCalls++;
    playing = true;
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    playing = false;
    _playing.add(false);
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _index.close();
    await _playing.close();
    await _completed.close();
    await _position.close();
    await _duration.close();
  }

  void emitIndex(int index) => _index.add(index);
  void emitCompleted(bool value) => _completed.add(value);
  void emitPosition(Duration position) => _position.add(position);
  void emitDuration(Duration? duration) => _duration.add(duration);
}

void main() {
  final groups = [listeningGroup(1), listeningGroup(2), listeningGroup(3)];

  Future<PreparedAudio> prepare(
    String path, {
    Set<String> fail = const {},
  }) async {
    if (fail.contains(path)) throw StateError('offline');
    return PreparedAudio('fake://$path', cached: true);
  }

  test('start prepares first clip, appends the rest, and autoplays', () async {
    final engine = _FakeEngine();
    final controller = ContinuousListeningController(
      sessionId: 's1',
      groups: groups,
      prepareAudio: prepare,
      engine: engine,
    );
    addTearDown(controller.dispose);

    await controller.start();
    await pumpEventQueue();

    expect(controller.ready, isTrue);
    expect(controller.playing, isTrue);
    expect(controller.playbackGroupIndex, 0);
    expect(engine.sources, [
      'fake://audio/t01/p1/q001.mp3',
      'fake://audio/t01/p1/q002.mp3',
      'fake://audio/t01/p1/q003.mp3',
    ]);
    expect(engine.playCalls, 1);
  });

  test(
    'index and completion updates emit progress without auto-submit',
    () async {
      final engine = _FakeEngine();
      final events = <(int, Duration, bool)>[];
      final controller = ContinuousListeningController(
        sessionId: 's1',
        groups: groups,
        prepareAudio: prepare,
        engine: engine,
        onProgress: (group, position, completed) =>
            events.add((group, position, completed)),
      );
      addTearDown(controller.dispose);

      await controller.start();
      await pumpEventQueue();

      engine.emitDuration(const Duration(seconds: 10));
      engine.emitPosition(const Duration(seconds: 3));
      engine.emitIndex(1);
      await pumpEventQueue();
      expect(controller.playbackGroupIndex, 1);
      expect(controller.position, Duration.zero);
      expect(events.last.$1, 1);

      engine.emitCompleted(true);
      await pumpEventQueue();
      expect(controller.completed, isTrue);
      expect(controller.playing, isFalse);
      expect(events.last.$3, isTrue);
    },
  );

  test('toggle pauses and resumes; completed blocks replay', () async {
    final engine = _FakeEngine();
    final controller = ContinuousListeningController(
      sessionId: 's1',
      groups: groups,
      prepareAudio: prepare,
      engine: engine,
    );
    addTearDown(controller.dispose);
    await controller.start();
    await pumpEventQueue();
    expect(controller.playing, isTrue);

    await controller.toggle();
    await pumpEventQueue();
    expect(controller.playing, isFalse);
    expect(engine.pauseCalls, 1);

    await controller.toggle();
    await pumpEventQueue();
    expect(controller.playing, isTrue);

    engine.emitCompleted(true);
    await pumpEventQueue();
    final plays = engine.playCalls;
    await controller.toggle();
    await pumpEventQueue();
    expect(engine.playCalls, plays);
  });

  test('append failure pauses and retry resumes remaining sources', () async {
    final engine = _FakeEngine();
    final failed = {'audio/t01/p1/q003.mp3'};
    final controller = ContinuousListeningController(
      sessionId: 's1',
      groups: groups,
      prepareAudio: (path) => prepare(path, fail: failed),
      engine: engine,
    );
    addTearDown(controller.dispose);

    await controller.start();
    await pumpEventQueue();
    expect(controller.hasError, isTrue);
    expect(controller.playing, isFalse);
    expect(engine.pauseCalls, 1);
    expect(engine.sources.length, 2);

    failed.clear();
    await controller.retry();
    await pumpEventQueue();
    expect(controller.hasError, isFalse);
    expect(controller.playing, isTrue);
    expect(engine.sources.length, 3);
  });

  test('resume starts at saved group/position and can stay paused', () async {
    final engine = _FakeEngine();
    final controller = ContinuousListeningController(
      sessionId: 's1',
      groups: groups,
      prepareAudio: prepare,
      engine: engine,
      startGroupIndex: 1,
      initialPosition: const Duration(seconds: 7),
      autoPlay: false,
    );
    addTearDown(controller.dispose);

    await controller.start();
    await pumpEventQueue();
    expect(controller.playbackGroupIndex, 1);
    expect(controller.position, const Duration(seconds: 7));
    expect(engine.initialPosition, const Duration(seconds: 7));
    expect(controller.playing, isFalse);
    expect(engine.sources, [
      'fake://audio/t01/p1/q002.mp3',
      'fake://audio/t01/p1/q003.mp3',
    ]);
  });

  test('completed resume needs no audio startup', () async {
    final engine = _FakeEngine();
    final controller = ContinuousListeningController(
      sessionId: 's1',
      groups: groups,
      prepareAudio: prepare,
      engine: engine,
      initiallyCompleted: true,
    );
    addTearDown(controller.dispose);

    await controller.start();
    await pumpEventQueue();
    expect(controller.ready, isTrue);
    expect(controller.completed, isTrue);
    expect(engine.sources, isEmpty);
  });
}
