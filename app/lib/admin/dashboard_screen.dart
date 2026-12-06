import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/models/question_group.dart';
import '../core/theme/app_theme.dart';
import 'admin_providers.dart';
import 'admin_utils.dart';
import 'admin_widgets.dart';

class QuestionErrorStat {
  const QuestionErrorStat({
    required this.groupId,
    required this.questionNo,
    required this.answer,
    required this.attempts,
    required this.wrong,
  });

  final String groupId;
  final int questionNo;
  final String answer;
  final int attempts;
  final int wrong;

  double get rate => attempts == 0 ? 0 : wrong / attempts;
}

final highErrorStatsProvider = FutureProvider<List<QuestionErrorStat>>((
  ref,
) async {
  final groups = await ref.watch(adminGroupsProvider.future);
  if (groups.isEmpty) return const [];
  final sessions = await ref
      .watch(adminRepositoryProvider)
      .recentSessions(limit: 150);
  final correct = <String, String>{
    for (final g in groups)
      for (final q in g.questions) '${g.id}#${q.no}': q.answer,
  };
  final stats = <String, _MutableErrorStat>{};
  for (final session in sessions) {
    final answers = session['answers'];
    if (answers is! Map) continue;
    for (final entry in answers.entries) {
      final key = entry.key.toString();
      final expected = correct[key];
      if (expected == null) continue;
      final parts = key.split('#');
      final qno = int.tryParse(parts.length > 1 ? parts.last : '');
      if (qno == null) continue;
      final stat = stats.putIfAbsent(
        key,
        () => _MutableErrorStat(
          groupId: parts.first,
          questionNo: qno,
          answer: expected,
        ),
      );
      stat.attempts++;
      if (entry.value != expected) stat.wrong++;
    }
  }
  final out =
      [
        for (final s in stats.values)
          if (s.attempts >= 2 && s.wrong > 0) s.freeze(),
      ]..sort((a, b) {
        final byRate = b.rate.compareTo(a.rate);
        return byRate != 0 ? byRate : b.attempts.compareTo(a.attempts);
      });
  return out.take(10).toList();
});

class _MutableErrorStat {
  _MutableErrorStat({
    required this.groupId,
    required this.questionNo,
    required this.answer,
  });

  final String groupId;
  final int questionNo;
  final String answer;
  var attempts = 0;
  var wrong = 0;

