import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/app_user.dart';
import '../../core/models/question_group.dart';
import '../../core/models/study_group.dart';
import '../../core/theme/app_theme.dart';
import 'audio_player_widget.dart';
import 'landscape_mode.dart';
import 'media_cache.dart';
import 'passage_widgets.dart';
import 'session_controller.dart';

/// Web builds use the split layout on wide screens for P3/P4 graphics.
/// Overridable in widget tests.
final webLayoutProvider = Provider<bool>((_) => kIsWeb);

/// Renders one question group for practice, test or review.
/// Layout depends on the part (DESIGN §8.3).
class GroupView extends ConsumerStatefulWidget {
  const GroupView({
    super.key,
    required this.group,
    this.review = false,
    this.onAudioCompleted,
    this.audioLeading,
    this.audioTrailing,
  });

  final QuestionGroup group;

  /// Post-session review: everything revealed, no answering.
  final bool review;
  final VoidCallback? onAudioCompleted;

  /// Optional controls flanking the compact audio bar (previous / next).
  final Widget? audioLeading;
  final Widget? audioTrailing;

  @override
  ConsumerState<GroupView> createState() => _GroupViewState();
}

class _GroupViewState extends ConsumerState<GroupView> {
  late final _keys = {
    for (final q in widget.group.questions) q.no: GlobalKey(),
  };

  /// P6: tapping a blank brings its question into view.
  void _scrollTo(int qno) {
    final ctx = _keys[qno]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 250),
        alignment: 0.1,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final review = widget.review;
    final s = ref.watch(sessionControllerProvider)!;
    final isWeb = ref.watch(webLayoutProvider);
    final landscapeMode = ref.watch(landscapeModeProvider);
    final revealAll = review || (!s.isTest && s.groupAnswered(group));

