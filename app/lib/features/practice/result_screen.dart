import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/exam.dart';
import '../../core/models/practice_session.dart';
import '../../core/models/question_stats.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/ui/app_buttons.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/responsive.dart';
import 'session_controller.dart';

/// Blue Study score summary after a finished session.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionControllerProvider);
    if (s == null || !s.finished) {
      return Scaffold(
        body: Center(
          child: PrimaryButton(
            label: 'Về trang chủ',
            expand: false,
            onPressed: () => context.go('/'),
          ),
        ),
      );
    }

    final ctrl = ref.read(sessionControllerProvider.notifier);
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
    final partLabel = s.isExam
        ? '${s.section!.label} · ${s.examLabel}'
        : 'Part ${s.part} · ${_partName(s.part)}';
    final detail = _ResultDetail(
      session: s,
      stats: stats,
      onOpenQuestion: (index) {
        ctrl.goTo(index);
        context.push('/review/${s.part}');
      },
    );
    final actions = _ResultActions(
      session: s,
      wrongQuestionCount: wrongQuestionCount,
      hasWrongGroups: wrongGroups.isNotEmpty,
    );

    return Scaffold(
      backgroundColor: context.tokens.bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 62,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kết quả · $modeLabel',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 2),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Về trang chủ',
            onPressed: () {
              ctrl.reset();
              context.go('/');
            },
            icon: const Icon(AppIcons.home),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final left = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ResultHero(
                    pct: pct,
                    correct: correct,
                    total: total,
                    durationSec: s.durationSec,
                    modeLabel: modeLabel,
                    partLabel: partLabel,
                    saveFailed: s.saveFailed,
                    savedOffline: s.savedOffline,
                  ),
                  const SizedBox(height: 10),
                  _ResultStats(session: s),
                  if (s.isExam) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final part in outcomeParts)
                          _MiniPill(
                            label:
                                'P$part: ${outcomes[part]!.correct}/${outcomes[part]!.total}',
                            icon: part <= 4 ? AppIcons.audio : AppIcons.reading,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  actions,
                ],
              );
              if (!wide) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
                  children: [left, const SizedBox(height: 18), detail],
                );
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 90, child: left),
                    const SizedBox(width: 26),
                    Expanded(flex: 110, child: detail),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  static String _partName(int part) => switch (part) {
    1 => 'Photographs',
    2 => 'Question–Response',
    3 => 'Conversations',
    4 => 'Talks',
    5 => 'Incomplete Sentences',
    6 => 'Text Completion',
    _ => 'Reading',
  };
}

class _ResultHero extends StatelessWidget {
  const _ResultHero({
    required this.pct,
    required this.correct,
    required this.total,
    required this.durationSec,
    required this.modeLabel,
    required this.partLabel,
    required this.saveFailed,
    required this.savedOffline,
  });

  final int pct;
  final int correct;
  final int total;
  final int durationSec;
  final String modeLabel;
  final String partLabel;
  final bool saveFailed;
  final bool savedOffline;

  String get _praise => pct >= 90
      ? 'Xuất sắc!'
      : pct >= 70
      ? 'Bạn làm tốt lắm!'
      : pct >= 50
      ? 'Đang tiến bộ!'
      : 'Cố lên, luyện lại nhé!';

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    return AppCard(
      radius: 22,
      padding: EdgeInsets.all(isWideLayout(context) ? 22 : 17),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ScoreRing(pct: pct, size: isWideLayout(context) ? 132 : 108),
          const SizedBox(width: 17),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  partLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelSmall?.copyWith(letterSpacing: 0.7),
                ),
                const SizedBox(height: 4),
                Text(_praise, style: tt.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  '$correct/$total câu đúng · ${_fmtDuration(durationSec)} · $modeLabel',
                  style: tt.bodySmall,
                ),
                if (saveFailed)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      'Không lưu được kết quả (mất mạng?)',
                      style: tt.bodySmall?.copyWith(color: tokens.wrong),
                    ),
                  ),
                if (savedOffline)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      'Đã lưu trên máy · sẽ tự đồng bộ khi có mạng.',
                      style: tt.bodySmall?.copyWith(color: tokens.correct),
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MiniPill(
                      icon: Icons.check_circle,
                      label: '$correct đúng',
                      color: tokens.correct,
                    ),
                    _MiniPill(
                      icon: Icons.cancel,
                      label: '${total - correct} sai',
                      color: tokens.wrong,
                    ),
                    _MiniPill(
                      icon: AppIcons.timer,
                      label: _fmtDuration(durationSec),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultStats extends StatelessWidget {
  const _ResultStats({required this.session});

  final PracticeState session;

  @override
  Widget build(BuildContext context) {
    final correct = session.correctCount;
    final wrong = session.totalQuestions - correct;
    final avg = session.totalQuestions == 0
        ? 0
        : session.durationSec / session.totalQuestions;
    return Row(
      children: [
        Expanded(
          child: _ResultStat(
            value: '$correct',
            label: 'Câu đúng',
            color: context.tokens.correct,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ResultStat(
            value: '$wrong',
            label: 'Câu sai',
            color: context.tokens.wrong,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ResultStat(
            value: '${avg.round()}s',
            label: 'Trung bình / câu',
          ),
        ),
      ],
    );
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({required this.value, required this.label, this.color});

  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: color),
          ),
          const SizedBox(height: 3),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _ResultDetail extends StatelessWidget {
  const _ResultDetail({
    required this.session,
    required this.stats,
    required this.onOpenQuestion,
  });

  final PracticeState session;
  final Map<String, QuestionStat> stats;
  final ValueChanged<int> onOpenQuestion;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Chi tiết — chạm để xem lại', style: tt.titleMedium),
            ),
            Text('${session.totalQuestions} câu', style: tt.labelSmall),
          ],
        ),
        const SizedBox(height: 9),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final (i, g) in session.groups.indexed)
              for (final q in g.questions)
                _QuestionChip(
                  qno: q.no,
                  ok: session.answerOf(g.id, q.no) == q.answer,
                  band: stats[questionStatKey(g.id, q.no)]?.band,
                  onTap: () => onOpenQuestion(i),
                ),
          ],
        ),
      ],
    );
  }
}

