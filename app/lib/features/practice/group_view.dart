import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/app_user.dart';
import '../../core/models/question_group.dart';
import '../../core/models/study_group.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/blue_study_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/full_screen_image.dart';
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
    this.tabIndex,
    this.showAudio = true,
  });

  final QuestionGroup group;

  /// Post-session review: everything revealed, no answering.
  final bool review;
  final VoidCallback? onAudioCompleted;

  /// Optional controls flanking the compact audio bar (previous / next).
  final Widget? audioLeading;
  final Widget? audioTrailing;

  /// Shared material/question tab index across question groups.
  final ValueNotifier<int>? tabIndex;

  /// False when a continuous listening player owns audio playback.
  final bool showAudio;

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
    final answered = group.questions
        .where((q) => s.answerOf(group.id, q.no) != null)
        .length;
    final initialTab = widget.tabIndex?.value ?? 0;
    void onTabChanged(int index) {
      widget.tabIndex?.value = index;
    }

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

    if (widget.showAudio &&
        group.hasAudio &&
        s.groupAudioRole != AudioRole.speaker) {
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
              answered: answered,
              initialTab: initialTab,
              onTabChanged: onTabChanged,
            ),
          ),
        ],
      );
    }

    if (widget.showAudio &&
        group.hasAudio &&
        s.groupAudioRole == AudioRole.speaker) {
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
              answered: answered,
              initialTab: initialTab,
              onTabChanged: onTabChanged,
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
        if (group.imagePaths.isNotEmpty && group.part != 7) {
          return _ImageOnTop(
            imagePaths: group.imagePaths,
            questions: questions,
          );
        }
        // Mobile P7 without images: "Đoạn văn | Câu hỏi" tabs (long text).
        if (group.part == 7) {
          return _MaterialQuestionTabs(
            materialLabel: group.passages.length > 1
                ? 'Đoạn văn (${group.passages.length})'
                : 'Đoạn văn',
            material: ListView(
              padding: const EdgeInsets.all(6),
              children: left,
            ),
            questions: questions,
            answered: answered,
            total: group.questions.length,
            initialIndex: initialTab,
            onChanged: onTabChanged,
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
    required this.answered,
    required this.initialTab,
    required this.onTabChanged,
  });

  final QuestionGroup group;
  final List<Widget> images;
  final List<Widget> questions;
  final bool isWeb;
  final bool landscapeMode;
  final int answered;
  final int initialTab;
  final ValueChanged<int> onTabChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) {
      final wideWeb = isWeb && constraints.maxWidth >= _splitBreakpoint;
      final landscapeSplit =
          landscapeMode && constraints.maxWidth > constraints.maxHeight;
      final split =
          group.imagePaths.isNotEmpty &&
          (group.part == 3 ||
              group.part == 4 ||
              (group.part == 1 && wideWeb)) &&
          (wideWeb || landscapeSplit);
      if (split) {
        return _SplitView(
          left: images,
          right: questions,
          leftFlex: 8,
          rightFlex: 12,
        );
      }
      final materialTabs =
          group.imagePaths.isNotEmpty &&
          (group.part == 3 || group.part == 4) &&
          constraints.maxHeight > constraints.maxWidth;
      if (materialTabs) {
        return _MaterialQuestionTabs(
          materialLabel: 'Tư liệu',
          material: ListView(
            padding: const EdgeInsets.all(6),
            children: images,
          ),
          questions: questions,
          answered: answered,
          total: group.questions.length,
          initialIndex: initialTab,
          onChanged: onTabChanged,
        );
      }
      return _Constrained(
        child: group.imagePaths.isNotEmpty
            ? _ImageOnTop(imagePaths: group.imagePaths, questions: questions)
            : ListView(padding: const EdgeInsets.all(6), children: questions),
      );
    },
  );
}

class _MaterialQuestionTabs extends StatefulWidget {
  const _MaterialQuestionTabs({
    required this.materialLabel,
    required this.material,
    required this.questions,
    required this.answered,
    required this.total,
    required this.initialIndex,
    required this.onChanged,
  });

  final String materialLabel;
  final Widget material;
  final List<Widget> questions;
  final int answered;
  final int total;
  final int initialIndex;
  final ValueChanged<int> onChanged;

  @override
  State<_MaterialQuestionTabs> createState() => _MaterialQuestionTabsState();
}