    final questions = [
      for (final q in group.questions) ...[
        KeyedSubtree(
          key: _keys[q.no],
          child: QuestionTile(group: group, question: q, review: review),
        ),
        const SizedBox(height: 6),
      ],
      if (revealAll && (group.transcript?.isNotEmpty ?? false))
        _Transcript(text: group.transcript!, textVi: group.transcriptVi),
    ];
    final images = [
      for (final p in group.imagePaths)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: GroupImage(path: p),
        ),
    ];

    if (group.hasAudio && s.groupAudioRole != AudioRole.speaker) {
      // Listening: compact player row pinned on top (with optional prev/next
      // flanking it), content scrolls underneath.
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 1),
            child: _Constrained(
              child: Row(
                children: [
                  if (widget.audioLeading != null) ...[
                    widget.audioLeading!,
                    const SizedBox(width: 3),
                  ],
                  Expanded(
                    child: _AudioLoader(
                      key: ValueKey('${group.id}-${review ? 'r' : 'p'}'),
                      storagePath: group.audioPath!,
                      limitOnePlay:
                          s.isTest &&
                          !review &&
                          s.groupAudioRole != AudioRole.host,
                      autoPlay: !review,
                      onCompleted: widget.onAudioCompleted,
                    ),
                  ),
                  if (widget.audioTrailing != null) ...[
                    const SizedBox(width: 3),
                    widget.audioTrailing!,
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: _ListeningContent(
              group: group,
              images: images,
              questions: questions,
              isWeb: isWeb,
              landscapeMode: landscapeMode,
            ),
          ),
        ],
      );
    }

    if (group.hasAudio && s.groupAudioRole == AudioRole.speaker) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 1),
            child: Card(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: const ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                contentPadding: EdgeInsets.symmetric(horizontal: 12),
                leading: Icon(Icons.volume_up_outlined),
                title: Text('Nghe loa trưởng nhóm'),
                subtitle: Text(
                  'Bạn tự chọn câu; audio không phát trên máy này.',
                ),
              ),
            ),
          ),
          Expanded(
            child: _ListeningContent(
              group: group,
              images: images,
              questions: questions,
              isWeb: isWeb,
              landscapeMode: landscapeMode,
            ),
          ),
        ],
      );
    }

    final qnos = [for (final q in group.questions) q.no];
    // P7 passages ship scan crops of the printed page; when those images are
    // present the text rendering duplicates the same content, so show images
    // only. The text stays in Firestore for explanations and search.
    final hideTextPassages = group.part == 7 && group.imagePaths.isNotEmpty;
    final passages = [
      if (!hideTextPassages)
        for (final p in group.passages)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: group.part == 6
                ? PassageCard(
                    passage: p,
                    qnos: qnos,
                    blank: (qno) => BlankChip(
                      group: group,
                      qno: qno,
                      review: review,
                      onTap: () => _scrollTo(qno),
                    ),
                  )
                : PassageCard(passage: p),
          ),
    ];
    final left = [...images, ...passages];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (left.isEmpty) {
          return _Constrained(
            child: ListView(
              padding: const EdgeInsets.all(6),
              children: questions,
            ),
          );
        }
        // Desktop / tablet landscape, or phone landscape mode: passage and
        // questions scroll independently.
        final landscapeSplit =
            landscapeMode &&
            group.part == 7 &&
            constraints.maxWidth > constraints.maxHeight;
        if (constraints.maxWidth >= _splitBreakpoint || landscapeSplit) {
          return _SplitView(left: left, right: questions);
        }
        // Mobile with scan images: images stay put, questions scroll beneath.
        // Several P7 scans would each get a sliver of the screen, so they go to the tabs.
        if (group.imagePaths.isNotEmpty &&
            !(group.part == 7 && group.imagePaths.length > 1)) {
          return _ImageOnTop(
            imagePaths: group.imagePaths,
            questions: questions,
          );
        }
        // Mobile P7 without images: "Đoạn văn | Câu hỏi" tabs (long text).
        if (group.part == 7) {
          final answered = group.questions
              .where((q) => s.answerOf(group.id, q.no) != null)
              .length;
          return DefaultTabController(
            length: 2,
            child: Column(
              children: [
                TabBar(
                  tabs: [
                    Tab(
                      text: group.passages.length > 1
                          ? 'Đoạn văn (${group.passages.length})'
                          : 'Đoạn văn',
                    ),
                    Tab(text: 'Câu hỏi ($answered/${group.questions.length})'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      ListView(
                        padding: const EdgeInsets.all(6),
                        children: left,
                      ),
                      ListView(
                        padding: const EdgeInsets.all(6),
                        children: questions,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(6),
          children: [...left, ...questions],
        );
      },
    );
  }
}

/// Inline blank (P5 sentence, P6 passage): number until answered, then the
/// chosen text; once revealed, the correct text (+ the wrong pick struck out).
class BlankChip extends ConsumerWidget {
  const BlankChip({
    super.key,
    required this.group,
    required this.qno,
    this.review = false,
    this.onTap,
  });

  final QuestionGroup group;
  final int qno;
  final bool review;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider)!;
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final q = group.questions.where((q) => q.no == qno).firstOrNull;
    final chosen = s.answerOf(group.id, qno);
    final revealed = review || (!s.isTest && chosen != null);
    String? textOf(String? key) =>
        q?.options.where((o) => o.key == key).firstOrNull?.text;

    final Color color;
    final List<InlineSpan> spans;
    if (q != null && revealed) {
      final ok = chosen == q.answer;
      color = ok ? tokens.correct : tokens.wrong;
      spans = [
        if (!ok && chosen != null)
          TextSpan(
            text: '${textOf(chosen) ?? chosen} ',
            style: const TextStyle(decoration: TextDecoration.lineThrough),
          ),
        TextSpan(
          text: textOf(q.answer) ?? q.answer,
          style: TextStyle(color: tokens.correct, fontWeight: FontWeight.w600),
        ),
      ];
    } else if (chosen != null) {
      color = scheme.primary;
      spans = [
        TextSpan(
          text: textOf(chosen) ?? chosen,
          style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600),
        ),
      ];
    } else {
      color = scheme.outline;
      spans = [
        TextSpan(
          text: '      ',
          style: TextStyle(color: scheme.outline),
        ),
      ];
    }

    return Semantics(
      button: onTap != null,
      label: 'Chỗ trống câu $qno',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            border: Border(bottom: BorderSide(color: color, width: 2)),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text.rich(
            TextSpan(
              children: [
                if (group.part == 6)
                  TextSpan(
                    text: '$qno ',
                    style: TextStyle(
                      fontSize: 11,
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ...spans,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Breakpoint for the two-pane (passage/graphic | questions) layout.
const _splitBreakpoint = 840.0;

/// Content under the pinned audio player. On the web (wide), or in landscape
/// mode on a landscape viewport, P3/P4 graphics sit beside the questions like
/// P7 on desktop; elsewhere the image stays on top.
class _ListeningContent extends StatelessWidget {
  const _ListeningContent({
    required this.group,
    required this.images,
    required this.questions,
    required this.isWeb,
    required this.landscapeMode,
  });

  final QuestionGroup group;
  final List<Widget> images;
  final List<Widget> questions;
  final bool isWeb;
  final bool landscapeMode;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) {
      final wideWeb = isWeb && constraints.maxWidth >= _splitBreakpoint;
      final landscapeSplit =
          landscapeMode && constraints.maxWidth > constraints.maxHeight;
      final split =
          group.imagePaths.isNotEmpty &&
          (group.part == 3 || group.part == 4) &&
          (wideWeb || landscapeSplit);
      if (split) {
        return _SplitView(
          left: images,
          right: questions,
          leftFlex: 8,
          rightFlex: 12,
        );
      }
      return _Constrained(
        child: group.imagePaths.isNotEmpty
            ? _ImageOnTop(imagePaths: group.imagePaths, questions: questions)
            : ListView(
                padding: const EdgeInsets.all(6),
                children: questions,
              ),
      );
    },
  );
}

/// Passage / graphic on the left, questions on the right; each pane scrolls
/// independently (P7 on desktop, P3/P4 graphics on web and landscape mode).
class _SplitView extends StatelessWidget {
  const _SplitView({
    required this.left,
    required this.right,
    this.leftFlex = 11,
    this.rightFlex = 9,
  });

  final List<Widget> left;
  final List<Widget> right;
  final int leftFlex;
  final int rightFlex;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: leftFlex,
        child: ListView(padding: const EdgeInsets.all(6), children: left),
      ),
      const VerticalDivider(width: 1),
      Expanded(
        flex: rightFlex,
        child: ListView(padding: const EdgeInsets.all(6), children: right),
      ),
    ],
  );
}

/// Images keep their contain-fit area at the top; the questions sit under
/// them and scroll on their own, taking up to 60% of the height.
class _ImageOnTop extends StatelessWidget {
  const _ImageOnTop({required this.imagePaths, required this.questions});

  final List<String> imagePaths;
  final List<Widget> questions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, c) => Column(
      children: [
        for (final p in imagePaths)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
              child: GroupImage(path: p),
            ),
          ),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: c.maxHeight * 0.6),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: questions,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Keeps single-column content readable on wide screens.
class _Constrained extends StatelessWidget {
  const _Constrained({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: child,
    ),
  );
}

class _Transcript extends StatefulWidget {
  const _Transcript({required this.text, this.textVi});

  final String text;
  final String? textVi;

  @override
  State<_Transcript> createState() => _TranscriptState();
}

class _TranscriptState extends State<_Transcript> {
  bool _vi = true;

  @override
  Widget build(BuildContext context) {
    final hasVi = widget.textVi?.trim().isNotEmpty ?? false;
    final showVi = hasVi && _vi;
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.subject),
        title: const Text('Transcript'),
        shape: const Border(),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (hasVi)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('EN')),
                  ButtonSegment(value: true, label: Text('VI')),
                ],
                selected: {_vi},
                onSelectionChanged: (s) => setState(() => _vi = s.first),
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
              ),
            ),
          SelectableText(
            showVi ? widget.textVi! : widget.text,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}

