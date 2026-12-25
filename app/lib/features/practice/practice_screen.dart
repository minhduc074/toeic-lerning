import 'dart:async';

import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/input/keyboard_nav.dart';
import '../../core/models/exam.dart';
import '../../core/models/question_group.dart';
import '../../core/models/study_group.dart';
import '../../core/offline/offline_pack.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_buttons.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/swipe_navigation_surface.dart';
import 'audio_player_widget.dart';
import 'continuous_listening.dart';
import 'continuous_listening_bar.dart';
import 'group_view.dart';
import 'landscape_mode.dart';
import 'media_cache.dart';
import 'session_controller.dart';

/// Practice / test screen for every part. With [review] it walks the
/// finished session with all answers revealed.
class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key, required this.part, this.review = false});

  final int part;
  final bool review;

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen>
    with WidgetsBindingObserver {
  final ValueNotifier<int> _tabIndex = ValueNotifier(0);
  ContinuousListeningController? _listening;
  String? _listeningSessionId;
  int? _lastPlaybackGroup;
  ProviderSubscription<PracticeState?>? _sessionSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sessionSub = ref.listenManual<PracticeState?>(
      sessionControllerProvider,
      (_, next) => _syncListening(next),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _applyLandscape(ref.read(landscapeModeProvider));
      _syncListening(ref.read(sessionControllerProvider));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(_listening?.pause());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sessionSub?.close();
    _disposeListeningController();
    _tabIndex.dispose();
    unawaited(applyLandscapeOrientation(false));
    super.dispose();
  }

  void _syncListening(PracticeState? s) {
    final continuous =
        s != null &&
        s.phase == PracticePhase.ready &&
        !widget.review &&
        isContinuousListening(s);
    final id = continuous ? s.sessionId : null;
    if (id == _listeningSessionId) return;
    _listeningSessionId = id;
    _disposeListeningController();
    if (!continuous) return;

    final startGroup = s.audioGroupIndex.clamp(
      0,
      s.groups.isEmpty ? 0 : s.groups.length - 1,
    );
    final startPosition = Duration(
      milliseconds: s.audioPositionMs < 0 ? 0 : s.audioPositionMs,
    );
    final container = ProviderScope.containerOf(context, listen: false);
    final controller = ContinuousListeningController(
      sessionId: s.sessionId,
      groups: s.groups,
      prepareAudio: (path) =>
          ref.read(practiceMediaCacheProvider).prepareAudio(path),
      engine: ref.read(continuousAudioEngineProvider)(),
      startGroupIndex: startGroup,
      initialPosition: startPosition,
      initiallyCompleted: s.audioCompleted,
      autoPlay:
          !s.audioCompleted &&
          startGroup == 0 &&
          startPosition == Duration.zero,
      onProgress: (groupIndex, position, completed) {
        final current = container.read(sessionControllerProvider);
        if (current == null || current.sessionId != s.sessionId) return;
        container
            .read(sessionControllerProvider.notifier)
            .setListeningAudioProgress(
              groupIndex: groupIndex,
              positionMs: position.inMilliseconds,
              completed: completed,
            );
      },
    );
    _listening = controller;
    _lastPlaybackGroup = controller.playbackGroupIndex;
    controller.addListener(_onListeningChanged);
    unawaited(controller.start());
    if (mounted) setState(() {});
  }

  void _disposeListeningController() {
    final controller = _listening;
    _listening = null;
    _lastPlaybackGroup = null;
    if (controller != null) {
      controller.removeListener(_onListeningChanged);
      controller.dispose();
    }
  }

  void _onListeningChanged() {
    final controller = _listening;
    if (controller == null) return;
    final playback = controller.playbackGroupIndex;
    final previous = _lastPlaybackGroup;
    if (playback == previous) return;
    _lastPlaybackGroup = playback;
    final s = ref.read(sessionControllerProvider);
    if (previous != null && s != null && s.groupIndex == previous) {
      ref.read(sessionControllerProvider.notifier).goTo(playback);
    }
  }

  void _returnToAudio() {
    final controller = _listening;
    if (controller == null) return;
    ref
        .read(sessionControllerProvider.notifier)
        .goTo(controller.playbackGroupIndex);
  }

  Future<void> _applyLandscape(bool enabled) async {
    final locked = await applyLandscapeOrientation(enabled);
    if (enabled && !locked && kIsWeb && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hãy xoay ngang điện thoại để dùng bố cục 2 cột.'),
        ),
      );
    }
  }

  Future<void> _toggleLandscape() => ref
      .read(landscapeModeProvider.notifier)
      .setEnabled(!ref.read(landscapeModeProvider));

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(landscapeModeProvider, (_, enabled) {
      _applyLandscape(enabled);
    });
    ref.listen(sessionControllerProvider.select((s) => s?.sessionId), (_, id) {
      if (id != null) _tabIndex.value = 0;
    });
    final s = ref.watch(sessionControllerProvider);
    final review = widget.review;

    if (s == null) {
      // e.g. web reload on /practice/3: restore the saved session if any
      return review ? const _GoHome() : const _ResumeOrHome();
    }
    if (s.phase == PracticePhase.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (s.phase == PracticePhase.error) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.error ?? 'Lỗi không xác định',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Quay lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (s.finished && !review) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.pushReplacement('/result');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final group = s.currentGroup!;
    final part = group.part; // mixed-part exam sessions follow the group
    final accent = part <= 4
        ? context.tokens.listening
        : context.tokens.reading;
    ref.watch(offlinePackChangesProvider);
    final groupTestId = group.source?.kind == SourceKind.test
        ? group.source?.testId
        : null;
    final groupSection = examSectionForPart(part);
    final pack = groupTestId == null || groupSection == null
        ? null
        : ref
              .watch(offlinePackRepositoryProvider)
              .packFor(OfflinePackKey(groupTestId, groupSection));
    final showMakeExam =
        !review &&
        pack != null &&
        !(s.isExam && s.testId == groupTestId) &&
        groupTestId != null &&
        groupSection != null;
    final makeExamTestId = showMakeExam ? groupTestId : null;
    final makeExamSection = showMakeExam ? groupSection : null;
    final examPrefix = s.isExam ? '${s.examLabel} · ' : '';
    final landscape = ref.watch(landscapeModeProvider);
    final isWeb = ref.watch(webLayoutProvider);
    final listening = _listening;
    final continuous = listening != null;
    final showLandscapeToggle =
        (part == 3 || part == 4 || part == 7) &&
        !(isWeb && MediaQuery.sizeOf(context).width >= 840);
    final canSwipeBack = review
        ? s.groupIndex > 0
        : _canGoBack(s, group, review);
    final canSwipeForward = !s.isLastGroup && (review || canAdvance(s, group));
    final swipePrevious = canSwipeBack
        ? () {
            HapticFeedback.selectionClick();
            _goPreviousGroup(context, ref, s, group, review);
          }
        : null;
    final swipeNext = canSwipeForward
        ? () {
            HapticFeedback.selectionClick();
            _goNextGroup(context, ref, s, group, review);
          }
        : null;

    return _Shortcuts(
      group: group,
      review: review,
      listening: listening,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 58,
          leadingWidth: 42,
          titleSpacing: 0,
          leading: IconButton(
            tooltip: review ? 'Đóng' : 'Thoát',
            icon: const Icon(AppIcons.close, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 38, height: 38),
            visualDensity: VisualDensity.compact,
            onPressed: () =>
                review ? context.pop() : _confirmQuit(context, ref),
          ),
          title: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${review ? 'Xem lại · ' : ''}$examPrefix'
                'Part $part · '
                '${part <= 2 || part == 5 ? 'Câu' : 'Bài'} ${s.groupIndex + 1}/${s.groups.length}',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                _practiceSubtitle(part),
                style: TextStyle(
                  fontSize: 10.5,
                  color: context.tokens.text3,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            if (!review &&
                (s.section == ExamSection.reading ||
                    s.groupAudioRole == AudioRole.speaker ||
                    s.groupAudioRole == AudioRole.host ||
                    continuous))
              _compactAppBarIcon(
                icon: Icons.grid_view_outlined,
                tooltip: 'Bảng câu hỏi',
                onPressed: () =>
                    showQuestionMap(context, ref, listening: listening),
              ),
            if (!review && s.groupAudioRole == AudioRole.speaker)
              _compactAppBarIcon(
                icon: Icons.headphones_outlined,
                tooltip: 'Chuyển sang tự nghe',
                onPressed: () => _switchToOwnAudio(context, ref),
              ),
            if (!review && s.groupAudioRole == AudioRole.host)
              _compactAppBarIcon(
                icon: s.groupAutoAdvance
                    ? Icons.skip_next
                    : Icons.playlist_play_outlined,
                tooltip: s.groupAutoAdvance ? 'Tắt tự chuyển' : 'Bật tự chuyển',
                onPressed: () => ref
                    .read(sessionControllerProvider.notifier)
                    .setGroupAutoAdvance(!s.groupAutoAdvance),
              ),
            if (!review)
              _ElapsedClock(
                startedAt: s.startedAt!,
                budgetSec: s.isTest ? readingBudgetSec(s) : null,
              ),
            if (showLandscapeToggle)
              _compactAppBarIcon(
                icon: landscape
                    ? Icons.screen_lock_rotation
                    : Icons.screen_rotation,
                tooltip: landscape ? 'Tắt xoay ngang' : 'Xoay ngang',
                onPressed: _toggleLandscape,
              ),
            _compactAppBarIcon(
              icon: Icons.flag_outlined,
              tooltip: 'Báo lỗi câu hỏi',
              onPressed: () => showReportDialog(context, group),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: LinearProgressIndicator(
              value: s.isExam
                  ? s.answers.length / s.totalQuestions
                  : (s.groupIndex + (s.groupAnswered(group) ? 1 : 0)) /
                        s.groups.length,
              color: accent,
              backgroundColor: accent.withValues(alpha: 0.15),
            ),
          ),
        ),
        body: Column(
          children: [
            if (makeExamTestId != null && makeExamSection != null)
              _MakeExamBanner(
                testId: makeExamTestId,
                section: makeExamSection,
                onTap: () => _switchToExam(
                  context,
                  ref,
                  makeExamTestId,
                  makeExamSection,
                ),
              ),
            if (review)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: context.tokens.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.tokens.primaryBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        AppIcons.info,
                        size: 17,
                        color: context.tokens.primaryStrong,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Đang xem lại — đáp án và giải thích đã mở. Bạn có thể nghe lại thoải mái.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: context.tokens.primaryStrong,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (listening != null)
              ContinuousListeningBar(
                controller: listening,
                visibleGroupIndex: s.groupIndex,
                onReturnToAudio: _returnToAudio,
              ),
            Expanded(
              child: SwipeNavigationSurface(
                onSwipePrevious: swipePrevious,
                onSwipeNext: swipeNext,
                child: GroupView(
                  key: ValueKey('${group.id}-$review'),
                  group: group,
                  review: review,
                  audioLeading: null,
                  audioTrailing: null,
                  tabIndex: _tabIndex,
                  showAudio: !continuous,
                  onAudioCompleted:
                      !review &&
                          s.groupAudioRole == AudioRole.host &&
                          s.groupAutoAdvance
                      ? () => _scheduleGroupAdvance(ref, s.groupIndex)
                      : null,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SwipeNavigationSurface(
          onSwipePrevious: swipePrevious,
          onSwipeNext: swipeNext,
          child: _NavBar(group: group, review: review),
        ),
      ),
    );
  }

  Future<void> _confirmQuit(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thoát phiên luyện?'),
        content: const Text('Kết quả phiên này sẽ không được lưu.'),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Ở lại'),
          ),
          FilledButton(
            onPressed: () => ctx.pop(true),
            child: const Text('Thoát'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      ref.read(sessionControllerProvider.notifier).reset();
      context.go('/');
    }
  }

  Future<void> _switchToExam(
    BuildContext context,
    WidgetRef ref,
    String testId,
    ExamSection section,
  ) async {
    final s = ref.read(sessionControllerProvider);
    if (s != null && s.answers.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Chuyển sang làm đề?'),
          content: Text(
            'Chuyển sang làm đề ${examTestShortLabel(testId)} '
            '${section.label}? Phiên hiện tại sẽ bị bỏ.',
          ),
          actions: [
            TextButton(
              onPressed: () => ctx.pop(false),
              child: const Text('Ở lại'),
            ),
            FilledButton(
              onPressed: () => ctx.pop(true),
              child: const Text('Làm đề'),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
    }
    await ref
        .read(sessionControllerProvider.notifier)
        .startExam(testId: testId, section: section);
    if (!context.mounted) return;
    context.pushReplacement('/practice/${section.parts.first}');
  }
}

class _MakeExamBanner extends StatelessWidget {
  const _MakeExamBanner({
    required this.testId,
    required this.section,
    required this.onTap,
  });

  final String testId;
  final ExamSection section;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = section == ExamSection.listening
        ? tokens.listening
        : tokens.reading;
    return Material(
      color: accent.withValues(alpha: 0.10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
        child: Row(
          children: [
            Icon(Icons.description_outlined, size: 16, color: accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Câu này thuộc ${examTestShortLabel(testId)} · ${section.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            TextButton(onPressed: onTap, child: const Text('Làm đề đó')),
          ],
        ),
      ),
    );
  }
}

String _practiceSubtitle(int part) => switch (part) {
  1 => 'Photographs · Nghe mô tả ảnh',
  2 => 'Question–Response · Nghe câu hỏi',
  3 => 'Conversations · 3 câu mỗi bài',
  4 => 'Talks · 3 câu mỗi bài',
  5 => 'Incomplete Sentences · Ngữ pháp và từ vựng',
  6 => 'Text Completion · 4 câu mỗi bài',
  _ => 'Reading · đọc đoạn văn và trả lời',
};

/// Web/desktop shortcuts. Wide web uses WASD/arrows for group navigation,
/// 1–4 for answers and Ctrl+arrows for audio seek; narrow web keeps the
/// legacy 1–4/A–D answer and arrow-seek mapping.
class _Shortcuts extends ConsumerWidget {
  const _Shortcuts({
    required this.group,
    required this.review,
    required this.child,
    this.listening,
  });

  final QuestionGroup group;
  final bool review;
  final Widget child;
  final ContinuousListeningController? listening;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final focus = FocusManager.instance.primaryFocus?.context?.widget;
        if (focus is EditableText) return KeyEventResult.ignored;

        final ctrl = ref.read(sessionControllerProvider.notifier);
        final s = ref.read(sessionControllerProvider);
        if (s == null) return KeyEventResult.ignored;
        final audio = activeAudio.value;
        final keyboard = HardwareKeyboard.instance;
        final wideWeb =
            ref.read(webLayoutProvider) &&
            MediaQuery.sizeOf(context).width >= 900;
        final action = practiceKeyAction(
          event.logicalKey,
          wideWeb: wideWeb,
          review: review,
          audioAvailable: listening != null || audio != null,
          audioCanSeek: listening == null && (audio?.canSeek ?? false),
          control: keyboard.isControlPressed,
          shift: keyboard.isShiftPressed,
          alt: keyboard.isAltPressed,
          meta: keyboard.isMetaPressed,
        );
        if (action == null) return KeyEventResult.ignored;

        switch (action) {
          case PracticeKeyAction.toggleAudio:
            if (listening != null) {
              unawaited(listening!.toggle());
            } else {
              audio!.toggle();
            }
          case PracticeKeyAction.seekBack:
            audio!.seekBy(const Duration(seconds: -5));
          case PracticeKeyAction.seekForward:
            audio!.seekBy(const Duration(seconds: 5));
          case PracticeKeyAction.previousGroup:
            _goPreviousGroup(context, ref, s, group, review);
          case PracticeKeyAction.nextGroup:
            _goNextGroup(context, ref, s, group, review);
          case PracticeKeyAction.primaryNext:
            if (review) {
              if (!s.isLastGroup) ctrl.goTo(s.groupIndex + 1);
            } else if (canAdvance(s, group)) {
              unawaited(onNext(context, ref, s));
            }
          case PracticeKeyAction.answerA ||
              PracticeKeyAction.answerB ||
              PracticeKeyAction.answerC ||
              PracticeKeyAction.answerD:
            if (review) return KeyEventResult.ignored;
            final letter = switch (action) {
              PracticeKeyAction.answerA => 'A',
              PracticeKeyAction.answerB => 'B',
              PracticeKeyAction.answerC => 'C',
              PracticeKeyAction.answerD => 'D',
              _ => throw StateError('unreachable'),
            };
            final target = group.questions
                .where((q) => s.answerOf(group.id, q.no) == null)
                .firstOrNull;
            if (target != null &&
                optionLetters(group, target).contains(letter)) {
              ctrl.answer(group.id, target.no, letter);
            }
        }
        return KeyEventResult.handled;
      },
      child: child,
    );
  }
}

bool isContinuousListening(PracticeState s) =>
    s.isExam && s.section == ExamSection.listening && s.studyGroupId == null;

/// Practice needs every question answered before moving on; test mode can
/// skip (unanswered counts as wrong).
bool canAdvance(PracticeState s, QuestionGroup group) =>
    s.isTest || s.groupAnswered(group);

void _goPreviousGroup(
  BuildContext context,
  WidgetRef ref,
  PracticeState s,
  QuestionGroup group,
  bool review,
) {
  if (!review && !_canGoBack(s, group, review)) return;
  if (s.groupIndex <= 0) return;
  ref.read(sessionControllerProvider.notifier).goTo(s.groupIndex - 1);
}

void _goNextGroup(
  BuildContext context,
  WidgetRef ref,
  PracticeState s,
  QuestionGroup group,
  bool review,
) {
  if (s.isLastGroup) return;
  if (review) {
    ref.read(sessionControllerProvider.notifier).goTo(s.groupIndex + 1);
    return;
  }
  if (!canAdvance(s, group)) return;
  unawaited(onNext(context, ref, s));
}

void _scheduleGroupAdvance(WidgetRef ref, int groupIndex) {
  Future<void>.delayed(const Duration(milliseconds: 1500), () {
    final current = ref.read(sessionControllerProvider);
    if (current?.phase == PracticePhase.ready &&
        current?.groupAudioRole == AudioRole.host &&
        current?.groupAutoAdvance == true &&
        current?.groupIndex == groupIndex &&
        current?.isLastGroup == false) {
      ref.read(sessionControllerProvider.notifier).next();
    }
  });
}

Future<void> _switchToOwnAudio(BuildContext context, WidgetRef ref) async {
  try {
    await ref
        .read(sessionControllerProvider.notifier)
        .setGroupAudioRole(AudioRole.own);
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không chuyển được audio: $error')),
      );
    }
  }
}

int unansweredCount(PracticeState s) => s.groups
    .expand((g) => g.questions.where((q) => s.answerOf(g.id, q.no) == null))
    .length;

/// Submit the whole session and reveal the result. Full exams always ask for
/// confirmation; ordinary sessions only warn when answers are still missing.
Future<void> submitSession(
  BuildContext context,
  WidgetRef ref,
  PracticeState s,
) async {
  final ctrl = ref.read(sessionControllerProvider.notifier);
  final unanswered = unansweredCount(s);
  if (s.isExam || unanswered > 0) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nộp bài?'),
        content: Text(
          unanswered > 0
              ? 'Còn $unanswered câu chưa trả lời, sẽ tính là sai.'
              : 'Bạn đã trả lời hết các câu. Sau khi nộp sẽ không sửa được nữa.',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Làm tiếp'),
          ),
          FilledButton(
            onPressed: () => ctx.pop(true),
            child: const Text('Nộp bài'),
          ),
        ],
      ),
    );
    if (ok != true) return;
  }
  await ctrl.finish();
}

