import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import 'session_controller.dart';

/// Score summary after a finished session, with per-question review.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider);
    if (s == null || !s.finished) {
      return Scaffold(
        body: Center(
          child: FilledButton(
              onPressed: () => context.go('/'), child: const Text('Về trang chủ')),
        ),
      );
    }

    final total = s.totalQuestions;
    final correct = s.correctCount;
    final pct = total == 0 ? 0 : (correct * 100 / total).round();
    final duration = DateTime.now().difference(s.startedAt!);

    return Scaffold(
      appBar: AppBar(title: Text('Kết quả Part ${s.part}'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Text('$pct%',
                    style: Theme.of(context)
                        .textTheme
                        .displayMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Text('$correct/$total câu đúng · ${duration.inMinutes}p${duration.inSeconds % 60}s',
                    style: Theme.of(context).textTheme.bodyLarge),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Text('Chi tiết', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final g in s.groups)
            for (final q in g.questions) ...[
              _ReviewRow(groupId: g.id, qno: q.no, answer: q.answer),
              const Divider(height: 1),
            ],
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.home),
            label: const Text('Về trang chủ'),
            onPressed: () {
              ref.read(sessionControllerProvider.notifier).reset();
              context.go('/');
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.replay),
            label: const Text('Luyện phiên mới'),
            onPressed: () {
              ref.read(sessionControllerProvider.notifier).reset();
              context.go('/');
            },
          ),
        ],
      ),
    );
  }
}

class _ReviewRow extends ConsumerWidget {
  const _ReviewRow({required this.groupId, required this.qno, required this.answer});

  final String groupId;
  final int qno;
  final String answer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider)!;
    final tokens = context.tokens;
    final key = SessionController.answerKey(groupId, qno);
    final chosen = s.answers[key];
    final ok = chosen == answer;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Icon(ok ? Icons.check_circle : Icons.cancel,
            size: 18, color: ok ? tokens.correct : tokens.wrong),
        const SizedBox(width: 8),
        Text('Câu $qno', style: const TextStyle(fontWeight: FontWeight.w600)),
        const Spacer(),
        Text('chọn ${chosen ?? "—"} · đáp án $answer',
            style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}