class GroupImage extends ConsumerWidget {
  const GroupImage({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<PreparedImage>(
      future: ref.read(practiceMediaCacheProvider).prepareImage(path),
      builder: (_, snap) {
        if (snap.hasError) {
          return const ListTile(
            leading: Icon(Icons.broken_image_outlined),
            title: Text('Không tải được ảnh'),
          );
        }
        if (!snap.hasData) {
          return const AspectRatio(
            aspectRatio: 4 / 3,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final image = snap.data!;
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: _ZoomableImage(
            child: image.bytes != null
                ? Image.memory(image.bytes!, fit: BoxFit.contain)
                : Image.network(image.remoteUrl!, fit: BoxFit.contain),
          ),
        );
      },
    );
  }
}

/// Pinch-to-zoom image that lets single-finger drags scroll the surrounding
/// list while it is not zoomed. [InteractiveViewer] claims every pan gesture,
/// which traps lists of P7 passage scans once the last image fills the pane.
class _ZoomableImage extends StatefulWidget {
  const _ZoomableImage({required this.child});

  final Widget child;

  @override
  State<_ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<_ZoomableImage> {
  static const _minScale = 1.0;
  static const _maxScale = 4.0;

  double _scale = _minScale;
  Offset _offset = Offset.zero;
  double _startScale = _minScale;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  void _onScaleStart(ScaleStartDetails details) {
    _startScale = _scale;
    _startOffset = _offset;
    _startFocal = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final size = context.size;
    if (size == null) return;
    final scale = (_startScale * details.scale)
        .clamp(_minScale, _maxScale)
        .toDouble();
    final content = (_startFocal - _startOffset) / _startScale;
    final offset = details.localFocalPoint - content * scale;
    setState(() {
      _scale = scale;
      _offset = _clamp(offset, scale, size);
    });
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final zoomModifier =
          HardwareKeyboard.instance.isControlPressed ||
          HardwareKeyboard.instance.isMetaPressed;
      if (event.kind == PointerDeviceKind.trackpad ||
          event.scrollDelta.dy == 0 ||
          !zoomModifier) {
        return;
      }
    } else if (event is! PointerScaleEvent) {
      return;
    }
    GestureBinding.instance.pointerSignalResolver.register(
      event,
      _applyPointerSignal,
    );
  }

  void _applyPointerSignal(PointerSignalEvent event) {
    final factor = switch (event) {
      PointerScrollEvent(:final scrollDelta) => math.exp(
        -scrollDelta.dy / 200,
      ),
      PointerScaleEvent(:final scale) => scale,
      _ => 1.0,
    };
    final size = context.size;
    if (size == null || factor == 1.0) return;
    final scale = (_scale * factor).clamp(_minScale, _maxScale).toDouble();
    final content = (event.localPosition - _offset) / _scale;
    final offset = event.localPosition - content * scale;
    setState(() {
      _scale = scale;
      _offset = _clamp(offset, scale, size);
    });
  }

  Offset _clamp(Offset offset, double scale, Size size) {
    final minX = math.min(0.0, size.width - size.width * scale);
    final minY = math.min(0.0, size.height - size.height * scale);
    return Offset(offset.dx.clamp(minX, 0.0), offset.dy.clamp(minY, 0.0));
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerSignal: _onPointerSignal,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          _PinchScaleGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<
                _PinchScaleGestureRecognizer
              >(
                () => _PinchScaleGestureRecognizer(
                  allowSinglePointer: () => _scale > _minScale + 0.01,
                ),
                (recognizer) => recognizer
                  ..onStart = _onScaleStart
                  ..onUpdate = _onScaleUpdate,
              ),
        },
        child: Transform.translate(
          offset: _offset,
          child: Transform.scale(
            scale: _scale,
            alignment: Alignment.topLeft,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Scale recognizer that only wins the arena for two-finger pinches (or
/// single-finger pans once zoomed) so a parent scrollable keeps vertical drags
/// at 1x.
class _PinchScaleGestureRecognizer extends ScaleGestureRecognizer {
  _PinchScaleGestureRecognizer({required this.allowSinglePointer});

  final bool Function() allowSinglePointer;

  @override
  void resolve(GestureDisposition disposition) {
    if (disposition == GestureDisposition.accepted &&
        pointerCount < 2 &&
        !allowSinglePointer()) {
      // ignore: must_call_super
      return;
    }
    super.resolve(disposition);
  }
}

class _AudioLoader extends ConsumerStatefulWidget {
  const _AudioLoader({
    super.key,
    required this.storagePath,
    required this.limitOnePlay,
    required this.autoPlay,
    this.onCompleted,
  });

  final String storagePath;
  final bool limitOnePlay;
  final bool autoPlay;
  final VoidCallback? onCompleted;

  @override
  ConsumerState<_AudioLoader> createState() => _AudioLoaderState();
}

class _AudioLoaderState extends ConsumerState<_AudioLoader> {
  late final Future<PreparedAudio> _prepared;

  @override
  void initState() {
    super.initState();
    audioPending.value = this;
    _prepared = ref
        .read(practiceMediaCacheProvider)
        .prepareAudio(widget.storagePath);
  }

  @override
  void dispose() {
    if (audioPending.value == this) audioPending.value = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PreparedAudio>(
      future: _prepared,
      builder: (_, snap) {
        if (snap.hasError) {
          return const Text('Không tải được audio');
        }
        if (!snap.hasData) {
          return const SizedBox(
            height: 28,
            child: Center(child: LinearProgressIndicator()),
          );
        }
        return AudioPlayerWidget(
          url: snap.data!.uri,
          limitOnePlay: widget.limitOnePlay,
          autoPlay: widget.autoPlay,
          compact: true,
          onCompleted: widget.onCompleted,
        );
      },
    );
  }
}

/// Letters offered for a question: P2 has 3 responses, others 4 (or what
/// the extracted options say).
List<String> optionLetters(QuestionGroup group, Question q) => group.part == 2
    ? const ['A', 'B', 'C']
    : q.options.isNotEmpty
    ? q.options.map((o) => o.key).toList()
    : const ['A', 'B', 'C', 'D'];

class QuestionTile extends ConsumerWidget {
  const QuestionTile({
    super.key,
    required this.group,
    required this.question,
    this.review = false,
  });

  final QuestionGroup group;
  final Question question;
  final bool review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider)!;
    final tokens = context.tokens;
    final chosen = s.answerOf(group.id, question.no);
    final revealed = review || (!s.isTest && chosen != null);
    final canAnswer = !review && (s.isTest || chosen == null);

    final letters = optionLetters(group, question);
    final textOf = {for (final o in question.options) o.key: o.text};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: group.part == 5 && question.prompt.isNotEmpty
              ? BlankText(
                  text: '${question.no}. ${question.prompt}',
                  qnos: [question.no],
                  blank: (qno) =>
                      BlankChip(group: group, qno: qno, review: review),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                  ),
                )
              : Text(
                  question.prompt.isNotEmpty
                      ? '${question.no}. ${question.prompt}'
                      : 'Câu ${question.no}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
        ),
        for (final letter in letters)
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: OptionButton(
              letter: letter,
              // P1/P2 option text is audio-only: show it after answering
              text: group.part <= 2 && !revealed ? null : textOf[letter],
              chosen: chosen == letter,
              state: !revealed
                  ? OptionState.plain
                  : letter == question.answer
                  ? OptionState.correct
                  : chosen == letter
                  ? OptionState.wrong
                  : OptionState.dimmed,
              onTap: canAnswer
                  ? () => ref
                        .read(sessionControllerProvider.notifier)
                        .answer(group.id, question.no, letter)
                  : null,
            ),
          ),
        if (revealed) ...[
          const SizedBox(height: 4),
          FeedbackLine(
            correct: chosen == question.answer,
            unanswered: chosen == null,
            question: question,
            correctColor: tokens.correct,
            wrongColor: tokens.wrong,
          ),
        ],
      ],
    );
  }
}

