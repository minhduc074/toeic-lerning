import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/models/question_group.dart';
import '../core/theme/app_theme.dart';
import '../features/practice/group_view.dart';
import '../features/practice/passage_widgets.dart';
import 'admin_providers.dart';
import 'admin_utils.dart';
import 'admin_widgets.dart';
import 'waveform.dart';

class ImportReviewScreen extends ConsumerStatefulWidget {
  const ImportReviewScreen({super.key, this.initialTest, this.initialGroupId});

  final String? initialTest;
  final String? initialGroupId;

  @override
  ConsumerState<ImportReviewScreen> createState() => _ImportReviewScreenState();
}

class _ImportReviewScreenState extends ConsumerState<ImportReviewScreen> {
  String? _selectedTest;
  String? _selectedGroupId;

  @override
  void initState() {
    super.initState();
    _selectedTest = widget.initialTest?.toLowerCase();
    _selectedGroupId = widget.initialGroupId;
  }

  int _compareGroups(QuestionGroup a, QuestionGroup b) {
    final qa = a.source?.qStart ?? a.questions.firstOrNull?.no ?? 9999;
    final qb = b.source?.qStart ?? b.questions.firstOrNull?.no ?? 9999;
    final byQ = qa.compareTo(qb);
    return byQ != 0 ? byQ : a.id.compareTo(b.id);
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(adminGroupsProvider);
    return groupsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Không đọc được question bank: $e')),
      data: (allGroups) {
        final tests =
            allGroups
                .where((g) => g.source?.kind == SourceKind.test)
                .map(normalizedTestId)
                .toSet()
                .toList()
              ..sort();
        if (tests.isEmpty) {
          return const Center(
            child: Text('Chưa có group nào từ đề test để review.'),
          );
        }
        final selectedTest = tests.contains(_selectedTest)
            ? _selectedTest!
            : tests.first;
        final groups =
            allGroups.where((g) => normalizedTestId(g) == selectedTest).toList()
              ..sort(_compareGroups);
        if (groups.isEmpty) return const SizedBox.shrink();
        final selectedGroup =
            groups.where((g) => g.id == _selectedGroupId).firstOrNull ??
            groups.first;

        return LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 980;
            final detail = _ImportReviewDetail(
              key: ValueKey(selectedGroup.id),
              group: selectedGroup,
            );
            if (!wide) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: _CompactSelectors(
                      tests: tests,
                      selectedTest: selectedTest,
                      groups: groups,
                      selectedGroup: selectedGroup,
                      onTest: (v) => setState(() {
                        _selectedTest = v;
                        _selectedGroupId = null;
                      }),
                      onGroup: (v) => setState(() => _selectedGroupId = v),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(child: detail),
                ],
              );
            }
            return Row(
              children: [
                SizedBox(
                  width: 390,
                  child: _SegmentList(
                    tests: tests,
                    selectedTest: selectedTest,
                    groups: groups,
                    selectedGroup: selectedGroup,
                    onTest: (v) => setState(() {
                      _selectedTest = v;
                      _selectedGroupId = null;
                    }),
                    onGroup: (v) => setState(() => _selectedGroupId = v),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: detail),
              ],
            );
          },
        );
      },
    );
  }
}

class _CompactSelectors extends StatelessWidget {
  const _CompactSelectors({
    required this.tests,
    required this.selectedTest,
    required this.groups,
    required this.selectedGroup,
    required this.onTest,
    required this.onGroup,
  });

  final List<String> tests;
  final String selectedTest;
  final List<QuestionGroup> groups;
  final QuestionGroup selectedGroup;
  final ValueChanged<String> onTest;
  final ValueChanged<String> onGroup;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('test-$selectedTest'),
          initialValue: selectedTest,
          decoration: const InputDecoration(
            labelText: 'Test',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final t in tests)
              DropdownMenuItem(value: t, child: Text(t.toUpperCase())),
          ],
          onChanged: (v) => v == null ? null : onTest(v),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: ValueKey('group-${selectedGroup.id}'),
          initialValue: selectedGroup.id,
          decoration: const InputDecoration(
            labelText: 'Segment',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final g in groups)
              DropdownMenuItem(
                value: g.id,
                child: Text(
                  '${g.id} · P${g.part} · ${groupRange(g)}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => v == null ? null : onGroup(v),
        ),
      ],
    );
  }
}

class _SegmentList extends StatelessWidget {
  const _SegmentList({
    required this.tests,
    required this.selectedTest,
    required this.groups,
    required this.selectedGroup,
    required this.onTest,
    required this.onGroup,
  });

