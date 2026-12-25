import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/models/exam.dart';
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/practice/audio_player_widget.dart';
import 'package:toeic_app/features/practice/continuous_listening.dart';
import 'package:toeic_app/features/practice/continuous_listening_bar.dart';
import 'package:toeic_app/features/practice/group_view.dart';
import 'package:toeic_app/features/practice/media_cache.dart';
import 'package:toeic_app/features/practice/practice_screen.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

List<QuestionOption> opts() => const [
  QuestionOption(key: 'A', text: 'one'),
  QuestionOption(key: 'B', text: 'two'),
  QuestionOption(key: 'C', text: 'three'),
  QuestionOption(key: 'D', text: 'four'),
];

QuestionGroup p1(int no) => QuestionGroup(
  id: 't01-p1-q$no',
  part: 1,
  audioPath: 'audio/t01/p1/q00$no.mp3',
  questions: [Question(no: no, options: opts(), answer: 'A')],
);

class _FakeCache extends PracticeMediaCache {
  _FakeCache() : super(resolveUrl: (_) async => 'https://media.test/audio');

  @override
  Future<PreparedAudio> prepareAudio(
    String storagePath, {
    int priority = 0,
  }) async => PreparedAudio('fake://$storagePath', cached: true);
}

class _FakeEngine implements ContinuousAudioEngine {
  final _index = StreamController<int?>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _completed = StreamController<bool>.broadcast();
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration?>.broadcast();

  bool playing = false;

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
  }) async {}

  @override
  Future<void> appendSource(String uri) async {}

  @override
  Future<void> play() async {
    playing = true;
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
    playing = false;
    _playing.add(false);
  }

  @override
  Future<void> dispose() async {
    await _index.close();
    await _playing.close();
    await _completed.close();
    await _position.close();
    await _duration.close();
  }

  void emitIndex(int index) => _index.add(index);
  void emitCompleted(bool value) => _completed.add(value);
}

class _FakeSession extends SessionController {
  _FakeSession(this.initial);

  final PracticeState initial;

  @override
  PracticeState? build() => initial;

  @override
  void goTo(int index) {
    final s = state;
    if (s == null || index < 0 || index >= s.groups.length) return;
    state = s.copyWith(groupIndex: index);
  }

  @override
  void setListeningAudioProgress({
    required int groupIndex,
    required int positionMs,
    required bool completed,
  }) {
    final s = state;
    if (s == null) return;
    state = s.copyWith(
      audioGroupIndex: groupIndex,
      audioPositionMs: positionMs,
      audioCompleted: completed,
    );
  }
}

PracticeState listeningState(List<QuestionGroup> groups) => PracticeState(
  phase: PracticePhase.ready,
  part: 1,
  mode: SessionMode.test,
  source: SessionSource.exam,
  count: groups.length,
  groups: groups,
  startedAt: DateTime(2026),
  section: ExamSection.listening,
  testId: 'T01',
);

Future<({ProviderContainer container, _FakeEngine engine})> pumpExam(
  WidgetTester t,
  PracticeState state,
) async {
  t.view.physicalSize = const Size(390, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);

  final engine = _FakeEngine();
  final container = ProviderContainer(
    overrides: [
      sessionControllerProvider.overrideWith(() => _FakeSession(state)),
      webLayoutProvider.overrideWithValue(false),
      practiceMediaCacheProvider.overrideWith((ref) => _FakeCache()),
      continuousAudioEngineProvider.overrideWithValue(() => engine),
    ],
  );
  addTearDown(container.dispose);

  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.learnerLight(),
        home: const PracticeScreen(part: 1),
      ),
    ),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 100));
  return (container: container, engine: engine);
}

void main() {
  testWidgets('listening exam uses global continuous bar and follows audio', (
    t,
  ) async {
    final groups = [p1(1), p1(2)];
    final (:container, :engine) = await pumpExam(t, listeningState(groups));

    expect(find.byType(ContinuousListeningBar), findsOneWidget);
    expect(find.byType(AudioPlayerWidget), findsNothing);
    expect(find.byTooltip('Bảng câu hỏi'), findsOneWidget);
    expect(find.text('Trước'), findsOneWidget);
    expect(find.textContaining('Đang phát · Câu 1'), findsOneWidget);

    engine.emitIndex(1);
    await t.pumpAndSettle();
    expect(container.read(sessionControllerProvider)!.groupIndex, 1);
    expect(find.text('T01 · Part 1 · Câu 2/2'), findsOneWidget);

    await t.tap(find.text('Trước'));
    await t.pumpAndSettle();
    expect(container.read(sessionControllerProvider)!.groupIndex, 0);
    expect(find.text('Đang xem câu khác · Về câu đang phát'), findsOneWidget);

    await t.tap(find.text('Đang xem câu khác · Về câu đang phát'));
    await t.pumpAndSettle();
    expect(container.read(sessionControllerProvider)!.groupIndex, 1);

    engine.emitCompleted(true);
    await t.pumpAndSettle();
    expect(find.text('Đã nghe hết — kiểm tra rồi nộp bài'), findsOneWidget);
    expect(
      container.read(sessionControllerProvider)!.phase,
      PracticePhase.ready,
    );
  });

  testWidgets(
    'continuous listening allows forward navigation without warning',
    (t) async {
      final groups = [p1(1), p1(2)];
      final (:container, engine: _) = await pumpExam(t, listeningState(groups));

      await t.tap(find.text('Tiếp theo'));
      await t.pumpAndSettle();
      expect(find.text('Qua câu tiếp?'), findsNothing);
      expect(container.read(sessionControllerProvider)!.groupIndex, 1);
    },
  );
}