Future<void> onNext(
  BuildContext context,
  WidgetRef ref,
  PracticeState s,
) async {
  final ctrl = ref.read(sessionControllerProvider.notifier);
  if (!s.isLastGroup) {
    if (s.section == ExamSection.listening &&
        !isContinuousListening(s) &&
        s.groupAudioRole != AudioRole.speaker &&
        s.groupAudioRole != AudioRole.host) {
      final group = s.currentGroup!;
      final missing = group.questions
          .where((q) => s.answerOf(group.id, q.no) == null)
          .length;
      if (missing > 0) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Qua câu tiếp?'),
            content: Text(
              'Còn $missing câu trong bộ này chưa trả lời. '
              'Listening theo đề không cho quay lại.',
            ),
            actions: [
              TextButton(
                onPressed: () => ctx.pop(false),
                child: const Text('Ở lại'),
              ),
              FilledButton(
                onPressed: () => ctx.pop(true),
                child: const Text('Qua tiếp'),
              ),
            ],
          ),
        );
        if (ok != true) return;
      }
    }
    ctrl.next();
    return;
  }
  await submitSession(context, ref, s);
}

/// Question-number map for full reading exams: jump directly to the group
/// containing any question and see which questions are still unanswered.
Future<void> showQuestionMap(
  BuildContext context,
  WidgetRef ref, {
  ContinuousListeningController? listening,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Consumer(
      builder: (context, ref, _) {
        Widget buildMap() {
          final s = ref.watch(sessionControllerProvider)!;
          final ctrl = ref.read(sessionControllerProvider.notifier);
          final entries = [
            for (final (groupIndex, g) in s.groups.indexed)
              for (final q in g.questions)
                (groupIndex: groupIndex, qno: q.no, groupId: g.id),
          ];
          final answered = s.answers.length;
          final scheme = Theme.of(context).colorScheme;

          return SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Bảng câu hỏi',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$answered/${s.totalQuestions} câu đã trả lời — chạm một số để nhảy tới.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final entry in entries)
                            _QuestionMapChip(
                              qno: entry.qno,
                              answered:
                                  s.answerOf(entry.groupId, entry.qno) != null,
                              current: entry.groupIndex == s.groupIndex,
                              playing:
                                  listening != null &&
                                  !listening.completed &&
                                  entry.groupIndex ==
                                      listening.playbackGroupIndex,
                              color: scheme.primary,
                              onTap: () {
                                ctrl.goTo(entry.groupIndex);
                                Navigator.of(context).pop();
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (listening == null) return buildMap();
        return AnimatedBuilder(
          animation: listening,
          builder: (_, _) => buildMap(),
        );
      },
    ),
  );
}

class _QuestionMapChip extends StatelessWidget {
  const _QuestionMapChip({
    required this.qno,
    required this.answered,
    required this.current,
    required this.color,
    required this.onTap,
    this.playing = false,
  });

  final int qno;
  final bool answered;
  final bool current;
  final bool playing;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final border = current
        ? color
        : playing
        ? scheme.tertiary
        : answered
        ? scheme.primary
        : scheme.outlineVariant;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: 48,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: answered ? scheme.primaryContainer : Colors.transparent,
          border: Border.all(color: border, width: current ? 2 : 1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '$qno',
              style: TextStyle(
                fontWeight: current || answered ? FontWeight.w700 : null,
                color: answered ? scheme.onPrimaryContainer : null,
              ),
            ),
            if (playing)
              Positioned(
                right: 2,
                top: 2,
                child: Icon(
                  Icons.headphones_outlined,
                  size: 11,
                  color: scheme.tertiary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Practice allows going back; listening test mode follows the real exam
/// (no going back). Reading exams and group rounds may revisit too.
bool _showBackNav(PracticeState s, QuestionGroup group, bool review) {
  final readingTest =
      s.isTest && (s.section == ExamSection.reading || group.part >= 5);
  final freeListeningNavigation =
      s.groupAudioRole == AudioRole.speaker ||
      s.groupAudioRole == AudioRole.host;
  return review ||
      readingTest ||
      freeListeningNavigation ||
      isContinuousListening(s) ||
      !s.isTest;
}

bool _canGoBack(PracticeState s, QuestionGroup group, bool review) =>
    s.groupIndex > 0 && _showBackNav(s, group, review);

({String label, IconData icon, VoidCallback? onPressed}) _primaryNav(
  BuildContext context,
  WidgetRef ref,
  PracticeState s,
  QuestionGroup group,
  bool review,
) {
  if (review) {
    return s.isLastGroup
        ? (label: 'Xong', icon: Icons.done, onPressed: () => context.pop())
        : (
            label: 'Tiếp',
            icon: Icons.arrow_forward,
            onPressed: () => ref
                .read(sessionControllerProvider.notifier)
                .goTo(s.groupIndex + 1),
          );
  }
  return (
    label: s.isLastGroup
        ? (s.isTest ? 'Nộp bài' : 'Kết thúc')
        : (s.groupAudioRole == AudioRole.host ? 'Tiếp ngay' : 'Tiếp theo'),
    icon: s.isLastGroup ? Icons.flag : Icons.arrow_forward,
    onPressed: canAdvance(s, group) ? () => onNext(context, ref, s) : null,
  );
}

Widget _compactAppBarIcon({
  required IconData icon,
  required String tooltip,
  required VoidCallback onPressed,
}) => IconButton(
  tooltip: tooltip,
  icon: Icon(icon, size: 18),
  onPressed: onPressed,
  padding: EdgeInsets.zero,
  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
  visualDensity: VisualDensity.compact,
);

class _NavBar extends ConsumerWidget {
  const _NavBar({required this.group, required this.review});

  final QuestionGroup group;
  final bool review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider)!;
    final ctrl = ref.read(sessionControllerProvider.notifier);
    final showBack = _showBackNav(s, group, review);
    final canBack = _canGoBack(s, group, review);
    final primary = _primaryNav(context, ref, s, group, review);
    final tokens = context.tokens;
    final unit = group.part <= 2 || group.part == 5 ? 'Câu' : 'Bài';

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final tight = constraints.maxWidth < 400;
            return Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                children: [
                  if (showBack)
                    SecondaryButton(
                      label: 'Trước',
                      icon: tight ? null : AppIcons.previous,
                      compact: true,
                      expand: false,
                      onPressed: canBack
                          ? () => ctrl.goTo(s.groupIndex - 1)
                          : null,
                    )
                  else
                    const SizedBox(width: 4),
                  if (!review && s.isExam && !s.isLastGroup) ...[
                    SizedBox(width: tight ? 4 : 8),
                    SecondaryButton(
                      label: 'Nộp',
                      compact: true,
                      expand: false,
                      tone: SecondaryButtonTone.accent,
                      onPressed: () => submitSession(context, ref, s),
                    ),
                  ],
                  Expanded(
                    child: Text(
                      '$unit ${s.groupIndex + 1}/${s.groups.length}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  PrimaryButton(
                    label: primary.label,
                    icon: tight ? null : primary.icon,
                    compact: true,
                    expand: false,
                    onPressed: primary.onPressed,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Test-mode time budget for reading, paced like the real exam
/// (75 min / 100 questions: P5 ≈ 22 s, P6 ≈ 30 s, P7 ≈ 60 s per question).
/// Listening has none: the audio sets the pace.
int? readingBudgetSec(PracticeState s) {
  if (s.section == ExamSection.reading) {
    final full = ExamSection.reading.budgetSec!;
    if (s.qStart == null) return full;
    return full * s.totalQuestions ~/ ExamSection.reading.expectedQuestions;
  }
  return switch (s.part) {
    5 => s.totalQuestions * 22,
    6 => s.totalQuestions * 30,
    7 => s.totalQuestions * 60,
    _ => null,
  };
}

/// mm:ss since [startedAt], or remaining of [budgetSec] (red when over).
class _ElapsedClock extends StatefulWidget {
  const _ElapsedClock({required this.startedAt, this.budgetSec});

  final DateTime startedAt;
  final int? budgetSec;

  @override
  State<_ElapsedClock> createState() => _ElapsedClockState();
}

class _ElapsedClockState extends State<_ElapsedClock> {
  late final Timer _timer;
  int _pausedSec = 0; // seconds spent waiting for audio to load

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (audioPending.value != null) _pausedSec++;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed =
        DateTime.now().difference(widget.startedAt).inSeconds - _pausedSec;
    final budget = widget.budgetSec;
    final secs = budget == null ? elapsed : budget - elapsed;
    final over = budget != null && secs < 0;
    final a = secs.abs();
    final text =
        '${over ? '-' : ''}${(a ~/ 60).toString().padLeft(2, '0')}:${(a % 60).toString().padLeft(2, '0')}';
    final color = over ? context.tokens.wrong : null;
    final tokens = context.tokens;
    return Center(
      child: Tooltip(
        message: budget == null
            ? 'Thời gian đã làm'
            : 'Thời gian còn lại (gợi ý theo đề thật)',
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: over ? tokens.wrongSoft : tokens.surface2,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: over ? tokens.wrongBorder : tokens.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                budget == null ? AppIcons.timer : Icons.hourglass_bottom,
                size: 14,
                color: color ?? tokens.text2,
              ),
              const SizedBox(width: 4),
              Text(
                text,
                style: TextStyle(
                  fontSize: 11,
                  color: color ?? tokens.text2,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showReportDialog(BuildContext context, QuestionGroup group) async {
  final sent = await showDialog<bool>(
    context: context,
    builder: (_) => _ReportDialog(group: group),
  );
  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã gửi, cảm ơn bạn!')));
  }
}

/// Owns its TextEditingController so it is disposed with the dialog state,
/// not while the dialog is still animating out (that crashed the app).
class _ReportDialog extends ConsumerStatefulWidget {
  const _ReportDialog({required this.group});

  final QuestionGroup group;

  @override
  ConsumerState<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends ConsumerState<_ReportDialog> {
  final _controller = TextEditingController();
  late int? _qno = widget.group.questions.length == 1
      ? widget.group.questions.first.no
      : null;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_controller.text.trim().isEmpty) return;
    try {
      await ref
          .read(reportRepositoryProvider)
          .create(
            uid: ref.read(authStateProvider).value!.uid,
            groupId: widget.group.id,
            questionNo: _qno,
            message: _controller.text.trim(),
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gửi không được: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    return AlertDialog(
      title: const Text('Báo lỗi câu hỏi'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (group.questions.length > 1)
            DropdownButtonFormField<int?>(
              initialValue: _qno,
              decoration: const InputDecoration(labelText: 'Câu'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Cả bộ')),
                for (final q in group.questions)
                  DropdownMenuItem(value: q.no, child: Text('Câu ${q.no}')),
              ],
              onChanged: (v) => setState(() => _qno = v),
            ),
          TextField(
            controller: _controller,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Sai đáp án, lỗi chính tả, audio lệch...',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Huỷ'),
        ),
        FilledButton(onPressed: _send, child: const Text('Gửi')),
      ],
    );
  }
}

class _GoHome extends StatelessWidget {
  const _GoHome();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: FilledButton(
        onPressed: () => context.go('/'),
        child: const Text('Về trang chủ'),
      ),
    ),
  );
}

class _ResumeOrHome extends ConsumerStatefulWidget {
  const _ResumeOrHome();

  @override
  ConsumerState<_ResumeOrHome> createState() => _ResumeOrHomeState();
}

class _ResumeOrHomeState extends ConsumerState<_ResumeOrHome> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final user = await ref.read(authStateProvider.future);
      if (user == null || !mounted) return; // router goes to login and back
      final ok = await ref.read(sessionControllerProvider.notifier).resume();
      if (!ok && mounted) context.go('/');
    });
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
