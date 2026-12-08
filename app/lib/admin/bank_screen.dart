import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/models/question_group.dart';
import 'admin_providers.dart';
import 'admin_utils.dart';
import 'admin_widgets.dart';

class QuestionBankScreen extends ConsumerStatefulWidget {
  const QuestionBankScreen({super.key});

  @override
  ConsumerState<QuestionBankScreen> createState() => _QuestionBankScreenState();
}

class _QuestionBankScreenState extends ConsumerState<QuestionBankScreen> {
  final _searchCtl = TextEditingController();
  final _tagCtl = TextEditingController();
  int? _part;
  GroupStatus? _status;
  String? _test = 't01';
  int? _difficulty;
  SourceKind? _sourceKind;
  ExplanationStatus? _explanationStatus;
  String? _missingContent;
  final _selected = <String>{};
  bool _busy = false;

  @override
  void dispose() {
    _searchCtl.dispose();
    _tagCtl.dispose();
    super.dispose();
  }

  List<QuestionGroup> _filter(List<QuestionGroup> groups) {
    final search = _searchCtl.text.trim().toLowerCase();
    final tag = _tagCtl.text.trim().toLowerCase();
    return groups.where((g) {
      if (_part != null && g.part != _part) return false;
      if (_status != null && g.status != _status) return false;
      if (_test != null && normalizedTestId(g) != _test) return false;
      if (_difficulty != null && g.difficulty != _difficulty) return false;
      if (_sourceKind != null && g.source?.kind != _sourceKind) return false;
      if (_explanationStatus != null &&
          g.explanationStatus != _explanationStatus) {
        return false;
      }
      if (_missingContent == 'transcriptEn' && !missingTranscriptEn(g)) {
        return false;
      }
      if (_missingContent == 'transcriptVi' && !missingTranscriptVi(g)) {
        return false;
      }
      if (_missingContent == 'explanation' && !missingExplanationContent(g)) {
        return false;
      }
      if (tag.isNotEmpty &&
          !g.questions.any(
            (q) => q.tags.any((t) => t.toLowerCase().contains(tag)),
          )) {
        return false;
      }
      if (search.isNotEmpty && !searchBlob(g).contains(search)) return false;
      return true;
    }).toList();
  }

