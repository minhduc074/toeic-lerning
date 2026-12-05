import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/question_group.dart';
import '../../core/theme/app_theme.dart';
import 'audio_player_widget.dart';
import 'passage_widgets.dart';
import 'session_controller.dart';

/// Renders one question group for practice, test or review.
/// Layout depends on the part (DESIGN §8.3).
class GroupView extends ConsumerWidget {
  const GroupView({super.key, required this.group, this.review = false});

  final QuestionGroup group;

  /// Post-session review: everything revealed, no answering.
  final bool review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider)!;
    final revealAll = review || (!s.isTest && s.groupAnswered(group));

    final questions = [
      for (final q in group.questions) ...[
        QuestionTile(group: group, question: q, review: review),
        const SizedBox(height: 16),
      ],
      if (revealAll && (group.transcript?.isNotEmpty ?? false))
        _Transcript(text: group.transcript!),
    ];
    final images = [
      for (final p in group.imagePaths)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GroupImage(path: p),
        ),
    ];

    if (group.hasAudio) {
      // Listening: player pinned on top, content scrolls underneath.
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: _AudioLoader(
              key: ValueKey('${group.id}-${review ? 'r' : 'p'}'),
              storagePath: group.audioPath!,
              limitOnePlay: s.isTest && !review,
            ),
          ),
          Expanded(
            child: _Constrained(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [...images, ...questions],
              ),
            ),
          ),
        ],
      );
    }

    final passages = [
      for (final p in group.passages)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PassageCard(passage: p),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 840 && passages.isNotEmpty) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [...images, ...passages],
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: questions,
                ),
              ),
            ],
          );
        }
        return _Constrained(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [...images, ...passages, ...questions],
          ),
        );
      },
    );
  }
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

class _Transcript extends StatelessWidget {
  const _Transcript({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.subject),
        title: const Text('Transcript'),
        shape: const Border(),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          SelectableText(
            text,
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
    return FutureBuilder<String>(
      future: ref.read(groupRepositoryProvider).downloadUrl(path),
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
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: InteractiveViewer(
            maxScale: 4,
            child: Image.network(snap.data!, fit: BoxFit.contain),
          ),
        );
      },
    );
  }
}

class _AudioLoader extends ConsumerWidget {
  const _AudioLoader({
    super.key,
    required this.storagePath,
    required this.limitOnePlay,
  });

  final String storagePath;
  final bool limitOnePlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<String>(
      future: ref.read(groupRepositoryProvider).downloadUrl(storagePath),
      builder: (_, snap) {
        if (snap.hasError) {
          return const Text('Không tải được audio');
        }
        if (!snap.hasData) return const LinearProgressIndicator();
        return AudioPlayerWidget(url: snap.data!, limitOnePlay: limitOnePlay);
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
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            question.prompt.isNotEmpty
                ? '${question.no}. ${question.prompt}'
                : 'Câu ${question.no}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        for (final letter in letters)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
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
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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

class FeedbackLine extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final color = correct ? correctColor : wrongColor;
    final label = correct
        ? 'Chính xác!'
        : unanswered
        ? 'Chưa trả lời — đáp án là (${question.answer})'
        : 'Sai — đáp án là (${question.answer})';
    final explanation = question.explanationVi ?? question.explanation;
    return Column(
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
            Flexible(
              child: Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ),
          ],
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
    );
  }
}