class _ResultActions extends ConsumerWidget {
  const _ResultActions({
    required this.session,
    required this.wrongQuestionCount,
    required this.hasWrongGroups,
  });

  final PracticeState session;
  final int wrongQuestionCount;
  final bool hasWrongGroups;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(sessionControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (session.studyGroupId != null && session.roundId != null) ...[
          PrimaryButton(
            label: 'Kết quả nhóm',
            icon: AppIcons.groups,
            onPressed: () => context.go(
              '/groups/${session.studyGroupId}/rounds/${session.roundId}',
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (session.isExam && session.studyGroupId == null) ...[
          SecondaryButton(
            label: 'Bảng xếp hạng',
            icon: AppIcons.leaderboard,
            tone: SecondaryButtonTone.accent,
            onPressed: () => context.push(
              '/leaderboard/${session.testId}/${session.section!.name}',
            ),
          ),
          const SizedBox(height: 8),
        ],
        PrimaryButton(
          label: 'Xem lại',
          icon: AppIcons.history,
          onPressed: () {
            ctrl.goTo(0);
            context.push('/review/${session.part}');
          },
        ),
        if (hasWrongGroups) ...[
          const SizedBox(height: 8),
          SecondaryButton(
            label: 'Làm lại câu sai ($wrongQuestionCount câu)',
            icon: Icons.replay_rounded,
            tone: SecondaryButtonTone.accent,
            onPressed: () {
              ctrl.start(
                part: session.part,
                mode: SessionMode.practice,
                count: session.wrongGroups.length,
                source: SessionSource.wrong,
                groups: session.wrongGroups,
              );
              context.pushReplacement('/practice/${session.part}');
            },
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Phiên mới',
                icon: AppIcons.spark,
                compact: true,
                onPressed: () {
                  final part = session.part;
                  final exam = session.section;
                  ctrl.reset();
                  context.go(
                    exam == null ? '/?setup=$part' : '/?exam=${exam.name}',
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SecondaryButton(
                label: 'Trang chủ',
                icon: AppIcons.home,
                compact: true,
                onPressed: () {
                  ctrl.reset();
                  context.go('/');
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label, this.icon, this.color});

  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color ?? tokens.text3),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tokens.text2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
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
    final shortBand = switch (band) {
      DifficultyBand.easy => 'Dễ',
      DifficultyBand.medium => 'TB',
      DifficultyBand.hard => 'Khó',
      null => '',
    };
    final bandText = band == null ? '' : ' · độ khó: ${band!.label}';
    return Tooltip(
      message: (ok ? 'Câu $qno đúng' : 'Câu $qno sai') + bandText,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          width: 58,
          height: 50,
          decoration: BoxDecoration(
            color: ok ? tokens.correctSoft : tokens.wrongSoft,
            border: Border.all(
              color: ok ? tokens.correctBorder : tokens.wrongBorder,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    ok ? Icons.check_rounded : Icons.close_rounded,
                    size: 14,
                    color: color,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '$qno',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: color,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              if (bandColor != null)
                Text(
                  shortBand,
                  style: TextStyle(
                    fontSize: 9,
                    color: ok ? bandColor : tokens.wrong,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated circular accuracy ring used by Result and Home hero.
class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.pct, this.size = 112});

  final int pct;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = pct >= 70
        ? tokens.correct
        : pct >= 45
        ? tokens.reading
        : tokens.wrong;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: pct / 100),
        duration: AppMotion.score,
        curve: AppMotion.easeOut,
        builder: (context, value, _) => CustomPaint(
          painter: _ScoreRingPainter(
            progress: value,
            color: color,
            track: tokens.surface2,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$pct%',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: size * 0.23,
                    height: 1,
                  ),
                ),
                Text('đúng', style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final stroke = size.width * 0.082;
    final radius = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final valuePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      valuePaint,
    );
  }

  @override
  bool shouldRepaint(_ScoreRingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

String _fmtDuration(int seconds) {
  final m = seconds ~/ 60;
  final sec = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
}