enum OptionState { plain, correct, wrong, dimmed }

class OptionButton extends StatelessWidget {
  const OptionButton({
    super.key,
    required this.letter,
    required this.text,
    required this.chosen,
    required this.state,
    this.onTap,
  });

  final String letter;
  final String? text;
  final bool chosen;
  final OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final (bg, border, icon) = switch (state) {
      OptionState.correct => (
        tokens.correct.withValues(alpha: 0.12),
        tokens.correct,
        Icon(Icons.check_circle, color: tokens.correct, size: 20),
      ),
      OptionState.wrong => (
        tokens.wrong.withValues(alpha: 0.12),
        tokens.wrong,
        Icon(Icons.cancel, color: tokens.wrong, size: 20),
      ),
      OptionState.dimmed => (
        Colors.transparent,
        scheme.outlineVariant,
        const SizedBox(width: 20),
      ),
      OptionState.plain => (
        chosen ? scheme.primaryContainer : Colors.transparent,
        chosen ? scheme.primary : scheme.outlineVariant,
        chosen
            ? Icon(Icons.radio_button_checked, color: scheme.primary, size: 20)
            : const SizedBox(width: 20),
      ),
    };

    return Semantics(
      button: true,
      selected: chosen,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 42),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Text(
                '($letter)',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(text ?? '')),
              icon,
            ],
          ),
        ),
      ),
    );
  }
}

