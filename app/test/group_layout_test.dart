import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:toeic_app/core/models/practice_session.dart';
import 'package:toeic_app/core/models/question_group.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/features/practice/audio_media_store.dart';
import 'package:toeic_app/features/practice/group_view.dart';
import 'package:toeic_app/features/practice/landscape_mode.dart';
import 'package:toeic_app/features/practice/media_cache.dart';
import 'package:toeic_app/features/practice/session_controller.dart';

List<QuestionOption> opts(List<String> t) => [
  for (final (i, s) in t.indexed) QuestionOption(key: 'ABCD'[i], text: s),
];

QuestionGroup listeningGroup(int part) => QuestionGroup(
  id: 't01-p$part-q032-033',
  part: part,
  audioPath: 'audio/t01/p$part/q032-033.mp3',
  imagePaths: const ['images/t01/p3/q033-graphic-v1.png'],
  questions: [
    Question(
      no: 32,
      prompt: 'What are the speakers discussing?',
      options: opts(['A thing', 'A place', 'A time', 'A person']),
      answer: 'A',
    ),
    Question(
      no: 33,
      prompt: 'Look at the graphic. Where is the meeting?',
      options: opts(['Room 1', 'Room 2', 'Room 3', 'Room 4']),
      answer: 'B',
    ),
  ],
);

QuestionGroup p7Group({List<String> images = const []}) => QuestionGroup(
  id: 't01-p7-q147-148',
  part: 7,
  imagePaths: images,
  passages: const [
    Passage(
      type: 'email',
      title: 'To: staff',
      body: 'The office will close early on Friday.',
    ),
  ],
  questions: [
    Question(
      no: 147,
      prompt: 'What is the purpose of the email?',
      options: opts(['To announce', 'To apply', 'To order', 'To cancel']),
      answer: 'A',
    ),
  ],
);

QuestionGroup p1Group() => QuestionGroup(
  id: 't01-p1-q001',
  part: 1,
  audioPath: 'audio/t01/p1/q001.mp3',
  imagePaths: const ['images/t01/p1/q001.jpg'],
  questions: [
    Question(no: 1, options: opts(['A', 'B', 'C', 'D']), answer: 'A'),
  ],
);

QuestionGroup p2LeakyGroup() => QuestionGroup(
  id: 'b2t07-p2-q022',
  part: 2,
  audioPath: 'audio/b2t07/p2/q022.mp3',
  questions: [
    Question(
      no: 22,
      prompt: 'Aren’t suitcases supposed to be stored overhead?',
      options: opts([
        'Under the seats',
        'My luggage',
        'Still open',
      ]).take(3).toList(),
      answer: 'A',
    ),
  ],
);

class _Fake extends SessionController {
  _Fake(this.initial);
  final PracticeState initial;
  @override
  PracticeState? build() => initial;
}

PracticeState stateFor(QuestionGroup g) => PracticeState(
  phase: PracticePhase.ready,
  part: g.part,
  mode: SessionMode.practice,
  source: SessionSource.fresh,
  count: 1,
  groups: [g],
  startedAt: DateTime(2026),
);

Widget app(
  QuestionGroup g, {
  required bool web,
  bool landscape = false,
  PracticeMediaCache? mediaCache,
}) => ProviderScope(
  overrides: [
    sessionControllerProvider.overrideWith(() => _Fake(stateFor(g))),
    webLayoutProvider.overrideWithValue(web),
    if (landscape)
      landscapeModeProvider.overrideWith(
        () => LandscapeModeController(initial: true),
      ),
    practiceMediaCacheProvider.overrideWith(
      (ref) =>
          mediaCache ??
          PracticeMediaCache(
            resolveUrl: (_) async => throw StateError('offline'),
          ),
    ),
  ],
  child: MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: GroupView(group: g)),
  ),
);

Widget questionTileApp(QuestionGroup g, {bool review = false}) => ProviderScope(
  overrides: [sessionControllerProvider.overrideWith(() => _Fake(stateFor(g)))],
  child: MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: QuestionTile(group: g, question: g.questions.first, review: review),
    ),
  ),
);

