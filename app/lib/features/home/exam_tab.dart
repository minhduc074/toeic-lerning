import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/exam.dart';
import '../../core/models/practice_session.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/responsive.dart';
import '../exam/exam_setup.dart';
import 'home_providers.dart';

/// “Làm theo đề” tab: full-section entry points, recent exams and leaderboard.
class ExamTab extends ConsumerWidget {
  const ExamTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final wide = isWideLayout(context);
    final catalog =
        ref.watch(examCatalogProvider).value ?? const <ExamTestInfo>[];
    final packs = ref.watch(installedOfflinePacksProvider);
    final sessions =
        ref.watch(allRecentSessionsProvider).value ?? const <PracticeSession>[];

    final rows = <_ExamRowData>[];
    for (final test in catalog.take(5)) {
      for (final section in ExamSection.values) {
        final status = test.statusFor(section);
        if (status.isEmpty) continue;
        rows.add(_ExamRowData(test: test, section: section, status: status));
      }
    }

    final firstLeaderboard = catalog.isEmpty ? null : catalog.first;

    return ContentMaxWidth(
      maxWidth: 1040,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 24),
        children: [
          PanelIntro(
            title: 'Thi thử full section',
            subtitle:
                'Chọn Listening hoặc Reading của một đề. Bài làm đúng thứ tự câu; nộp bài mới xem đáp án.',
          ),
          const SizedBox(height: 16),
          if (wide)
            const Row(
              children: [
                Expanded(child: ExamEntryCard(section: ExamSection.listening)),
                SizedBox(width: 14),
                Expanded(child: ExamEntryCard(section: ExamSection.reading)),
              ],
            )
          else ...const [
            ExamEntryCard(section: ExamSection.listening),
            SizedBox(height: 12),
            ExamEntryCard(section: ExamSection.reading),
          ],
          const SizedBox(height: 20),
          SectionLine(
            title: 'Đề gần đây',
            color: tokens.primaryStrong,
            trailing: catalog.isEmpty
                ? ''
                : '${examTestShortLabel(catalog.first.testId)}–${examTestShortLabel(catalog.last.testId)}',
          ),
          const SizedBox(height: 8),
          AppCard(
            padding: EdgeInsets.zero,
            child: rows.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(18),
                    child: Text('Chưa tải được danh sách đề.'),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < rows.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: tokens.border),
                        ExamRow(
                          data: rows[i],
                          downloaded: packs.any(
                            (pack) =>
                                pack.meta.testId == rows[i].test.testId &&
                                pack.meta.section == rows[i].section,
                          ),
                          recentPercent: _recentPercent(
                            sessions,
                            rows[i].test.testId,
                            rows[i].section,
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          if (firstLeaderboard != null)
            AppCard(
              onTap: () => context.push(
                '/leaderboard/${firstLeaderboard.testId}/${ExamSection.listening.name}',
              ),
              child: Row(
                children: [
                  AppIconTile(
                    icon: AppIcons.leaderboard,
                    color: tokens.primary,
                    background: tokens.primarySoft,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bảng xếp hạng',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${examTestShortLabel(firstLeaderboard.testId)} Listening · xem thứ hạng và tốc độ',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(AppIcons.next, color: tokens.text3),
                ],
              ),
            ),
        ],
      ),
    );
  }

  int? _recentPercent(
    List<PracticeSession> sessions,
    String testId,
    ExamSection section,
  ) {
    for (final session in sessions) {
      if (session.testId == testId &&
          session.section == section.name &&
          session.total > 0) {
        return (session.correct * 100 / session.total).round();
      }
    }
    return null;
  }
}

class PanelIntro extends StatelessWidget {
  const PanelIntro({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final tokens = context.tokens;
    return FadeSlideIn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: tt.headlineSmall),
          const SizedBox(height: 5),
          Text(subtitle, style: tt.bodyMedium?.copyWith(color: tokens.text2)),
        ],
      ),
    );
  }
}

class SectionLine extends StatelessWidget {
  const SectionLine({
    super.key,
    required this.title,
    required this.color,
    this.trailing = '',
  });

  final String title;
  final Color color;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: color),
          ),
        ),
        if (trailing.isNotEmpty)
          Text(
            trailing,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: tokens.text3),
          ),
      ],
    );
  }
}

class ExamEntryCard extends StatelessWidget {
  const ExamEntryCard({super.key, required this.section});

  final ExamSection section;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final listening = section == ExamSection.listening;
    final accent = listening ? tokens.listening : tokens.reading;
    return FadeSlideIn(
      delay: Duration(milliseconds: listening ? 50 : 100),
      child: AppCard(
        onTap: () => showExamSetup(context, section),
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            AppIconTile(
              icon: listening ? AppIcons.audio : AppIcons.reading,
              color: accent,
              background: listening ? tokens.listeningSoft : tokens.readingSoft,
              size: 52,
              iconSize: 27,
              radius: 16,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Làm đề ${section.label}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    listening
                        ? 'P1–P4 · 100 câu · nghe 1 lần'
                        : 'P5–P7 · 100 câu · 75 phút',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(AppIcons.next, color: accent),
          ],
        ),
      ),
    );
  }
}

class _ExamRowData {
  const _ExamRowData({
    required this.test,
    required this.section,
    required this.status,
  });

  final ExamTestInfo test;
  final ExamSection section;
  final ExamSectionStatus status;
}

class ExamRow extends StatelessWidget {
  const ExamRow({
    super.key,
    required this.data,
    required this.downloaded,
    this.recentPercent,
  });

  final _ExamRowData data;
  final bool downloaded;
  final int? recentPercent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final listening = data.section == ExamSection.listening;
    final accent = listening ? tokens.listening : tokens.reading;
    final soft = listening ? tokens.listeningSoft : tokens.readingSoft;
    final border = listening ? tokens.listeningBorder : tokens.readingBorder;
    final badge = recentPercent != null
        ? '$recentPercent%'
        : downloaded
        ? 'Sẵn sàng'
        : 'Mới';
    final badgeColor = recentPercent != null
        ? (recentPercent! >= 80 ? tokens.correct : accent)
        : downloaded
        ? tokens.correct
        : accent;

    return InkWell(
      onTap: () => showExamSetup(context, data.section),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: soft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border),
              ),
              alignment: Alignment.center,
              child: Text(
                examTestShortLabel(data.test.testId),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: accent,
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
                    '${examTestShortLabel(data.test.testId)} · ${data.section.label}',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${data.status.questionCount} câu · ${data.section == ExamSection.listening ? 'nghe 1 lần' : '75 phút'}'
                    '${downloaded
                        ? ' · đã tải offline'
                        : recentPercent != null
                        ? ' · đã làm $recentPercent%'
                        : ' · chưa làm'}',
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
                badge,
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