  QuestionErrorStat freeze() => QuestionErrorStat(
    groupId: groupId,
    questionNo: questionNo,
    answer: answer,
    attempts: attempts,
    wrong: wrong,
  );
}

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _syncing = false;

  Future<void> _approveExplanations() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final n =
          await ref.read(adminRepositoryProvider).approveAllDraftExplanations();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã duyệt $n nhóm (explanation reviewed)')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Duyệt thất bại: $e')));
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _syncIndexes(List<QuestionGroup> groups) async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      await ref.read(adminRepositoryProvider).syncPartIndexes(groups);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã đồng bộ meta/partIndex_1…7')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Đồng bộ thất bại: $e')));
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(adminGroupsProvider);
    final reportsAsync = ref.watch(adminReportsProvider);
    final errorsAsync = ref.watch(highErrorStatsProvider);

    return groupsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _ErrorPane(
        message: '$e',
        onRetry: () => ref.invalidate(adminGroupsProvider),
      ),
      data: (groups) {
        final openReports =
            reportsAsync.value?.where((r) => r.isOpen).length ?? 0;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Dashboard',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                FilledButton.tonalIcon(
                  onPressed: _syncing ? null : () => _syncIndexes(groups),
                  icon: _syncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                  label: const Text('Đồng bộ partIndex'),
                ),
                TextButton.icon(
                  onPressed: () => context.go('/review'),
                  icon: const Icon(Icons.fact_check_outlined),
                  label: const Text('Duyệt import'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _syncing ? null : _approveExplanations,
                  icon: const Icon(Icons.task_alt),
                  label: const Text('Duyệt giải thích (draft→reviewed)'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > 860;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _SummaryCard(
                      width: wide ? 250 : double.infinity,
                      icon: Icons.inventory_2_outlined,
                      label: 'Question groups',
                      value: '${groups.length}',
                      detail:
                          '${groups.where((g) => g.status == GroupStatus.published).length} published',
                    ),
                    _SummaryCard(
                      width: wide ? 250 : double.infinity,
                      icon: Icons.flag_outlined,
                      label: 'Report mới',
                      value: '$openReports',
                      detail: openReports == 0
                          ? 'Không có report đang mở'
                          : 'Cần xử lý',
                      onTap: () => context.go('/reports'),
                    ),
                    _SummaryCard(
                      width: wide ? 250 : double.infinity,
                      icon: Icons.cloud_done_outlined,
                      label: 'Nguồn đề',
                      value: '${groups.map(normalizedTestId).toSet().length}',
                      detail: 'test/source khác nhau',
                      onTap: () => context.go('/bank'),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            _StatusMatrix(groups: groups),
            const SizedBox(height: 20),
            _HighErrorTable(errorsAsync: errorsAsync),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    this.onTap,
    this.width,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final VoidCallback? onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Text(
                        value,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        detail,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusMatrix extends StatelessWidget {
  const _StatusMatrix({required this.groups});

  final List<QuestionGroup> groups;

  @override
  Widget build(BuildContext context) {
    final counts = <int, Map<GroupStatus, int>>{
      for (var p = 1; p <= 7; p++)
        p: {for (final status in GroupStatus.values) status: 0},
    };
    for (final g in groups) {
      counts[g.part]?[g.status] = (counts[g.part]?[g.status] ?? 0) + 1;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Số group theo Part × status',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Part')),
                  DataColumn(label: Text('draft'), numeric: true),
                  DataColumn(label: Text('review'), numeric: true),
                  DataColumn(label: Text('published'), numeric: true),
                  DataColumn(label: Text('archived'), numeric: true),
                  DataColumn(label: Text('tổng'), numeric: true),
                ],
                rows: [
                  for (var part = 1; part <= 7; part++)
                    DataRow(
                      cells: [
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PartChip(part: part),
                              const SizedBox(width: 8),
                              Text(partName(part)),
                            ],
                          ),
                        ),
                        for (final status in GroupStatus.values)
                          DataCell(Text('${counts[part]![status]}')),
                        DataCell(
                          Text(
                            '${GroupStatus.values.fold<int>(0, (sum, status) => sum + counts[part]![status]!)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HighErrorTable extends StatelessWidget {
  const _HighErrorTable({required this.errorsAsync});

  final AsyncValue<List<QuestionErrorStat>> errorsAsync;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Câu có tỉ lệ sai cao',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Tổng hợp từ tối đa 500 sessions gần nhất; chỉ hiện câu có ít nhất 2 lần làm.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            errorsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('Không đọc được sessions: $e'),
              data: (stats) {
                if (stats.isEmpty) {
                  return const Text('Chưa đủ dữ liệu làm sai để thống kê.');
                }
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Câu')),
                      DataColumn(label: Text('Đáp án')),
                      DataColumn(label: Text('Sai/làm'), numeric: true),
                      DataColumn(label: Text('Tỉ lệ sai'), numeric: true),
                      DataColumn(label: Text('')),
                    ],
                    rows: [
                      for (final s in stats)
                        DataRow(
                          cells: [
                            DataCell(
                              Text('${s.groupId} · câu ${s.questionNo}'),
                            ),
                            DataCell(Text('(${s.answer})')),
                            DataCell(Text('${s.wrong}/${s.attempts}')),
                            DataCell(
                              Text(
                                '${(s.rate * 100).round()}%',
                                style: TextStyle(
                                  color: s.rate >= 0.5
                                      ? tokens.wrong
                                      : tokens.reading,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            DataCell(
                              TextButton(
                                onPressed: () => context.go(
                                  '/editor?id=${Uri.encodeComponent(s.groupId)}',
                                ),
                                child: const Text('Sửa'),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 44),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        ),
      ),
    );
  }
}