class FeedbackLine extends ConsumerStatefulWidget {
  const FeedbackLine({
    super.key,
    required this.correct,
    required this.unanswered,
    required this.question,
    required this.correctColor,
    required this.wrongColor,
  });

  final bool correct;
  final bool unanswered;
  final Question question;
  final Color correctColor;
  final Color wrongColor;

  @override
  ConsumerState<FeedbackLine> createState() => _FeedbackLineState();
}

class _FeedbackLineState extends ConsumerState<FeedbackLine> {
  bool _open = false;

  Future<void> _setLang(AppUser profile, ExplanationLang lang) => ref
      .read(userRepositoryProvider)
      .updateSettings(
        profile.uid,
        profile.settings.copyWith(explanationLang: lang),
      );

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    final color = widget.correct ? widget.correctColor : widget.wrongColor;
    final label = widget.correct
        ? 'Chính xác!'
        : widget.unanswered
        ? 'Chưa trả lời — đáp án là (${question.answer})'
        : 'Sai — đáp án là (${question.answer})';
    final profile = ref.watch(appUserProvider).value;
    final lang = profile?.settings.explanationLang ?? ExplanationLang.vi;
    final explanation = lang == ExplanationLang.en
        ? question.explanation ?? question.explanationVi
        : question.explanationVi ?? question.explanation;
    final hasDetail = explanation != null || question.vocab.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              widget.correct ? Icons.check_circle : Icons.cancel,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ),
            if (hasDetail)
              TextButton.icon(
                onPressed: () => setState(() => _open = !_open),
                icon: Icon(
                  _open ? Icons.expand_less : Icons.lightbulb_outline,
                  size: 18,
                ),
                label: Text(_open ? 'Ẩn giải thích' : 'Giải thích'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
          ],
        ),
        if (_open) ...[
          if (profile != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SegmentedButton<ExplanationLang>(
                segments: const [
                  ButtonSegment(value: ExplanationLang.en, label: Text('EN')),
                  ButtonSegment(value: ExplanationLang.vi, label: Text('VI')),
                ],
                selected: {lang},
                onSelectionChanged: (s) => _setLang(profile, s.first),
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
              ),
            ),
          if (explanation != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                explanation,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (question.vocab.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final v in question.vocab)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${v.word}: ${v.meaningVi}'),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