class _MaterialQuestionTabsState extends State<_MaterialQuestionTabs>
    with SingleTickerProviderStateMixin {
  late final TabController _controller;
  late int _lastIndex;

  @override
  void initState() {
    super.initState();
    _lastIndex = widget.initialIndex.clamp(0, 1);
    _controller = TabController(
      length: 2,
      vsync: this,
      initialIndex: _lastIndex,
    )..addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_controller.index == _lastIndex) return;
    _lastIndex = _controller.index;
    widget.onChanged(_lastIndex);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TabBar(
        controller: _controller,
        tabs: [
          Tab(text: widget.materialLabel),
          Tab(text: 'Câu hỏi (${widget.answered}/${widget.total})'),
        ],
      ),
      Expanded(
        child: TabBarView(
          controller: _controller,
          children: [
            widget.material,
            ListView(
              padding: const EdgeInsets.all(6),
              children: widget.questions,
            ),
          ],
        ),
      ),
    ],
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
    builder: (_, c) {
      // Pinned visual area: compact enough that the scrollable question region
      // is visible immediately instead of pushing questions below the fold.
      final perImage = math.min(c.maxHeight * 0.38, 250.0);
      return Column(
        children: [
          for (final path in imagePaths)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
              child: SizedBox(
                height: perImage,
                child: GroupImage(path: path),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: questions,
              ),
            ),
          ),
        ],
      );
    },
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
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    final hasVi = widget.textVi?.trim().isNotEmpty ?? false;
    final showVi = hasVi && _vi;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: tokens.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      AppIcons.transcript,
                      color: tokens.primaryStrong,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Transcript', style: tt.titleSmall),
                        const SizedBox(height: 1),
                        Text(
                          hasVi
                              ? 'EN / VI · kiểm tra lại sau khi trả lời'
                              : 'EN · kiểm tra lại sau khi trả lời',
                          style: tt.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      AppIcons.chevronDown,
                      size: 18,
                      color: tokens.text3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 180),
            crossFadeState: _open
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasVi)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('EN')),
                          ButtonSegment(value: true, label: Text('VI')),
                        ],
                        selected: {_vi},
                        onSelectionChanged: (s) =>
                            setState(() => _vi = s.first),
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                  SelectableText(
                    showVi ? widget.textVi! : widget.text,
                    style: tt.bodyMedium?.copyWith(height: 1.65),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GroupImage extends ConsumerWidget {
  const GroupImage({super.key, required this.path, this.fill = false});

  final String path;

  /// Fill the fixed-height pinned media area. Unbounded scroll panes use an
  /// aspect-ratio box instead so the image has a finite layout height.
  final bool fill;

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
        final provider = image.bytes != null
            ? MemoryImage(image.bytes!) as ImageProvider
            : NetworkImage(image.remoteUrl!);
        final picture = image.bytes != null
            ? Image.memory(image.bytes!, fit: BoxFit.contain)
            : Image.network(image.remoteUrl!, fit: BoxFit.contain);
        final tokens = context.tokens;
        final media = Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tokens.border),
            boxShadow: [
              BoxShadow(
                color: tokens.text.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: tokens.surface2,
                child: _ZoomableImage(child: picture),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: Tooltip(
                  message: 'Phóng to',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => showFullScreenImage(context, image: provider),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: tokens.text.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.expand,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
        if (fill) return media;
        // P7 passage scans are portrait; P1/P3/P4 graphics are closer to
        // landscape/page crops. A stable aspect box keeps unbounded scroll
        // panes finite while still feeling like the scan-sized design cards.
        final portraitPassage = path.contains('/p7/') || path.contains('p7');
        return AspectRatio(
          aspectRatio: portraitPassage ? 1.8 : 1.25,
          child: media,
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
      PointerScrollEvent(:final scrollDelta) => math.exp(-scrollDelta.dy / 200),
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
          final tokens = context.tokens;
          return Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: tokens.border),
            ),
            alignment: Alignment.center,
            child: LinearProgressIndicator(
              minHeight: 4,
              color: tokens.primary,
              backgroundColor: tokens.surface3,
            ),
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
    final tt = Theme.of(context).textTheme;
    final chosen = s.answerOf(group.id, question.no);
    final revealed = review || (!s.isTest && chosen != null);
    final canAnswer = !review && (s.isTest || chosen == null);

    final letters = optionLetters(group, question);
    final textOf = {for (final o in question.options) o.key: o.text};
    final listeningHiddenText = group.part <= 2 && !revealed;
    final prompt = listeningHiddenText
        ? 'Nghe và chọn đáp án đúng'
        : question.prompt.isNotEmpty
        ? question.prompt
        : group.part <= 2
        ? 'Nghe và chọn đáp án đúng'
        : 'Chọn đáp án đúng';

    return AppCard(
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 34),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: tokens.primaryBorder),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${question.no}',
                  style: tt.labelLarge?.copyWith(
                    color: tokens.primaryStrong,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: group.part == 5 && question.prompt.isNotEmpty
                      ? BlankText(
                          text: prompt,
                          qnos: [question.no],
                          blank: (qno) =>
                              BlankChip(group: group, qno: qno, review: review),
                          style: tt.titleMedium?.copyWith(
                            height: 1.6,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                      : Text(
                          prompt,
                          style: tt.titleSmall?.copyWith(height: 1.45),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          for (final letter in letters)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: OptionButton(
                letter: letter,
                // P1/P2 option text is audio-only: show a placeholder before answering.
                text: listeningHiddenText ? 'Nghe và chọn' : textOf[letter],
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
            const SizedBox(height: 2),
            FeedbackLine(
              correct: chosen == question.answer,
              unanswered: chosen == null,
              question: question,
              correctColor: tokens.correct,
              wrongColor: tokens.wrong,
            ),
          ],
        ],
      ),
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
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    final enabled = onTap != null;
    final (bg, border, letterBg, letterColor, icon, opacity) = switch (state) {
      OptionState.correct => (
        tokens.correctSoft,
        tokens.correct,
        tokens.correct,
        Colors.white,
        Icon(Icons.check_circle, color: tokens.correct, size: 20),
        1.0,
      ),
      OptionState.wrong => (
        tokens.wrongSoft,
        tokens.wrong,
        tokens.wrong,
        Colors.white,
        Icon(Icons.cancel, color: tokens.wrong, size: 20),
        1.0,
      ),
      OptionState.dimmed => (
        tokens.surface,
        tokens.border,
        tokens.surface2,
        tokens.text3,
        const SizedBox(width: 20),
        0.62,
      ),
      OptionState.plain => (
        chosen ? tokens.primarySoft : tokens.surface,
        chosen ? tokens.primary : tokens.border,
        chosen ? tokens.primary : tokens.surface2,
        chosen ? tokens.onAccent : tokens.text2,
        chosen
            ? Icon(Icons.check_circle, color: tokens.primary, size: 20)
            : const SizedBox(width: 20),
        enabled ? 1.0 : 0.72,
      ),
    };

    return Semantics(
      button: true,
      selected: chosen,
      child: Opacity(
        opacity: opacity,
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
            decoration: BoxDecoration(
              color: bg,
              border: Border.all(
                color: border,
                width: chosen || state != OptionState.plain ? 1.4 : 1,
              ),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 29,
                  height: 29,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: letterBg,
                    borderRadius: BorderRadius.circular(9),
                    border: state == OptionState.plain && !chosen
                        ? Border.all(color: tokens.border)
                        : null,
                  ),
                  child: Text(
                    letter,
                    style: tt.labelLarge?.copyWith(
                      color: letterColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text ?? '',
                    style: tt.bodyMedium?.copyWith(
                      color: state == OptionState.dimmed
                          ? tokens.text3
                          : tokens.text,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                icon,
              ],
            ),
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
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    final question = widget.question;
    final correct = widget.correct;
    final color = correct ? widget.correctColor : widget.wrongColor;
    final label = correct
        ? 'Chính xác!'
        : widget.unanswered
        ? 'Chưa trả lời — đáp án là ${question.answer}'
        : 'Sai — đáp án là ${question.answer}';
    final profile = ref.watch(appUserProvider).value;
    final lang = profile?.settings.explanationLang ?? ExplanationLang.vi;
    final explanation = lang == ExplanationLang.en
        ? question.explanation ?? question.explanationVi
        : question.explanationVi ?? question.explanation;
    final hasDetail = explanation != null || question.vocab.isNotEmpty;
    final soft = correct ? tokens.correctSoft : tokens.wrongSoft;
    final border = correct ? tokens.correctBorder : tokens.wrongBorder;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                correct ? Icons.check_circle : Icons.cancel,
                size: 18,
                color: color,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: tt.labelLarge?.copyWith(color: color),
                ),
              ),
              if (hasDetail)
                TextButton.icon(
                  onPressed: () => setState(() => _open = !_open),
                  icon: Icon(
                    _open ? Icons.expand_less : AppIcons.explain,
                    size: 17,
                  ),
                  label: Text(_open ? 'Ẩn' : 'Giải thích'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
            ],
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 180),
            crossFadeState: _open
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (profile != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SegmentedButton<ExplanationLang>(
                        segments: const [
                          ButtonSegment(
                            value: ExplanationLang.en,
                            label: Text('EN'),
                          ),
                          ButtonSegment(
                            value: ExplanationLang.vi,
                            label: Text('VI'),
                          ),
                        ],
                        selected: {lang},
                        onSelectionChanged: (s) => _setLang(profile, s.first),
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                  if (explanation != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: tokens.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vì sao?',
                            style: tt.labelLarge?.copyWith(
                              color: tokens.primaryStrong,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            explanation,
                            style: tt.bodySmall?.copyWith(
                              height: 1.55,
                              color: tokens.text2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (question.vocab.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final v in question.vocab)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: tokens.border),
                              ),
                              child: Text(
                                '${v.word}: ${v.meaningVi}',
                                style: tt.labelSmall?.copyWith(
                                  color: tokens.text2,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
