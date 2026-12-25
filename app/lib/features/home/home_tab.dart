import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/progress_repository.dart';
import '../../core/models/app_user.dart';
import '../../core/models/exam.dart';
import '../../core/models/practice_session.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/blue_study_theme.dart';
import '../../core/ui/app_badges.dart';
import '../../core/ui/app_buttons.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/part_accent.dart';
import '../../core/ui/responsive.dart';
import '../practice/session_controller.dart';
import '../practice/session_store.dart';
import '../practice/setup_sheet.dart';
import 'home_providers.dart';

/// Home keeps only the four Blue Study blocks: Today, resume, this week and
/// recent sessions. Everything else lives in its own tab.
class HomeTab extends ConsumerStatefulWidget {
  const HomeTab({super.key, this.setupPart});

  final int? setupPart;

  @override
  ConsumerState<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends ConsumerState<HomeTab> {
  bool _setupOpened = false;

  @override
  void initState() {
    super.initState();
    final part = widget.setupPart;
    if (part != null && part >= 1 && part <= 7) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_setupOpened) {
          _setupOpened = true;
          showSessionSetup(context, part);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWideLayout(context);
    final appUser = ref.watch(effectiveAppUserProvider).value;
    final pending = ref.watch(pendingSessionProvider).value;
    final activity =
        ref.watch(weeklyActivityProvider).value ?? const <ActivityDay>[];
    final recent =
        ref.watch(recentSessionsProvider).value ?? const <PracticeSession>[];

    final left = [
      TodayHero(appUser: appUser, activity: activity),
      if (pending != null) ...[
        const SizedBox(height: 12),
        ResumeCard(pending: pending),
      ],
    ];
    final right = [
      WeeklyCard(activity: activity),
      const SizedBox(height: 12),
      RecentSessionsCard(sessions: recent),
    ];

    return ContentMaxWidth(
      maxWidth: 1120,
      child: ListView(
        padding: EdgeInsets.fromLTRB(0, 14, 0, wide ? 28 : 12),
        children: [
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 11, child: Column(children: left)),
                const SizedBox(width: 16),
                Expanded(flex: 10, child: Column(children: right)),
              ],
            )
          else ...[
            ..._withSpacing(left, 12),
            const SizedBox(height: 12),
            ..._withSpacing(right, 12),
          ],
        ],
      ),
    );
  }

  List<Widget> _withSpacing(List<Widget> widgets, double spacing) => [
    for (var i = 0; i < widgets.length; i++) ...[
      widgets[i],
      if (i != widgets.length - 1) SizedBox(height: spacing),
    ],
  ];
}

class TodayHero extends StatelessWidget {
  const TodayHero({super.key, required this.appUser, required this.activity});

  final AppUser? appUser;
  final List<ActivityDay> activity;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    final now = DateTime.now();
    final today = appUser?.stats.todayStats(now);
    final answered = today?.answered ?? 0;
    final correct = today?.correct ?? 0;
    final accuracy = answered == 0 ? 0.0 : correct / answered;
    final todayActivity = activity.isEmpty ? null : activity.last;
    final minutes = ((todayActivity?.durationSec ?? 0) / 60).round();
    final streak = appUser?.stats.currentStreak(now) ?? 0;