  Future<void> _bulk(List<QuestionGroup> filtered, GroupStatus status) async {
    final targets = filtered.where((g) => _selected.contains(g.id)).toList();
    if (targets.isEmpty || _busy) return;
    if (status == GroupStatus.archived) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Archive ${targets.length} groups?'),
          content: const Text(
            'Group archived sẽ bị khỏi partIndex và không xuất hiện với người học. '
            'Có thể publish lại sau.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Huỷ'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Archive'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(adminRepositoryProvider).bulkSetStatus(targets, status);
      if (!mounted) return;
      setState(() => _selected.clear());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã chuyển ${targets.length} groups sang ${status.name}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Bulk update lỗi: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = (
      part: _part,
      status: _status,
      test: _test,
      sourceKind: _sourceKind,
      difficulty: _difficulty,
      explanationStatus: _explanationStatus,
    );
    final groupsAsync = ref.watch(adminBankGroupsProvider(filter));
    return groupsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Không đọc được bank: $e')),
      data: (allGroups) {
        final tests = <String>{
          for (var i = 1; i <= 10; i++) 't${i.toString().padLeft(2, '0')}',
          for (var i = 1; i <= 10; i++) 'h2${i.toString().padLeft(2, '0')}',
          'generated',
          'khác',
          ?_test,
        }.toList()..sort();
        final filtered = _filter(allGroups);
        final selectedVisible = filtered
            .where((g) => _selected.contains(g.id))
            .length;
        final allVisibleSelected =
            filtered.isNotEmpty && selectedVisible == filtered.length;
        return Column(
          children: [
            Material(
              color: Theme.of(context).colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Question bank · ${filtered.length} nhóm đang tải',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => context.go('/editor'),
                          icon: const Icon(Icons.add),
                          label: const Text('Tạo group'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 250,
                          child: TextField(
                            controller: _searchCtl,
                            decoration: InputDecoration(
                              labelText: 'Tìm text / id',
                              prefixIcon: const Icon(Icons.search),
                              border: const OutlineInputBorder(),
                              suffixIcon: _searchCtl.text.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () =>
                                          setState(_searchCtl.clear),
                                    ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        _SmallDropdown<int?>(
                          label: 'Part',
                          value: _part,
                          width: 110,
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Tất cả'),
                            ),
                            for (var p = 1; p <= 7; p++)
                              DropdownMenuItem(value: p, child: Text('P$p')),
                          ],
                          onChanged: (v) => setState(() => _part = v),
                        ),
                        _SmallDropdown<GroupStatus?>(
                          label: 'Status',
                          value: _status,
                          width: 145,
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Tất cả'),
                            ),
                            for (final s in GroupStatus.values)
                              DropdownMenuItem(value: s, child: Text(s.name)),
                          ],
                          onChanged: (v) => setState(() => _status = v),
                        ),
                        _SmallDropdown<ExplanationStatus?>(
                          label: 'Giải thích',
                          value: _explanationStatus,
                          width: 165,
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Tất cả'),
                            ),
                            for (final s in ExplanationStatus.values)
                              DropdownMenuItem(value: s, child: Text(s.name)),
                          ],
                          onChanged: (v) =>
                              setState(() => _explanationStatus = v),
                        ),
                        _SmallDropdown<String?>(
                          label: 'Nội dung thiếu',
                          value: _missingContent,
                          width: 185,
                          items: const [
                            DropdownMenuItem(
                              value: null,
                              child: Text('Không lọc'),
                            ),
                            DropdownMenuItem(
                              value: 'transcriptEn',
                              child: Text('Thiếu transcript EN'),
                            ),
                            DropdownMenuItem(
                              value: 'transcriptVi',
                              child: Text('Thiếu transcript VI'),
                            ),
                            DropdownMenuItem(
                              value: 'explanation',
                              child: Text('Thiếu giải thích EN/VI'),
                            ),
                          ],
                          onChanged: (v) => setState(() => _missingContent = v),
                        ),
                        _SmallDropdown<String?>(
                          label: 'Test',
                          value: _test,
                          width: 140,
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Tất cả'),
                            ),
                            for (final t in tests)
                              DropdownMenuItem(value: t, child: Text(t)),
                          ],
                          onChanged: (v) => setState(() => _test = v),
                        ),
                        _SmallDropdown<SourceKind?>(
                          label: 'Nguồn',
                          value: _sourceKind,
                          width: 145,
                          items: const [
                            DropdownMenuItem(
                              value: null,
                              child: Text('Tất cả'),
                            ),
                            DropdownMenuItem(
                              value: SourceKind.test,
                              child: Text('test'),
                            ),
                            DropdownMenuItem(
                              value: SourceKind.generated,
                              child: Text('generated'),
                            ),
                          ],
                          onChanged: (v) => setState(() => _sourceKind = v),
                        ),
                        _SmallDropdown<int?>(
                          label: 'Độ khó',
                          value: _difficulty,
                          width: 115,
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Tất cả'),
                            ),
                            for (var d = 1; d <= 5; d++)
                              DropdownMenuItem(value: d, child: Text('$d')),
                          ],
                          onChanged: (v) => setState(() => _difficulty = v),
                        ),
                        SizedBox(
                          width: 180,
                          child: TextField(
                            controller: _tagCtl,
                            decoration: InputDecoration(
                              labelText: 'Tag chứa…',
                              border: const OutlineInputBorder(),
                              suffixIcon: _tagCtl.text.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () => setState(_tagCtl.clear),
                                    ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Checkbox(
                          value: allVisibleSelected,
                          tristate: true,
                          onChanged: filtered.isEmpty
                              ? null
                              : (v) => setState(() {
                                  if (v ?? false) {
                                    _selected.addAll(filtered.map((g) => g.id));
                                  } else {
                                    _selected.removeAll(
                                      filtered.map((g) => g.id),
                                    );
                                  }
                                }),
                        ),
                        Text('Chọn tất cả đang lọc ($selectedVisible đã chọn)'),
                        FilledButton.tonalIcon(
                          onPressed: _busy || selectedVisible == 0
                              ? null
                              : () => _bulk(filtered, GroupStatus.published),
                          icon: const Icon(Icons.publish),
                          label: const Text('Publish'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _busy || selectedVisible == 0
                              ? null
                              : () => _bulk(filtered, GroupStatus.archived),
                          icon: const Icon(Icons.archive_outlined),
                          label: const Text('Archive'),
                        ),
                        if (_busy)
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('Không có group khớp bộ lọc.'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) => _GroupRow(
                        group: filtered[i],
                        selected: _selected.contains(filtered[i].id),
                        onSelected: (v) => setState(() {
                          if (v) {
                            _selected.add(filtered[i].id);
                          } else {
                            _selected.remove(filtered[i].id);
                          }
                        }),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _SmallDropdown<T> extends StatelessWidget {
  const _SmallDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.width,
  });

  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.group,
    required this.selected,
    required this.onSelected,
  });

  final QuestionGroup group;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final firstPrompt = group.questions
        .map((q) => q.prompt)
        .firstWhere((p) => p.trim().isNotEmpty, orElse: () => '');
    final fallback = group.passages.isNotEmpty
        ? group.passages.first.body
        : group.transcript ?? '';
    final summary = (firstPrompt.isNotEmpty ? firstPrompt : fallback)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final tags = {for (final q in group.questions) ...q.tags}.take(4).toList();
    final warnings = contentWarnings(group);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(value: selected, onChanged: (v) => onSelected(v ?? false)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PartChip(part: group.part),
                      StatusChip(status: group.status, dense: true),
                      ExplanationStatusChip(
                        status: group.explanationStatus,
                        dense: true,
                      ),
                      Text(
                        group.id,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        groupRange(group),
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      Text(
                        'độ khó ${group.difficulty}',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      if (warnings.isNotEmpty)
                        Tooltip(
                          message: warnings.join('\n'),
                          child: const Icon(
                            Icons.warning_amber,
                            size: 18,
                            color: Color(0xFFD97706),
                          ),
                        ),
                    ],
                  ),
                  if (summary.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (tags.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (final tag in tags)
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(tag),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              children: [
                IconButton(
                  tooltip: 'Mở editor',
                  onPressed: () =>
                      context.go('/editor?id=${Uri.encodeComponent(group.id)}'),
                  icon: const Icon(Icons.edit_outlined),
                ),
                if (group.source?.kind == SourceKind.test)
                  IconButton(
                    tooltip: 'Mở import review',
                    onPressed: () => context.go(
                      '/review?test=${normalizedTestId(group)}&group=${Uri.encodeComponent(group.id)}',
                    ),
                    icon: const Icon(Icons.fact_check_outlined),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