Future<void> pumpAt(
  WidgetTester t,
  QuestionGroup g,
  Size size, {
  required bool web,
  bool landscape = false,
  PracticeMediaCache? mediaCache,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    app(g, web: web, landscape: landscape, mediaCache: mediaCache),
  );
  await t.pumpAndSettle();
}

class _MemoryAudioStore implements AudioMediaStore {
  final entries = <String, String>{};
  final bytes = <String, Uint8List>{};

  @override
  Future<String?> get(String key) async => entries[key];

  @override
  Future<String> put(String key, Uint8List data, String contentType) async =>
      entries[key] = 'memory:$key';

  @override
  Future<Uint8List?> getBytes(String key) async => bytes[key];

  @override
  Future<void> putBytes(String key, Uint8List data) async => bytes[key] = data;
}

class _PngClient extends http.BaseClient {
  _PngClient(this.bytes);

  final Uint8List bytes;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(Stream.value(bytes), 200, request: request);
}

Future<Uint8List> _makePng(WidgetTester t, int width, int height) async {
  final bytes = await t.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final image = await recorder.endRecording().toImage(width, height);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

void main() {
  testWidgets('P3/P4 on wide web: graphic beside questions like P7', (t) async {
    for (final part in [3, 4]) {
      await pumpAt(t, listeningGroup(part), const Size(1000, 700), web: true);
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(find.byType(GroupImage), findsOneWidget);
      final imageX = t.getCenter(find.byType(GroupImage)).dx;
      final questionX = t
          .getCenter(find.text('What are the speakers discussing?'))
          .dx;
      expect(imageX, lessThan(questionX));
    }
  });

  testWidgets('P3 on wide non-web keeps image on top', (t) async {
    await pumpAt(t, listeningGroup(3), const Size(1000, 700), web: false);
    expect(find.byType(VerticalDivider), findsNothing);
    final imageY = t.getCenter(find.byType(GroupImage)).dy;
    final questionY = t
        .getCenter(find.text('What are the speakers discussing?'))
        .dy;
    expect(imageY, lessThan(questionY));
  });

  testWidgets('P3 on narrow web keeps image on top', (t) async {
    await pumpAt(t, listeningGroup(3), const Size(400, 800), web: true);
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('P3/P4 mobile portrait uses material and question tabs', (
    t,
  ) async {
    for (final part in [3, 4]) {
      await pumpAt(t, listeningGroup(part), const Size(400, 800), web: false);
      expect(find.byType(TabBar), findsOneWidget);
      expect(find.text('Tư liệu'), findsOneWidget);
      expect(find.text('Câu hỏi (0/2)'), findsOneWidget);
      expect(find.byType(VerticalDivider), findsNothing);
    }
  });

  testWidgets('P3/P4 wide web split keeps both panes without tabs', (t) async {
    for (final part in [3, 4]) {
      await pumpAt(t, listeningGroup(part), const Size(1000, 700), web: true);
      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(VerticalDivider), findsOneWidget);
    }
  });

  testWidgets('P1 on wide web splits image beside questions', (t) async {
    await pumpAt(t, p1Group(), const Size(1000, 700), web: true);
    expect(find.byType(VerticalDivider), findsOneWidget);
  });

  testWidgets('P2 prompt stays hidden before answering even if data leaks it', (
    t,
  ) async {
    final g = p2LeakyGroup();
    await t.pumpWidget(questionTileApp(g));
    await t.pumpAndSettle();
    expect(
      find.text('Aren’t suitcases supposed to be stored overhead?'),
      findsNothing,
    );
    expect(find.text('Nghe và chọn đáp án đúng'), findsOneWidget);
  });

  testWidgets('P2 prompt is visible again in review', (t) async {
    final g = p2LeakyGroup();
    await t.pumpWidget(questionTileApp(g, review: true));
    await t.pumpAndSettle();
    expect(
      find.text('Aren’t suitcases supposed to be stored overhead?'),
      findsOneWidget,
    );
  });

  testWidgets('P7 on wide screen still splits passage and questions', (
    t,
  ) async {
    await pumpAt(t, p7Group(), const Size(1000, 700), web: true);
    expect(find.byType(VerticalDivider), findsOneWidget);
    final passageX = t
        .getCenter(find.text('The office will close early on Friday.'))
        .dx;
    final questionX = t
        .getCenter(find.text('What is the purpose of the email?'))
        .dx;
    expect(passageX, lessThan(questionX));
  });

  testWidgets('P3/P4 phone landscape mode splits graphic beside questions', (
    t,
  ) async {
    for (final part in [3, 4]) {
      await pumpAt(
        t,
        listeningGroup(part),
        const Size(800, 400),
        web: false,
        landscape: true,
      );
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(find.byType(GroupImage), findsOneWidget);
      final imageX = t.getCenter(find.byType(GroupImage)).dx;
      final questionX = t
          .getCenter(find.text('What are the speakers discussing?'))
          .dx;
      expect(imageX, lessThan(questionX));
    }
  });

  testWidgets('P3 phone landscape without landscape mode keeps image on top', (
    t,
  ) async {
    await pumpAt(t, listeningGroup(3), const Size(800, 400), web: false);
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('P3 landscape mode in portrait keeps image on top', (t) async {
    await pumpAt(
      t,
      listeningGroup(3),
      const Size(400, 800),
      web: false,
      landscape: true,
    );
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('P1 landscape mode keeps image on top', (t) async {
    await pumpAt(
      t,
      p1Group(),
      const Size(800, 400),
      web: false,
      landscape: true,
    );
    expect(find.byType(VerticalDivider), findsNothing);
  });

  testWidgets('P7 landscape mode on phone splits passages and questions', (
    t,
  ) async {
    await pumpAt(
      t,
      p7Group(),
      const Size(700, 360),
      web: false,
      landscape: true,
    );
    expect(find.byType(VerticalDivider), findsOneWidget);
    final passageX = t
        .getCenter(find.text('The office will close early on Friday.'))
        .dx;
    final questionX = t
        .getCenter(find.text('What is the purpose of the email?'))
        .dx;
    expect(passageX, lessThan(questionX));
  });

  testWidgets('P7 multi-image landscape mode splits instead of tabs', (
    t,
  ) async {
    await pumpAt(
      t,
      p7Group(images: const ['images/t01/p7/a.png', 'images/t01/p7/b.png']),
      const Size(700, 360),
      web: false,
      landscape: true,
    );
    expect(find.byType(VerticalDivider), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
  });

  testWidgets('P7 phone landscape without landscape mode keeps tabs', (
    t,
  ) async {
    await pumpAt(t, p7Group(), const Size(700, 360), web: false);
    expect(find.byType(VerticalDivider), findsNothing);
    expect(find.byType(TabBar), findsOneWidget);
  });

  testWidgets('P7 multi-image landscape scrolls back up from the last image', (
    t,
  ) async {
    final png = await _makePng(t, 400, 240);
    final cache = PracticeMediaCache(
      resolveUrl: (path) async => 'https://media.test/$path',
      client: _PngClient(png),
      audioStore: _MemoryAudioStore(),
    );
    addTearDown(cache.dispose);
    await pumpAt(
      t,
      p7Group(images: const ['images/t01/p7/a.png', 'images/t01/p7/b.png']),
      const Size(700, 360),
      web: false,
      landscape: true,
      mediaCache: cache,
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pumpAndSettle();
    expect(find.byType(GroupImage), findsNWidgets(2));

    final position = t
        .state<ScrollableState>(
          find
              .ancestor(
                of: find.byType(GroupImage).first,
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    expect(position.maxScrollExtent, greaterThan(0));

    await t.drag(find.byType(GroupImage).first, const Offset(0, -150));
    await t.pumpAndSettle();
    expect(position.pixels, greaterThan(0));

    await t.drag(find.byType(GroupImage).last, const Offset(0, 150));
    await t.pumpAndSettle();
    expect(position.pixels, 0);
  });
}