    return FadeSlideIn(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: tokens.heroGradient,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          boxShadow: [
            BoxShadow(
              color: tokens.primary.withValues(alpha: 0.34),
              blurRadius: 36,
              spreadRadius: -22,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -58,
              top: -78,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HÔM NAY',
                        style: tt.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.82),
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$answered ',
                              style: tt.displaySmall?.copyWith(
                                color: Colors.white,
                                fontSize: 28,
                              ),
                            ),
                            TextSpan(
                              text: 'câu đã làm',
                              style: tt.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.84),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          HeroStat(
                            icon: Icons.check_circle_outline,
                            value: '${(accuracy * 100).round()}%',
                            label: 'đúng',
                          ),
                          HeroStat(
                            icon: AppIcons.timer,
                            value: '$minutes',
                            label: 'phút',
                          ),
                          HeroStat(
                            icon: AppIcons.streak,
                            value: '$streak',
                            label: 'ngày',
                            iconColor: const Color(0xFFFDBA74),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                RingProgress(
                  value: accuracy,
                  size: 86,
                  strokeWidth: 7,
                  color: Colors.white,
                  trackColor: Colors.white.withValues(alpha: 0.28),
                  animate: true,
                  center: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(accuracy * 100).round()}%',
                        style: tt.titleSmall?.copyWith(color: Colors.white),
                      ),
                      Text(
                        'đúng',
                        style: tt.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class HeroStat extends StatelessWidget {
  const HeroStat({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.iconColor,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.26)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor ?? Colors.white),
          const SizedBox(width: 5),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: ' $label'),
              ],
            ),
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class ResumeCard extends ConsumerWidget {
  const ResumeCard({super.key, required this.pending});

  final PendingSession pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final ctrl = ref.read(sessionControllerProvider.notifier);
    final answered = pending.answers.length;
    final what = pending.section == null
        ? 'Part ${pending.part}'
        : 'Đề ${examTestShortLabel(pending.testId)} ${pending.section!.label}';
    final modeLabel = pending.section != null
        ? 'Làm theo đề'
        : pending.mode == SessionMode.test
        ? 'Thi thử'
        : 'Luyện tập';

    return FadeSlideIn(
      delay: const Duration(milliseconds: 50),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: tokens.primarySoft,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(AppIcons.play, color: tokens.primaryStrong),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tiếp tục $what · Bài ${pending.groupIndex + 1}/${pending.groupIds.length}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$modeLabel · $answered câu đã trả lời',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Bỏ phiên',
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(AppIcons.close, size: 19, color: tokens.text3),
              onPressed: ctrl.discardPending,
            ),
            SizedBox(
              width: 90,
              child: PrimaryButton(
                label: 'Tiếp tục',
                compact: true,
                onPressed: () {
                  final s = ref.read(sessionControllerProvider);
                  if (s?.sessionId != pending.sessionId ||
                      s?.phase != PracticePhase.ready) {
                    ctrl.resume();
                  }
                  context.push('/practice/${pending.part}');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WeeklyCard extends StatelessWidget {
  const WeeklyCard({super.key, required this.activity});

  final List<ActivityDay> activity;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    final total = weeklyAnswered(activity);
    final activeDays = activity.where((d) => d.answered > 0).length;
    final maxValue = activity.fold<int>(
      0,
      (m, d) => d.answered > m ? d.answered : m,
    );
    final progress = total / weeklyQuestionGoal;
    final todayKey = dayKey(DateTime.now());

    return FadeSlideIn(
      delay: const Duration(milliseconds: 80),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TUẦN NÀY',
                        style: tt.labelSmall?.copyWith(
                          color: tokens.primaryStrong,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text('$activeDays/7 ngày học', style: tt.titleMedium),
                    ],
                  ),
                ),
                MetaPill(
                  icon: AppIcons.target,
                  label: '$total câu',
                  color: tokens.primaryStrong,
                  background: tokens.primarySoft,
                  borderColor: tokens.primaryBorder,
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 112,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in activity)
                    Expanded(
                      child: _WeekBar(
                        day: day,
                        maxValue: maxValue,
                        today: dayKey(day.date) == todayKey,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Mục tiêu tuần '),
                        TextSpan(
                          text: '$total/$weeklyQuestionGoal câu',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    style: tt.bodySmall,
                  ),
                ),
                Text('${(progress * 100).round()}%', style: tt.labelSmall),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: tokens.surface3,
                color: tokens.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekBar extends StatelessWidget {
  const _WeekBar({
    required this.day,
    required this.maxValue,
    required this.today,
  });

  final ActivityDay day;
  final int maxValue;
  final bool today;

  static const labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    final fraction = maxValue == 0 ? 0.0 : day.answered / maxValue;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '${day.answered}',
          style: tt.labelSmall?.copyWith(
            fontSize: 10,
            color: today ? tokens.primaryStrong : tokens.text3,
            fontWeight: today ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 18,
          height: 66,
          alignment: Alignment.bottomCenter,
          decoration: BoxDecoration(
            color: tokens.surface2,
            borderRadius: BorderRadius.circular(999),
          ),
          child: FractionallySizedBox(
            heightFactor: fraction.clamp(day.answered > 0 ? 0.08 : 0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: today
                      ? [tokens.primaryStrong, tokens.readingBright]
                      : [
                          tokens.primary,
                          tokens.primary.withValues(alpha: 0.55),
                        ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          labels[day.date.weekday - 1],
          style: tt.labelSmall?.copyWith(
            fontSize: 10,
            color: today ? tokens.primaryStrong : tokens.text3,
            fontWeight: today ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class RecentSessionsCard extends StatelessWidget {
  const RecentSessionsCard({super.key, required this.sessions});

  final List<PracticeSession> sessions;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    return FadeSlideIn(
      delay: const Duration(milliseconds: 130),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 9),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Phiên gần đây',
                    style: tt.titleSmall?.copyWith(color: tokens.primaryStrong),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/history'),
                  child: const Text('Lịch sử'),
                ),
              ],
            ),
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: sessions.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      'Chưa có phiên nào. Chọn một Part để bắt đầu.',
                      style: tt.bodyMedium,
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < sessions.take(3).length; i++) ...[
                        if (i > 0) Divider(height: 1, color: tokens.border),
                        SessionRow(session: sessions[i]),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class SessionRow extends StatelessWidget {
  const SessionRow({super.key, required this.session});

  final PracticeSession session;

  static String titleOf(PracticeSession session) {
    if (session.section != null) {
      final section = ExamSection.values.asNameMap()[session.section];
      return 'Đề ${examTestShortLabel(session.testId)} · ${section?.label ?? session.section}';
    }
    return 'Part ${session.part} · ${session.mode == SessionMode.test ? 'Thi thử' : 'Luyện tập'}';
  }

  static String metaOf(PracticeSession session) {
    final finished = session.finishedAt;
    final now = DateTime.now();
    String when = '';
    if (finished != null) {
      final d = DateTime(finished.year, finished.month, finished.day);
      final today = DateTime(now.year, now.month, now.day);
      final time =
          '${finished.hour.toString().padLeft(2, '0')}:${finished.minute.toString().padLeft(2, '0')}';
      when = d == today
          ? 'Hôm nay · $time'
          : d == today.subtract(const Duration(days: 1))
          ? 'Hôm qua · $time'
          : '${finished.day}/${finished.month} · $time';
    }
    return '$when · ${session.correct}/${session.total} câu đúng';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colors = partAccentColors(context, session.part);
    final pct = session.total == 0
        ? 0
        : (session.correct * 100 / session.total).round();
    final badgeColor = pct >= 80
        ? tokens.correct
        : pct >= 50
        ? colors.accent
        : tokens.wrong;
    return InkWell(
      onTap: () => context.push('/history/${session.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.soft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              alignment: Alignment.center,
              child: Text(
                session.section == null
                    ? 'P${session.part}'
                    : examTestShortLabel(session.testId),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleOf(session),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metaOf(session),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
              ),
              child: Text(
                '$pct%',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: badgeColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(AppIcons.next, size: 18, color: tokens.text3),
          ],
        ),
      ),
    );
  }
}
