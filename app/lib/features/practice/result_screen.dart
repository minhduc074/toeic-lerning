import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/exam.dart';
import '../../core/models/practice_session.dart';
import '../../core/models/question_stats.dart';
import '../../core/theme/app_theme.dart';
import 'session_controller.dart';

/// Score summary after a finished session: score, time, ✓/✗ grid,
/// review, retry wrong, new session (DESIGN §8.3).
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider);
    if (s == null || !s.finished) {
      return Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => context.go('/'),
            child: const Text('Về trang chủ'),
          ),
        ),
      );
    }

    final ctrl = ref.read(sessionControllerProvider.notifier);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final total = s.totalQuestions;
    final correct = s.correctCount;
    final pct = total == 0 ? 0 : (correct * 100 / total).round();
    final wrongGroups = s.wrongGroups;
    final outcomes = outcomesByPart(s.groups, s.answers);
    final outcomeParts = outcomes.keys.toList()..sort();
    final wrongQuestionCount = outcomes.values.fold(
      0,
      (sum, outcome) => sum + outcome.wrongQuestionKeys.length,
    );
    final statKeys = [
      for (final g in s.groups)
        for (final q in g.questions) questionStatKey(g.id, q.no),
    ];
    final stats =
        ref.watch(questionStatsProvider(statKeys.join(','))).value ??
        const <String, QuestionStat>{};
    final title = s.studyGroupId != null
        ? 'Kết quả bài nhóm · ${s.examLabel}'
        : s.isExam
        ? 'Kết quả ${s.section!.label} · ${s.examLabel}'
        : 'Kết quả Part ${s.part}';
    final modeLabel = s.isExam
        ? s.studyGroupId != null
              ? 'Làm bài nhóm'
              : 'Làm theo đề'
        : s.mode == SessionMode.test
        ? 'Thi thử'
        : 'Luyện tập';

    return Scaffold(
      appBar: AppBar(title: Text(title), automaticallyImplyLeading: false),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        '$pct%',
                        style: text.displayMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: pct >= 70 ? tokens.correct : null,
                        ),
                      ),
                      Text(
                        '$correct/$total câu đúng · '
                        '${s.durationSec ~/ 60}p${s.durationSec % 60}s · '
                        '$modeLabel',
                        style: text.bodyLarge,
                      ),
                      if (s.saveFailed)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Không lưu được kết quả (mất mạng?)',
                            style: text.bodySmall?.copyWith(
                              color: tokens.wrong,
                            ),
                          ),
                        ),
                      if (s.savedOffline)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Đã lưu trên máy · sẽ tự đồng bộ khi có mạng.',
                            style: text.bodySmall?.copyWith(
                              color: tokens.correct,
                            ),
                          ),
                        ),
                      if (s.isExam) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final part in outcomeParts)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  'P$part: ${outcomes[part]!.correct}/${outcomes[part]!.total}',
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Chi tiết — chạm để xem lại', style: text.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (i, g) in s.groups.indexed)
                    for (final q in g.questions)
                      _QuestionChip(
                        qno: q.no,
                        ok: s.answerOf(g.id, q.no) == q.answer,
                        band: stats[questionStatKey(g.id, q.no)]?.band,
                        onTap: () {
                          ctrl.goTo(i);
                          context.push('/review/${s.part}');
                        },
                      ),
                ],
              ),
              const SizedBox(height: 24),
              if (s.studyGroupId != null && s.roundId != null) ...[
                FilledButton.icon(
                  icon: const Icon(Icons.groups_2_outlined),
                  label: const Text('Kết quả nhóm'),
                  onPressed: () => context.go(
                    '/groups/${s.studyGroupId}/rounds/${s.roundId}',
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (s.isExam && s.studyGroupId == null) ...[
                OutlinedButton.icon(
                  icon: const Icon(Icons.leaderboard_outlined),
                  label: const Text('Bảng xếp hạng'),
                  onPressed: () => context.push(
                    '/leaderboard/${s.testId}/${s.section!.name}',
                  ),
                ),
                const SizedBox(height: 8),
              ],
              FilledButton.icon(
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Xem lại'),
                onPressed: () {
                  ctrl.goTo(0);
                  context.push('/review/${s.part}');
                },
              ),
              if (wrongGroups.isNotEmpty) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.replay),
                  label: Text('Làm lại câu sai ($wrongQuestionCount câu)'),
                  onPressed: () {
                    ctrl.start(
                      part: s.part,
                      mode: SessionMode.practice,
                      count: wrongGroups.length,
                      source: SessionSource.wrong,
                      groups: wrongGroups,
                    );
                    context.pushReplacement('/practice/${s.part}');
                  },
                ),
              ],
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Phiên mới'),
                onPressed: () {
                  final part = s.part;
                  final exam = s.section;
                  ctrl.reset();
                  context.go(
                    exam == null ? '/?setup=$part' : '/?exam=${exam.name}',
                  );
                },
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                icon: const Icon(Icons.home_outlined),
                label: const Text('Về trang chủ'),
                onPressed: () {
                  ctrl.reset();
                  context.go('/');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuestionChip extends StatelessWidget {
  const _QuestionChip({
    required this.qno,
    required this.ok,
    required this.band,
    required this.onTap,
  });

  final int qno;
  final bool ok;
  final DifficultyBand? band;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = ok ? tokens.correct : tokens.wrong;
    final bandColor = switch (band) {
      DifficultyBand.easy => tokens.correct,
      DifficultyBand.medium => tokens.reading,
      DifficultyBand.hard => tokens.wrong,
      null => null,
    };
    final bandText = band == null ? '' : ' · độ khó: ${band!.label}';
    return Tooltip(
      message: (ok ? 'Câu $qno đúng' : 'Câu $qno sai') + bandText,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          width: 64,
          height: 48,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(ok ? Icons.check : Icons.close, size: 16, color: color),
                  const SizedBox(width: 2),
                  Text(
                    '$qno',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              if (bandColor != null)
                Text(
                  band!.label,
                  style: TextStyle(fontSize: 10, color: bandColor),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