  final List<String> tests;
  final String selectedTest;
  final List<QuestionGroup> groups;
  final QuestionGroup selectedGroup;
  final ValueChanged<String> onTest;
  final ValueChanged<String> onGroup;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: DropdownButtonFormField<String>(
            key: ValueKey('test-$selectedTest'),
            initialValue: selectedTest,
            decoration: const InputDecoration(
              labelText: 'Test import',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final t in tests)
                DropdownMenuItem(value: t, child: Text(t.toUpperCase())),
            ],
            onChanged: (v) => v == null ? null : onTest(v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            '${groups.length} segments',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, i) {
              final g = groups[i];
              final warnings = contentWarnings(g);
              final selected = g.id == selectedGroup.id;
              return ListTile(
                selected: selected,
                dense: true,
                leading: PartChip(part: g.part),
                title: Text(
                  groupRange(g),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  g.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (warnings.isNotEmpty)
                      Tooltip(
                        message: warnings.join('\n'),
                        child: Icon(
                          Icons.warning_amber,
                          size: 18,
                          color: context.tokens.reading,
                        ),
                      ),
                    const SizedBox(width: 4),
                    StatusChip(status: g.status, dense: true),
                  ],
                ),
                onTap: () => onGroup(g.id),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ImportReviewDetail extends ConsumerStatefulWidget {
  const _ImportReviewDetail({super.key, required this.group});

  final QuestionGroup group;

  @override
  ConsumerState<_ImportReviewDetail> createState() =>
      _ImportReviewDetailState();
}

class _ImportReviewDetailState extends ConsumerState<_ImportReviewDetail> {
  Future<List<double>?>? _peaksFuture;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadPeaks();
  }

  @override
  void didUpdateWidget(_ImportReviewDetail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.group.audioPath != widget.group.audioPath) _loadPeaks();
  }

