import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/question_group.dart';
import '../core/theme/app_theme.dart';
import '../features/practice/audio_player_widget.dart';
import '../features/practice/group_view.dart';
import '../features/practice/passage_widgets.dart';
import 'admin_providers.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.dense = false});

  final GroupStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, color) = switch (status) {
      GroupStatus.draft => ('draft', scheme.outline),
      GroupStatus.review => ('review', context.tokens.reading),
      GroupStatus.published => ('published', context.tokens.correct),
      GroupStatus.archived => ('archived', context.tokens.wrong),
    };
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 6 : 8,
        vertical: dense ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class ExplanationStatusChip extends StatelessWidget {
  const ExplanationStatusChip({
    super.key,
    required this.status,
    this.dense = false,
  });

  final ExplanationStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, color) = switch (status) {
      ExplanationStatus.none => ('explanation none', scheme.outline),
      ExplanationStatus.draft => ('explanation draft', const Color(0xFFD97706)),
      ExplanationStatus.reviewed => (
        'explanation reviewed',
        context.tokens.correct,
      ),
    };
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 6 : 8,
        vertical: dense ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class PartChip extends StatelessWidget {
  const PartChip({super.key, required this.part});

  final int part;

  @override
  Widget build(BuildContext context) {
    final color = part <= 4 ? context.tokens.listening : context.tokens.reading;
    return Chip(
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color.withValues(alpha: 0.35)),
      backgroundColor: color.withValues(alpha: 0.10),
      label: Text('P$part'),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w700),
    );
  }
}

/// Resolve a Storage path once, then render the shared learner audio player.
class StorageAudioPlayer extends ConsumerStatefulWidget {
  const StorageAudioPlayer({super.key, required this.storagePath});

  final String storagePath;

  @override
  ConsumerState<StorageAudioPlayer> createState() => _StorageAudioPlayerState();
}

class _StorageAudioPlayerState extends ConsumerState<StorageAudioPlayer> {
  late Future<String> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(StorageAudioPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.storagePath != widget.storagePath) _load();
  }

  void _load() {
    _future = ref.read(adminRepositoryProvider).downloadUrl(widget.storagePath);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _future,
      builder: (_, snap) {
        if (snap.hasError) {
          return const Row(
            children: [
              Icon(Icons.error_outline),
              SizedBox(width: 8),
              Text('Không tải được audio'),
            ],
          );
        }
        if (!snap.hasData) return const LinearProgressIndicator();
        return AudioPlayerWidget(url: snap.data!, deferLoad: true);
      },
    );
  }
}

/// Read-only approximation of the learner UI, used beside the admin editor.
class AdminGroupPreview extends StatelessWidget {
  const AdminGroupPreview({super.key, required this.group});

  final QuestionGroup group;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final transcriptEn = group.transcript?.trim() ?? '';
    final transcriptVi = group.transcriptVi?.trim() ?? '';
    final children = <Widget>[
      if (group.audioPath?.isNotEmpty ?? false) ...[
        StorageAudioPlayer(
          key: ValueKey('preview-audio-${group.audioPath}'),
          storagePath: group.audioPath!,
        ),
        const SizedBox(height: 12),
      ],
      for (final path in group.imagePaths) ...[
        GroupImage(path: path),
        const SizedBox(height: 12),
      ],
      for (final passage in group.passages) ...[
        PassageCard(passage: passage),
        const SizedBox(height: 12),
      ],
      for (final q in group.questions) ...[
        _PreviewQuestion(group: group, question: q),
        const SizedBox(height: 16),
      ],
      if (transcriptEn.isNotEmpty || transcriptVi.isNotEmpty)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (transcriptEn.isNotEmpty) ...[
                  Text(
                    'Transcript EN',
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(color: scheme.primary),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    transcriptEn,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(height: 1.55),
                  ),
                ],
                if (transcriptEn.isNotEmpty && transcriptVi.isNotEmpty)
                  const Divider(height: 24),
                if (transcriptVi.isNotEmpty) ...[
                  Text(
                    'Transcript VI',
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(color: scheme.primary),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    transcriptVi,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(height: 1.55),
                  ),
                ],
              ],
            ),
          ),
        ),
    ];
    return ListView(padding: const EdgeInsets.all(16), children: children);
  }
}

class _PreviewQuestion extends StatelessWidget {
  const _PreviewQuestion({required this.group, required this.question});

  final QuestionGroup group;
  final Question question;

  @override
  Widget build(BuildContext context) {
    final letters = question.options.isNotEmpty
        ? [for (final o in question.options) o.key]
        : group.part == 2
        ? const ['A', 'B', 'C']
        : const ['A', 'B', 'C', 'D'];
    final textOf = {for (final o in question.options) o.key: o.text};
    final explanation = question.explanationVi ?? question.explanation;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            question.prompt.isNotEmpty
                ? '${question.no}. ${question.prompt}'
                : 'Câu ${question.no}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          for (final letter in letters)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: OptionButton(
                letter: letter,
                text: textOf[letter] ?? '',
                chosen: false,
                state: letter == question.answer
                    ? OptionState.correct
                    : OptionState.dimmed,
              ),
            ),
          if (explanation != null && explanation.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                explanation,
                style: Theme.of(context).textTheme.bodySmall,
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
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${v.word}: ${v.meaningVi}'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
