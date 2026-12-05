import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/practice_session.dart';
import '../../core/models/question_group.dart';
import '../../core/theme/app_theme.dart';
import 'audio_player_widget.dart';
import 'passage_widgets.dart';
import 'session_controller.dart';

/// Unified listening practice screen (P1–P4). Reading parts land in M5.
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key, required this.part});

  final int part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider);

    if (s == null || s.phase == PracticePhase.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (s.phase == PracticePhase.error) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(s.error ?? 'Lỗi không xác định', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: () => context.pop(), child: const Text('Quay lại')),
            ]),
          ),
        ),
      );
    }
    if (s.finished) {
      // Result is a separate route; replace once finished flag flips.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.pushReplacement('/result');
        }
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final group = s.currentGroup!;
    return Scaffold(
      appBar: AppBar(
        title: Text('Part $part · bộ ${s.groupIndex + 1}/${s.groups.length}'),
        actions: [
          TextButton(
            onPressed: () => _confirmQuit(context, ref),
            child: const Text('Thoát'),
          ),
        ],
      ),
      body: _GroupBody(key: ValueKey(group.id), group: group),
      bottomNavigationBar: _NextBar(group: group),
    );
  }

  Future<void> _confirmQuit(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thoát phiên luyện?'),
        content: const Text('Tiến độ phiên này sẽ không được lưu.'),
        actions: [
          TextButton(onPressed: () => ctx.pop(false), child: const Text('Ở lại')),
          FilledButton(onPressed: () => ctx.pop(true), child: const Text('Thoát')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      ref.read(sessionControllerProvider.notifier).reset();
      context.pop();
    }
  }
}

class _GroupBody extends ConsumerWidget {
  const _GroupBody({super.key, required this.group});

  final QuestionGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider)!;
    final testMode = s.mode == SessionMode.test;

    final media = <Widget>[
      if (group.imagePaths.isNotEmpty) _GroupImage(path: group.imagePaths.first),
      if (group.hasAudio)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: _AudioLoader(
              storagePath: group.audioPath!, limitOnePlay: testMode),
        ),
      for (final p in group.passages)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PassageCard(passage: p),
        ),
    ];
    final questionTiles = <Widget>[
      for (final q in group.questions) ...[
        _QuestionTile(group: group, question: q),
        const SizedBox(height: 16),
      ],
    ];

    // Wide layout: passages fixed on the left, questions scroll on the right.
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth >= 840 && group.passages.isNotEmpty) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: media),
            ),
            Expanded(
              child: ListView(
                  padding: const EdgeInsets.all(16), children: questionTiles),
            ),
          ],
        );
      }
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [...media, ...questionTiles],
      );
    });
  }
}

class _GroupImage extends ConsumerWidget {
  const _GroupImage({required this.path});

  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<String>(
      future: ref.read(groupRepositoryProvider).downloadUrl(path),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const AspectRatio(
              aspectRatio: 4 / 3,
              child: Center(child: CircularProgressIndicator()));
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(snap.data!, fit: BoxFit.contain),
        );
      },
    );
  }
}

class _AudioLoader extends ConsumerWidget {
  const _AudioLoader({required this.storagePath, required this.limitOnePlay});

  final String storagePath;
  final bool limitOnePlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<String>(
      future: ref.read(groupRepositoryProvider).downloadUrl(storagePath),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const LinearProgressIndicator();
        }
        return AudioPlayerWidget(url: snap.data!, limitOnePlay: limitOnePlay);
      },
    );
  }
}

class _QuestionTile extends ConsumerWidget {
  const _QuestionTile({required this.group, required this.question});

