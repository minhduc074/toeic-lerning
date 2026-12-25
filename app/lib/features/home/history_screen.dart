import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/exam.dart';
import '../../core/models/practice_session.dart';
import '../../core/models/question_group.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_badges.dart';
import '../../core/ui/app_buttons.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/part_accent.dart';
import '../../core/ui/responsive.dart';
import '../practice/session_controller.dart';
import 'home_providers.dart';
import 'home_tab.dart';

class HistoryDetail {
  const HistoryDetail({required this.session, required this.groups});

  final PracticeSession session;
  final List<QuestionGroup> groups;
}

final historySessionProvider = FutureProvider.family<HistoryDetail?, String>((
  ref,
  id,
) async {
  final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
  if (uid == null) return null;
  final session = await ref
      .watch(progressRepositoryProvider)
      .getSession(uid, id);
  if (session == null) return null;
  final groups = await ref
      .watch(contentRepositoryProvider)
      .groupsByIds(session.groupIds);
  return HistoryDetail(session: session, groups: groups);
});

/// Full practice-history list.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(allRecentSessionsProvider);
    final tokens = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('Lịch sử luyện tập')),
      body: ContentMaxWidth(
        maxWidth: 860,
        child: sessions.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) =>
              Center(child: Text('Không tải được lịch sử: $error')),
          data: (items) => items.isEmpty
              ? Center(
                  child: AppCard(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Chưa có phiên nào. Hoàn thành một phiên để xem lại tại đây.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(0, 14, 0, 24),
                  children: [
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            if (i > 0) Divider(height: 1, color: tokens.border),
                            SessionRow(session: items[i]),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Summary of one saved session with an entry point into read-only review.
class SessionDetailScreen extends ConsumerWidget {
  const SessionDetailScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(historySessionProvider(sessionId));
    final tokens = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết phiên')),
      body: ContentMaxWidth(
        maxWidth: 860,
        child: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) =>
              Center(child: Text('Không tải được phiên: $error')),
          data: (detail) {
            if (detail == null) {
              return const Center(child: Text('Phiên này không còn tồn tại.'));
            }
            final session = detail.session;
            final pct = session.total == 0
                ? 0.0
                : session.correct / session.total;
            final colors = partAccentColors(context, session.part);
            final mode = session.section != null
                ? 'Làm theo đề'
                : session.mode == SessionMode.test
                ? 'Thi thử'
                : 'Luyện tập';
            final title = session.section == null
                ? 'Part ${session.part} · $mode'
                : 'Đề ${examTestShortLabel(session.testId)} · ${ExamSection.values.asNameMap()[session.section]?.label ?? session.section}';
            final wrong = session.total - session.correct;
            final minutes = session.durationSec ~/ 60;
            final seconds = session.durationSec % 60;
            return ListView(
              padding: const EdgeInsets.fromLTRB(0, 16, 0, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: tokens.heroGradient,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mode.toUpperCase(),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.82),
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              title,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${session.correct}/${session.total} ${partUnitLabel(session.part)} đúng · '
                              '${minutes > 0 ? '$minutes phút ' : ''}$seconds giây',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.86),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      RingProgress(
                        value: pct,
                        size: 88,
                        color: Colors.white,
                        trackColor: Colors.white.withValues(alpha: 0.28),
                        center: Text(
                          '${(pct * 100).round()}%',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DetailStat(
                        icon: Icons.check_circle_outline,
                        label: 'Đúng',
                        value: '${session.correct}',
                        color: tokens.correct,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DetailStat(
                        icon: Icons.cancel_outlined,
                        label: 'Sai / bỏ trống',
                        value: '$wrong',
                        color: tokens.wrong,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DetailStat(
                        icon: AppIcons.timer,
                        label: 'Thời gian',
                        value: '${minutes}p ${seconds}s',
                        color: colors.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Xem lại bài làm',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        detail.groups.isEmpty
                            ? 'Không tải được nội dung câu hỏi của phiên này (có thể đề chưa còn trên máy).'
                            : 'Mở chế độ review để xem đáp án, transcript và giải thích của từng câu.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 14),
                      PrimaryButton(
                        label: 'Xem lại chi tiết',
                        icon: AppIcons.reading,
                        onPressed: detail.groups.isEmpty
                            ? null
                            : () {
                                ref
                                    .read(sessionControllerProvider.notifier)
                                    .loadFinished(session, detail.groups);
                                context.push('/review/${session.part}');
                              },
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DetailStat extends StatelessWidget {
  const _DetailStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}
