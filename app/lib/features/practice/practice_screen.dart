import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/question_group.dart';
import '../../core/theme/app_theme.dart';
import 'audio_player_widget.dart';
import 'group_view.dart';
import 'session_controller.dart';

/// Practice / test screen for every part. With [review] it walks the
/// finished session with all answers revealed.
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key, required this.part, this.review = false});

  final int part;
  final bool review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider);

    if (s == null) {
      // e.g. web reload on /practice/3: nothing in memory → back home
      return Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => context.go('/'),
            child: const Text('Về trang chủ'),
          ),
        ),
      );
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
    final accent = part <= 4
        ? context.tokens.listening
        : context.tokens.reading;
    return _Shortcuts(
      group: group,
      review: review,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: review ? 'Đóng' : 'Thoát',
            icon: const Icon(Icons.close),
            onPressed: () =>
                review ? context.pop() : _confirmQuit(context, ref),
          ),
          title: Text(
            '${review ? 'Xem lại · ' : ''}Part $part · '
            '${part <= 2 || part == 5 ? 'Câu' : 'Bộ'} ${s.groupIndex + 1}/${s.groups.length}',
          ),
          actions: [
            if (!review) _ElapsedClock(startedAt: s.startedAt!),
            IconButton(
              tooltip: 'Báo lỗi câu hỏi',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => showReportDialog(context, ref, group),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(
              value:
                  (s.groupIndex + (s.groupAnswered(group) ? 1 : 0)) /
                  s.groups.length,
              color: accent,
              backgroundColor: accent.withValues(alpha: 0.15),
            ),
          ),
        ),
        body: GroupView(
          key: ValueKey('${group.id}-$review'),
          group: group,
          review: review,
        ),
        bottomNavigationBar: _NavBar(group: group, review: review),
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
}

/// Web/desktop keys (DESIGN §8.3): 1–4 / A–D choose for the first
/// unanswered question, Space play/pause, ←/→ seek 5 s, Enter next.
class _Shortcuts extends ConsumerWidget {
  const _Shortcuts({
    required this.group,
    required this.review,
    required this.child,
  });

  final QuestionGroup group;
  final bool review;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final ctrl = ref.read(sessionControllerProvider.notifier);
        final s = ref.read(sessionControllerProvider);
        if (s == null) return KeyEventResult.ignored;
        final key = event.logicalKey;
        final audio = activeAudio.value;

        if (key == LogicalKeyboardKey.space && audio != null) {
          audio.toggle();
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowRight) {
          final back = key == LogicalKeyboardKey.arrowLeft;
          if (audio != null && audio.canSeek) {
            audio.seekBy(Duration(seconds: back ? -5 : 5));
          } else if (review) {
            ctrl.goTo(s.groupIndex + (back ? -1 : 1));
          }
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) {
          if (review) {
            ctrl.goTo(s.groupIndex + 1);
          } else if (canAdvance(s, group)) {
            onNext(context, ref, s);
          }
          return KeyEventResult.handled;
        }
        if (review) return KeyEventResult.ignored;

        final label = key.keyLabel.toUpperCase();
        final letter = switch (label) {
          '1' || 'A' => 'A',
          '2' || 'B' => 'B',
          '3' || 'C' => 'C',
          '4' || 'D' => 'D',
          _ => null,
        };
        if (letter == null) return KeyEventResult.ignored;
        final target = group.questions
            .where((q) => s.answerOf(group.id, q.no) == null)
            .firstOrNull;
        if (target != null && optionLetters(group, target).contains(letter)) {
          ctrl.answer(group.id, target.no, letter);
        }
        return KeyEventResult.handled;
      },
      child: child,
    );
  }
}

/// Practice needs every question answered before moving on; test mode can
/// skip (unanswered counts as wrong).
bool canAdvance(PracticeState s, QuestionGroup group) =>
    s.isTest || s.groupAnswered(group);

Future<void> onNext(
  BuildContext context,
  WidgetRef ref,
  PracticeState s,
) async {
  final ctrl = ref.read(sessionControllerProvider.notifier);
  if (!s.isLastGroup) {
    ctrl.next();
    return;
  }
  final unanswered = s.groups
      .expand((g) => g.questions.where((q) => s.answerOf(g.id, q.no) == null))
      .length;
  if (unanswered > 0) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nộp bài?'),
        content: Text('Còn $unanswered câu chưa trả lời, sẽ tính là sai.'),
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
  ctrl.next();
}

class _NavBar extends ConsumerWidget {
  const _NavBar({required this.group, required this.review});

  final QuestionGroup group;
  final bool review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider)!;
    final ctrl = ref.read(sessionControllerProvider.notifier);
    // Listening test mode follows the real exam: no going back.
    final canBack = s.groupIndex > 0 && (review || (s.isTest && s.part >= 5));

    final Widget primary;
    if (review) {
      primary = s.isLastGroup
          ? FilledButton.icon(
              icon: const Icon(Icons.done),
              label: const Text('Xong'),
              onPressed: () => context.pop(),
            )
          : FilledButton.icon(
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Tiếp'),
              onPressed: () => ctrl.goTo(s.groupIndex + 1),
            );
    } else {
      primary = FilledButton.icon(
        icon: Icon(s.isLastGroup ? Icons.flag : Icons.arrow_forward),
        label: Text(
          s.isLastGroup
              ? (s.isTest ? 'Nộp bài' : 'Kết thúc & xem kết quả')
              : 'Tiếp theo',
        ),
        onPressed: canAdvance(s, group) ? () => onNext(context, ref, s) : null,
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            if (review || (s.isTest && s.part >= 5)) ...[
              IconButton.outlined(
                tooltip: 'Trước',
                icon: const Icon(Icons.arrow_back),
                onPressed: canBack ? () => ctrl.goTo(s.groupIndex - 1) : null,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(child: primary),
          ],
        ),
      ),
    );
  }
}

/// mm:ss since [startedAt], ticking every second.
class _ElapsedClock extends StatefulWidget {
  const _ElapsedClock({required this.startedAt});

  final DateTime startedAt;

  @override
  State<_ElapsedClock> createState() => _ElapsedClockState();
}

class _ElapsedClockState extends State<_ElapsedClock> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.now().difference(widget.startedAt);
    final text =
        '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.timer_outlined, size: 18),
            const SizedBox(width: 4),
            Text(
              text,
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showReportDialog(
  BuildContext context,
  WidgetRef ref,
  QuestionGroup group,
) async {
  final controller = TextEditingController();
  int? qno = group.questions.length == 1 ? group.questions.first.no : null;
  final sent = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Báo lỗi câu hỏi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (group.questions.length > 1)
              DropdownButtonFormField<int?>(
                initialValue: qno,
                decoration: const InputDecoration(labelText: 'Câu'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Cả bộ')),
                  for (final q in group.questions)
                    DropdownMenuItem(value: q.no, child: Text('Câu ${q.no}')),
                ],
                onChanged: (v) => setState(() => qno = v),
              ),
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Sai đáp án, lỗi chính tả, audio lệch...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => ctx.pop(false), child: const Text('Huỷ')),
          FilledButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              await ref
                  .read(reportRepositoryProvider)
                  .create(
                    uid: ref.read(authStateProvider).value!.uid,
                    groupId: group.id,
                    questionNo: qno,
                    message: controller.text.trim(),
                  );
              if (ctx.mounted) ctx.pop(true);
            },
            child: const Text('Gửi'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã gửi, cảm ơn bạn!')));
  }
}
