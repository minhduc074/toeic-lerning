import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/models/question_group.dart';
import '../core/models/report.dart';
import 'admin_providers.dart';
import 'admin_widgets.dart';

enum _ReportFilter { open, resolved, all }

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  _ReportFilter _filter = _ReportFilter.open;

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(adminReportsProvider);
    final groupsAsync = ref.watch(adminGroupsProvider);
    return reportsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Không đọc được reports: $e')),
      data: (reports) {
        final groups = {
          for (final g in groupsAsync.value ?? const <QuestionGroup>[])
            g.id: g,
        };
        final filtered = reports.where((r) {
          return switch (_filter) {
            _ReportFilter.open => r.isOpen,
            _ReportFilter.resolved => !r.isOpen,
            _ReportFilter.all => true,
          };
        }).toList();
        final openCount = reports.where((r) => r.isOpen).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Reports ($openCount đang mở)',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SegmentedButton<_ReportFilter>(
                    segments: const [
                      ButtonSegment(
                        value: _ReportFilter.open,
                        label: Text('Đang mở'),
                        icon: Icon(Icons.flag_outlined),
                      ),
                      ButtonSegment(
                        value: _ReportFilter.resolved,
                        label: Text('Đã xử lý'),
                        icon: Icon(Icons.check_circle_outline),
                      ),
                      ButtonSegment(
                        value: _ReportFilter.all,
                        label: Text('Tất cả'),
                      ),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (v) =>
                        setState(() => _filter = v.first),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('Không có report nào.'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _ReportCard(
                        report: filtered[i],
                        group: groups[filtered[i].groupId],
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ReportCard extends ConsumerWidget {
  const _ReportCard({required this.report, required this.group});

  final ContentReport report;
  final QuestionGroup? group;

  Future<void> _resolve(BuildContext context, WidgetRef ref) async {
    final noteCtl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đánh dấu đã xử lý'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: noteCtl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Ghi chú xử lý (tuỳ chọn)',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Đã xử lý'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(adminRepositoryProvider)
          .resolveReport(report.id, resolved: true, note: noteCtl.text);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    }
  }

  Future<void> _reopen(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(adminRepositoryProvider)
          .resolveReport(report.id, resolved: false);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final question = group?.questions
        .where((q) => q.no == report.questionNo)
        .firstOrNull;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(
                  report.isOpen ? Icons.flag : Icons.check_circle,
                  color: report.isOpen
                      ? Theme.of(context).colorScheme.error
                      : Colors.green,
                ),
                Text(
                  report.groupId,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (report.questionNo != null)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('câu ${report.questionNo}'),
                  ),
                if (group != null) ...[
                  PartChip(part: group!.part),
                  StatusChip(status: group!.status, dense: true),
                ],
                Text(
                  report.createdAt?.toLocal().toString().substring(0, 16) ??
                      'pending timestamp',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            SelectableText(report.message),
            if (question != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${question.prompt.isEmpty ? 'Câu ${question.no}' : question.prompt}\n'
                  'Đáp án hiện tại: (${question.answer})',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ] else if (group == null) ...[
              const SizedBox(height: 8),
              Text(
                'Group không còn tồn tại hoặc chưa tải xong.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (report.resolutionNote != null) ...[
              const SizedBox(height: 8),
              Text(
                'Xử lý: ${report.resolutionNote}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (group != null)
                  OutlinedButton.icon(
                    onPressed: () => context.go(
                      '/editor?id=${Uri.encodeComponent(report.groupId)}',
                    ),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Mở editor'),
                  ),
                if (report.isOpen)
                  FilledButton.icon(
                    onPressed: () => _resolve(context, ref),
                    icon: const Icon(Icons.check),
                    label: const Text('Đánh dấu đã xử lý'),
                  )
                else
                  TextButton.icon(
                    onPressed: () => _reopen(context, ref),
                    icon: const Icon(Icons.undo),
                    label: const Text('Mở lại'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