  final QuestionGroup group;
  final Question question;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider)!;
    final tokens = context.tokens;
    final key = SessionController.answerKey(group.id, question.no);
    final chosen = s.answers[key];
    final practice = s.mode == SessionMode.practice;
    final revealed = practice && chosen != null;

    // P1: 4 audio statements; P2: 3 responses — no printed text, letters only.
    final letters = group.part == 2
        ? const ['A', 'B', 'C']
        : question.options.isNotEmpty
            ? question.options.map((o) => o.key).toList()
            : const ['A', 'B', 'C', 'D'];
    final textOf = {for (final o in question.options) o.key: o.text};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (question.prompt.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('${question.no}. ${question.prompt}',
                style: Theme.of(context).textTheme.titleSmall),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Câu ${question.no}',
                style: Theme.of(context).textTheme.titleSmall),
          ),
        for (final letter in letters)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _OptionButton(
              letter: letter,
              text: textOf[letter],
              chosen: chosen == letter,
              state: !revealed
                  ? _OptionState.plain
                  : letter == question.answer
                      ? _OptionState.correct
                      : chosen == letter
                          ? _OptionState.wrong
                          : _OptionState.dimmed,
              correctColor: tokens.correct,
              wrongColor: tokens.wrong,
              onTap: chosen == null
                  ? () => ref
                      .read(sessionControllerProvider.notifier)
                      .answer(group.id, question.no, letter)
                  : null,
            ),
          ),
        if (revealed) ...[
          const SizedBox(height: 4),
          _FeedbackLine(correct: chosen == question.answer, question: question),
        ],
      ],
    );
  }
}

enum _OptionState { plain, correct, wrong, dimmed }

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.letter,
    required this.text,
    required this.chosen,
    required this.state,
    required this.correctColor,
    required this.wrongColor,
    this.onTap,
  });

  final String letter;
  final String? text;
  final bool chosen;
  final _OptionState state;
  final Color correctColor;
  final Color wrongColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, border, icon) = switch (state) {
      _OptionState.correct => (
          correctColor.withValues(alpha: 0.12),
          correctColor,
          Icon(Icons.check_circle, color: correctColor, size: 20),
        ),
      _OptionState.wrong => (
          wrongColor.withValues(alpha: 0.12),
          wrongColor,
          Icon(Icons.cancel, color: wrongColor, size: 20),
        ),
      _OptionState.dimmed => (
          Colors.transparent,
          scheme.outlineVariant,
          const SizedBox(width: 20),
        ),
      _OptionState.plain => (
          chosen ? scheme.primaryContainer : Colors.transparent,
          chosen ? scheme.primary : scheme.outlineVariant,
          const SizedBox(width: 20),
        ),
    };

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(children: [
          Text('($letter)', style: const TextStyle(fontWeight: FontWeight.w600)),
          if (text != null) ...[
            const SizedBox(width: 8),
            Expanded(child: Text(text!)),
          ] else
            const Spacer(),
          icon,
        ]),
      ),
    );
  }
}

class _FeedbackLine extends StatelessWidget {
  const _FeedbackLine({required this.correct, required this.question});

  final bool correct;
  final Question question;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(correct ? Icons.check_circle : Icons.cancel,
            size: 18, color: correct ? tokens.correct : tokens.wrong),
        const SizedBox(width: 6),
        Text(correct ? 'Chính xác!' : 'Sai — đáp án là (${question.answer})',
            style: TextStyle(
                color: correct ? tokens.correct : tokens.wrong,
                fontWeight: FontWeight.w600)),
      ]),
      if (question.explanationVi != null || question.explanation != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(question.explanationVi ?? question.explanation!,
              style: Theme.of(context).textTheme.bodySmall),
        ),
    ]);
  }
}

class _NextBar extends ConsumerWidget {
  const _NextBar({required this.group});

  final QuestionGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider)!;
    final allAnswered = group.questions
        .every((q) => s.answers.containsKey(SessionController.answerKey(group.id, q.no)));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton.icon(
          icon: Icon(s.isLastGroup ? Icons.flag : Icons.arrow_forward),
          label: Text(s.isLastGroup ? 'Kết thúc & xem kết quả' : 'Tiếp theo'),
          onPressed: allAnswered
              ? () => ref.read(sessionControllerProvider.notifier).next()
              : null,
        ),
      ),
    );
  }
}