  void _loadPeaks() {
    final audio = widget.group.audioPath;
    _peaksFuture = audio == null
        ? Future.value(null)
        : ref.read(adminRepositoryProvider).fetchPeaks(audio);
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      _snack(done);
    } catch (e) {
      _snack('Lỗi: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveAnswer(int qno, String answer) {
    final g = widget.group;
    final updated = [
      for (final q in g.questions) q.no == qno ? q.copyWith(answer: answer) : q,
    ];
    return _run(
      () => ref
          .read(adminRepositoryProvider)
          .saveGroup(g.copyWith(questions: updated)),
      'Đã lưu đáp án câu $qno',
    );
  }

  Future<void> _approve() {
    return _run(
      () => ref
          .read(adminRepositoryProvider)
          .saveGroup(
            widget.group.copyWith(status: GroupStatus.published, recut: null),
          ),
      'Đã approve + publish ${widget.group.id}',
    );
  }

  Future<void> _pickImage({int? replaceIndex}) async {
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    await _run(() async {
      final ext = file.extension ?? 'jpg';
      final path = await ref
          .read(adminRepositoryProvider)
          .uploadMedia(
            group: widget.group,
            kind: 'images',
            bytes: bytes,
            extension: ext,
            contentType: switch (ext.toLowerCase()) {
              'png' => 'image/png',
              'webp' => 'image/webp',
              _ => 'image/jpeg',
            },
          );
      final paths = [...widget.group.imagePaths];
      if (replaceIndex != null && replaceIndex < paths.length) {
        paths[replaceIndex] = path;
      } else {
        paths.add(path);
      }
      await ref
          .read(adminRepositoryProvider)
          .saveGroup(widget.group.copyWith(imagePaths: paths));
    }, 'Đã gắn ảnh mới');
  }

  Future<void> _removeImage(int index) async {
    final paths = [...widget.group.imagePaths]..removeAt(index);
    await _run(
      () => ref
          .read(adminRepositoryProvider)
          .saveGroup(widget.group.copyWith(imagePaths: paths)),
      'Đã bỏ ảnh khỏi group (file cũ vẫn immutable trên Storage)',
    );
  }

  Future<void> _markRecut() async {
    final startCtl = TextEditingController();
    final endCtl = TextEditingController();
    final noteCtl = TextEditingController();
    String? error;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Đánh dấu cần cắt lại'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: startCtl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Start (giây)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: endCtl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'End (giây)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú cho recut',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Huỷ'),
            ),
            FilledButton(
              onPressed: () {
                final start = double.tryParse(startCtl.text.trim());
                final end = double.tryParse(endCtl.text.trim());
                if (start == null || end == null || end <= start) {
                  setDialogState(() => error = 'Mốc thời gian không hợp lệ');
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Đánh dấu'),
            ),
          ],
        ),
      ),
    );
    if (result != true) return;
    final start = double.parse(startCtl.text.trim());
    final end = double.parse(endCtl.text.trim());
    await _run(
      () => ref
          .read(adminRepositoryProvider)
          .markNeedsRecut(
            widget.group,
            start: start,
            end: end,
            note: noteCtl.text,
          ),
      'Đã chuyển sang review + lưu mốc recut',
    );
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final warnings = contentWarnings(group);
    final tokens = context.tokens;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            PartChip(part: group.part),
            StatusChip(status: group.status),
            Text(group.id, style: Theme.of(context).textTheme.titleMedium),
            Text(
              '${partName(group.part)} · ${groupRange(group)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  context.go('/editor?id=${Uri.encodeComponent(group.id)}'),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Mở editor'),
            ),
            FilledButton.tonalIcon(
              onPressed: _busy ? null : _markRecut,
              icon: const Icon(Icons.content_cut),
              label: const Text('Cần cắt lại'),
            ),
            FilledButton.icon(
              onPressed: _busy || group.status == GroupStatus.published
                  ? null
                  : _approve,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                group.status == GroupStatus.published
                    ? 'Đã publish'
                    : 'Approve + publish',
              ),
            ),
          ],
        ),
        if (group.recut != null) ...[
          const SizedBox(height: 12),
          _RecutCard(recut: group.recut!),
        ],
        if (warnings.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            color: tokens.reading.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber, color: tokens.reading),
                      const SizedBox(width: 8),
                      Text(
                        '${warnings.length} cảnh báo',
                        style: TextStyle(
                          color: tokens.reading,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final warning in warnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $warning'),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (group.audioPath != null) ...[
          Text('Audio', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          StorageAudioPlayer(storagePath: group.audioPath!),
          const SizedBox(height: 8),
          FutureBuilder<List<double>?>(
            future: _peaksFuture,
            builder: (_, snap) => WaveformPanel(
              peaks: snap.data,
              seed: group.audioPath ?? group.id,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(
            group.audioPath!,
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: 16),
        ],
        if (group.imagePaths.isNotEmpty ||
            group.part == 1 ||
            group.part == 3 ||
            group.part == 4 ||
            group.part == 7) ...[
          Row(
            children: [
              Text('Ảnh', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: _busy ? null : () => _pickImage(),
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Gắn ảnh'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < group.imagePaths.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GroupImage(path: group.imagePaths[i]),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            group.imagePaths[i],
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _pickImage(replaceIndex: i),
                          child: const Text('Thay'),
                        ),
                        TextButton(
                          onPressed: _busy ? null : () => _removeImage(i),
                          child: const Text('Bỏ'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
        ],
        for (final passage in group.passages) ...[
          Text('Đoạn văn', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          PassageCard(passage: passage),
          const SizedBox(height: 16),
        ],
        if ((group.transcript?.trim().isNotEmpty ?? false) ||
            group.part <= 4) ...[
          Text('Transcript', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SelectableText(
                group.transcript?.trim().isNotEmpty ?? false
                    ? group.transcript!
                    : 'Chưa có transcript — mở editor để bổ sung.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.55,
                  color: group.transcript?.trim().isNotEmpty ?? false
                      ? null
                      : Theme.of(context).colorScheme.outline,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text('Đáp án', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        for (final q in group.questions)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          q.prompt.isEmpty
                              ? 'Câu ${q.no}'
                              : '${q.no}. ${q.prompt}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      const SizedBox(width: 12),
                      _AnswerDropdown(
                        part: group.part,
                        answer: q.answer,
                        enabled: !_busy,
                        onChanged: (v) => _saveAnswer(q.no, v),
                      ),
                    ],
                  ),
                  if (q.options.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final o in q.options)
                            Text(
                              '(${o.key}) ${o.text}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 32),
      ],
    );
  }
}

class _RecutCard extends StatelessWidget {
  const _RecutCard({required this.recut});

  final Map<String, dynamic> recut;

  String _seconds(Object? value) {
    if (value is num) return value.toStringAsFixed(1);
    return '?';
  }

  @override
  Widget build(BuildContext context) {
    final requestedAt = recut['requestedAt'];
    final when = requestedAt is Timestamp
        ? requestedAt.toDate().toLocal().toString().split('.').first
        : null;
    final note = recut['note'] as String?;
    return Card(
      color: Theme.of(
        context,
      ).colorScheme.errorContainer.withValues(alpha: 0.35),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.content_cut,
                  size: 20,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 8),
                Text(
                  'Đã đánh dấu cần cắt lại',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 6),
            SelectableText(
              'start ${_seconds(recut['start'])}s · end ${_seconds(recut['end'])}s'
              '${when == null ? '' : ' · $when'}',
            ),
            if (note?.trim().isNotEmpty ?? false) ...[
              const SizedBox(height: 4),
              Text(note!),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnswerDropdown extends StatelessWidget {
  const _AnswerDropdown({
    required this.part,
    required this.answer,
    required this.enabled,
    required this.onChanged,
  });

  final int part;
  final String answer;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final letters = part == 2
        ? const ['A', 'B', 'C']
        : const ['A', 'B', 'C', 'D'];
    return DropdownButton<String>(
      value: letters.contains(answer) ? answer : null,
      hint: const Text('Đáp án'),
      items: [
        for (final letter in letters)
          DropdownMenuItem(value: letter, child: Text('($letter)')),
      ],
      onChanged: enabled ? (v) => v == null ? null : onChanged(v) : null,
    );
  }
}
