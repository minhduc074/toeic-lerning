import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/models/question_group.dart';
import '../features/practice/group_view.dart';
import 'admin_providers.dart';
import 'admin_utils.dart';
import 'admin_widgets.dart';
import 'editor_draft.dart';

class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key, this.groupId, this.initialPart});

  final String? groupId;
  final int? initialPart;

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  GroupDraft? _draft;
  bool _dirty = false;
  bool _saving = false;
  bool _statusBusy = false;

  @override
  void dispose() {
    _draft?.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!_dirty && mounted) setState(() => _dirty = true);
  }

  void _changed() {
    if (mounted) setState(() => _dirty = true);
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null || _saving) return;
    final errors = validateDraft(draft);
    if (errors.isNotEmpty) {
      _snack(errors.take(2).join(' · '));
      return;
    }
    final existingIds =
        ref.read(adminGroupsProvider).value?.map((g) => g.id).toSet() ??
        const <String>{};
    if (draft.isNew && existingIds.contains(draft.id.text.trim())) {
      _snack('ID đã tồn tại trong question bank');
      return;
    }

    setState(() => _saving = true);
    try {
      final group = draft.toGroup();
      await ref.read(adminRepositoryProvider).saveGroup(group);
      if (!mounted) return;
      setState(() => _dirty = false);
      _snack('Đã lưu ${group.id}');
      if (draft.isNew) {
        context.go('/editor?id=${Uri.encodeComponent(group.id)}');
      }
    } catch (e) {
      _snack('Lưu thất bại: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setExplanationStatus(ExplanationStatus target) async {
    final draft = _draft;
    if (draft == null ||
        draft.isNew ||
        _dirty ||
        _statusBusy ||
        target == draft.explanationStatus) {
      return;
    }
    if (target == ExplanationStatus.draft) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Chuyển giải thích về draft?'),
          content: const Text(
            'Learner app sẽ ngừng hiện transcript VI và giải thích của group '
            'này cho tới khi được duyệt lại.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Huỷ'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Chuyển về draft'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _statusBusy = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .setExplanationStatus(draft.id.text.trim(), target);
      if (!mounted) return;
      setState(() => draft.explanationStatus = target);
      _snack(
        target == ExplanationStatus.reviewed
            ? 'Đã duyệt transcript/giải thích'
            : 'Đã chuyển transcript/giải thích về draft',
      );
    } catch (e) {
      _snack('Đổi trạng thái duyệt thất bại: $e');
    } finally {
      if (mounted) setState(() => _statusBusy = false);
    }
  }

  Future<void> _back() async {
    if (!_dirty) {
      context.go('/bank');
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bỏ thay đổi chưa lưu?'),
        content: const Text('Các chỉnh sửa trong editor sẽ mất nếu rời trang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Ở lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Bỏ thay đổi'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) context.go('/bank');
  }

  Future<void> _pickAudio() async {
    final draft = _draft;
    if (draft == null) return;
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'm4a'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    try {
      final ext = (file.extension ?? 'mp3').toLowerCase();
      final path = await ref
          .read(adminRepositoryProvider)
          .uploadMedia(
            group: draft.toGroup(),
            kind: 'audio',
            bytes: bytes,
            extension: ext,
            contentType: switch (ext) {
              'wav' => 'audio/wav',
              'm4a' => 'audio/mp4',
              _ => 'audio/mpeg',
            },
          );
      draft.audioPath.text = path;
      _changed();
      _snack('Đã upload audio immutable — nhớ bấm Lưu');
    } catch (e) {
      _snack('Upload audio lỗi: $e');
    }
  }

  Future<void> _pickImage() async {
    final draft = _draft;
    if (draft == null) return;
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    try {
      final ext = (file.extension ?? 'jpg').toLowerCase();
      final path = await ref
          .read(adminRepositoryProvider)
          .uploadMedia(
            group: draft.toGroup(),
            kind: 'images',
            bytes: bytes,
            extension: ext,
            contentType: switch (ext) {
              'png' => 'image/png',
              'webp' => 'image/webp',
              _ => 'image/jpeg',
            },
          );
      setState(() {
        draft.imagePaths.add(path);
        _dirty = true;
      });
      _snack('Đã upload ảnh immutable — nhớ bấm Lưu');
    } catch (e) {
      _snack('Upload ảnh lỗi: $e');
    }
  }

  void _addPassage() {
    final draft = _draft;
    if (draft == null) return;
    final passage = PassageDraft();
    passage.attach(_markDirty);
    setState(() {
      draft.passages.add(passage);
      _dirty = true;
    });
  }

  void _removePassage(int index) {
    final draft = _draft;
    if (draft == null) return;
    setState(() {
      draft.passages.removeAt(index).dispose();
      _dirty = true;
    });
  }

  void _addQuestion() {
    final draft = _draft;
    if (draft == null || draft.questions.length >= 5) return;
    final used = draft.questions
        .map((q) => int.tryParse(q.no.text.trim()) ?? 0)
        .fold<int>(0, (a, b) => b > a ? b : a);
    final q = QuestionDraft(no: used + 1);
    q.attach(_markDirty);
    setState(() {
      draft.questions.add(q);
      _dirty = true;
    });
  }

  void _removeQuestion(int index) {
    final draft = _draft;
    if (draft == null || draft.questions.length <= 1) return;
    setState(() {
      draft.questions.removeAt(index).dispose();
      _dirty = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(adminGroupsProvider);
    if (_draft == null) {
      if (groupsAsync.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (groupsAsync.hasError) {
        return Center(
          child: Text('Không tải được group: ${groupsAsync.error}'),
        );
      }
      final groups = groupsAsync.value ?? const <QuestionGroup>[];
      if (widget.groupId == null) {
        _draft = GroupDraft.create(part: widget.initialPart ?? 1);
      } else {
        final existing = groups
            .where((g) => g.id == widget.groupId)
            .firstOrNull;
        if (existing == null) {
          return _NotFound(groupId: widget.groupId!);
        }
        _draft = GroupDraft.fromGroup(existing);
      }
      _draft!.attach(_markDirty);
    }

    final draft = _draft!;
    final previewGroup = draft.toGroup();
    final form = _EditorForm(
      draft: draft,
      dirty: _dirty,
      statusBusy: _statusBusy,
      onChanged: _changed,
      onSetExplanationStatus: _setExplanationStatus,
      onPickAudio: _pickAudio,
      onPickImage: _pickImage,
      onAddPassage: _addPassage,
      onRemovePassage: _removePassage,
      onAddQuestion: _addQuestion,
      onRemoveQuestion: _removeQuestion,
      markDirty: _markDirty,
    );
    final preview = AdminGroupPreview(group: previewGroup);

    return Column(
      children: [
        _EditorHeader(
          draft: draft,
          dirty: _dirty,
          saving: _saving,
          onBack: _back,
          onSave: _save,
        ),
        const Divider(height: 1),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 1080) {
                return Row(
                  children: [
                    Expanded(flex: 5, child: form),
                    const VerticalDivider(width: 1),
                    Expanded(flex: 4, child: preview),
                  ],
                );
              }
              return DefaultTabController(
                length: 2,
                child: Column(
                  children: [
                    const TabBar(
                      tabs: [
                        Tab(text: 'Form'),
                        Tab(text: 'Preview'),
                      ],
                    ),
                    Expanded(child: TabBarView(children: [form, preview])),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EditorHeader extends StatelessWidget {
  const _EditorHeader({
    required this.draft,
    required this.dirty,
    required this.saving,
    required this.onBack,
    required this.onSave,
  });

  final GroupDraft draft;
  final bool dirty;
  final bool saving;
  final VoidCallback onBack;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final errors = validateDraft(draft);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Quay lại bank',
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          draft.isNew
                              ? 'Tạo question group'
                              : 'Sửa ${draft.id.text}',
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      if (dirty) ...[
                        const SizedBox(width: 8),
                        Tooltip(
                          message: 'Có thay đổi chưa lưu',
                          child: Icon(
                            Icons.circle,
                            size: 10,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (errors.isNotEmpty)
                    Text(
                      errors.first,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
            if (saving)
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            FilledButton.icon(
              onPressed: saving ? null : onSave,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorForm extends StatelessWidget {
  const _EditorForm({
    required this.draft,
    required this.dirty,
    required this.statusBusy,
    required this.onChanged,
    required this.onSetExplanationStatus,
    required this.onPickAudio,
    required this.onPickImage,
    required this.onAddPassage,
    required this.onRemovePassage,
    required this.onAddQuestion,
    required this.onRemoveQuestion,
    required this.markDirty,
  });

  final GroupDraft draft;
  final bool dirty;
  final bool statusBusy;
  final VoidCallback onChanged;
  final ValueChanged<ExplanationStatus> onSetExplanationStatus;
  final VoidCallback onPickAudio;
  final VoidCallback onPickImage;
  final VoidCallback onAddPassage;
  final ValueChanged<int> onRemovePassage;
  final VoidCallback onAddQuestion;
  final ValueChanged<int> onRemoveQuestion;
  final VoidCallback markDirty;

  @override
  Widget build(BuildContext context) {
    final warnings = contentWarnings(draft.toGroup());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (warnings.isNotEmpty)
          Card(
            child: ExpansionTile(
              leading: const Icon(Icons.warning_amber),
              title: Text('${warnings.length} cảnh báo nội dung'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              children: [
                for (final w in warnings)
                  Align(alignment: Alignment.centerLeft, child: Text('• $w')),
              ],
            ),
          ),
        _Section(
          title: 'Metadata',
          child: _MetadataFields(draft: draft, onChanged: onChanged),
        ),
        _Section(
          title: 'Duyệt transcript/giải thích',
          child: _ExplanationReviewFields(
            draft: draft,
            dirty: dirty,
            busy: statusBusy,
            onSetStatus: onSetExplanationStatus,
          ),
        ),
        _Section(
          title: 'Media',
          child: _MediaFields(
            draft: draft,
            onChanged: onChanged,
            onPickAudio: onPickAudio,
            onPickImage: onPickImage,
          ),
        ),
        _Section(
          title: 'Passages (P6/P7)',
          action: TextButton.icon(
            onPressed: onAddPassage,
            icon: const Icon(Icons.add),
            label: const Text('Thêm passage'),
          ),
          child: _PassageFields(draft: draft, onRemove: onRemovePassage),
        ),
        _Section(
          title: 'Questions (${draft.questions.length}/5)',
          action: TextButton.icon(
            onPressed: draft.questions.length >= 5 ? null : onAddQuestion,
            icon: const Icon(Icons.add),
            label: const Text('Thêm câu'),
          ),
          child: _QuestionFields(
            draft: draft,
            onChanged: onChanged,
            onRemove: onRemoveQuestion,
            markDirty: markDirty,
          ),
        ),
        const SizedBox(height: 48),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                ?action,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _MetadataFields extends StatelessWidget {
  const _MetadataFields({required this.draft, required this.onChanged});

  final GroupDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        SizedBox(
          width: 260,
          child: TextField(
            controller: draft.id,
            enabled: draft.isNew,
            decoration: const InputDecoration(
              labelText: 'Group ID',
              border: OutlineInputBorder(),
              helperText: 'vd t01-p3-q032-034 hoặc gen-…',
            ),
          ),
        ),
        SizedBox(
          width: 130,
          child: DropdownButtonFormField<int>(
            initialValue: draft.part,
            decoration: const InputDecoration(
              labelText: 'Part',
              border: OutlineInputBorder(),
            ),
            items: [
              for (var p = 1; p <= 7; p++)
                DropdownMenuItem(value: p, child: Text('P$p')),
            ],
            onChanged: (v) {
              if (v == null) return;
              draft.part = v;
              onChanged();
            },
          ),
        ),
        SizedBox(
          width: 155,
          child: DropdownButtonFormField<GroupStatus>(
            initialValue: draft.status,
            decoration: const InputDecoration(
              labelText: 'Status',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final s in GroupStatus.values)
                DropdownMenuItem(value: s, child: Text(s.name)),
            ],
            onChanged: (v) {
              if (v == null) return;
              draft.status = v;
              onChanged();
            },
          ),
        ),
        SizedBox(
          width: 125,
          child: DropdownButtonFormField<int>(
            initialValue: draft.difficulty,
            decoration: const InputDecoration(
              labelText: 'Độ khó',
              border: OutlineInputBorder(),
            ),
            items: [
              for (var d = 1; d <= 5; d++)
                DropdownMenuItem(value: d, child: Text('$d')),
            ],
            onChanged: (v) {
              if (v == null) return;
              draft.difficulty = v;
              onChanged();
            },
          ),
        ),
        SizedBox(
          width: 155,
          child: DropdownButtonFormField<SourceKind>(
            initialValue: draft.sourceKind,
            decoration: const InputDecoration(
              labelText: 'Nguồn',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: SourceKind.test, child: Text('test')),
              DropdownMenuItem(
                value: SourceKind.generated,
                child: Text('generated'),
              ),
            ],
            onChanged: (v) {
              if (v == null) return;
              draft.sourceKind = v;
              onChanged();
            },
          ),
        ),
        SizedBox(
          width: 150,
          child: TextField(
            controller: draft.testId,
            decoration: const InputDecoration(
              labelText: 'testId',
              hintText: 'E26-T01',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        SizedBox(
          width: 105,
          child: TextField(
            controller: draft.qStart,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'qStart',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        SizedBox(
          width: 105,
          child: TextField(
            controller: draft.qEnd,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'qEnd',
              border: OutlineInputBorder(),
            ),
          ),
        ),
      ],
    );
  }
}

class _ExplanationReviewFields extends StatelessWidget {
  const _ExplanationReviewFields({
    required this.draft,
    required this.dirty,
    required this.busy,
    required this.onSetStatus,
  });

  final GroupDraft draft;
  final bool dirty;
  final bool busy;
  final ValueChanged<ExplanationStatus> onSetStatus;

  String _formatDateTime(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final group = draft.toGroup();
    final hasContent = hasExplanationReviewContent(group);
    final canRemoteChange = !draft.isNew && !dirty && !busy;
    final canApprove =
        canRemoteChange &&
        hasContent &&
        draft.explanationStatus != ExplanationStatus.reviewed;
    final canUnapprove =
        canRemoteChange &&
        draft.explanationStatus == ExplanationStatus.reviewed;
    final helper = draft.isNew
        ? 'Lưu group trước khi duyệt nội dung.'
        : dirty
        ? 'Lưu thay đổi trước khi duyệt để tránh approve nội dung cũ.'
        : !hasContent
        ? 'Chưa có transcript VI hoặc giải thích để duyệt.'
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ExplanationStatusChip(status: draft.explanationStatus),
            if (draft.explanationModel?.isNotEmpty ?? false)
              Text(
                'model ${draft.explanationModel}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            if (draft.explanationUpdatedAt != null)
              Text(
                'sinh lúc ${_formatDateTime(draft.explanationUpdatedAt!)}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            if (busy)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (draft.explanationStatus != ExplanationStatus.reviewed)
              FilledButton.tonalIcon(
                onPressed: canApprove
                    ? () => onSetStatus(ExplanationStatus.reviewed)
                    : null,
                icon: const Icon(Icons.task_alt),
                label: const Text('Duyệt reviewed'),
              ),
            if (draft.explanationStatus == ExplanationStatus.reviewed)
              OutlinedButton.icon(
                onPressed: canUnapprove
                    ? () => onSetStatus(ExplanationStatus.draft)
                    : null,
                icon: const Icon(Icons.undo),
                label: const Text('Chuyển về draft'),
              ),
          ],
        ),
        if (helper != null) ...[
          const SizedBox(height: 8),
          Text(helper, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _MediaFields extends StatelessWidget {
  const _MediaFields({
    required this.draft,
    required this.onChanged,
    required this.onPickAudio,
    required this.onPickImage,
  });

  final GroupDraft draft;
  final VoidCallback onChanged;
  final VoidCallback onPickAudio;
  final VoidCallback onPickImage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: draft.audioPath,
                decoration: const InputDecoration(
                  labelText: 'audioPath',
                  hintText: 'audio/t01/p3/q032-034.mp3',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: OutlinedButton.icon(
                onPressed: onPickAudio,
                icon: const Icon(Icons.upload_file),
                label: const Text('Upload'),
              ),
            ),
            if (draft.audioPath.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: IconButton(
                  tooltip: 'Xoá tham chiếu audio',
                  onPressed: () {
                    draft.audioPath.clear();
                    onChanged();
                  },
                  icon: const Icon(Icons.clear),
                ),
              ),
          ],
        ),
        if (draft.audioPath.text.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          StorageAudioPlayer(storagePath: draft.audioPath.text.trim()),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Text('imagePaths', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onPickImage,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Thêm ảnh'),
            ),
          ],
        ),
        if (draft.imagePaths.isEmpty)
          Text('Chưa có ảnh', style: Theme.of(context).textTheme.bodySmall),
        for (var i = 0; i < draft.imagePaths.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: GroupImage(path: draft.imagePaths[i])),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Bỏ ảnh này',
                  onPressed: () {
                    draft.imagePaths.removeAt(i);
                    onChanged();
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: draft.transcript,
          minLines: 4,
          maxLines: 10,
          decoration: const InputDecoration(
            labelText: 'Transcript EN',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: draft.transcriptVi,
          minLines: 4,
          maxLines: 10,
          decoration: const InputDecoration(
            labelText: 'Transcript VI',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}

class _PassageFields extends StatelessWidget {
  const _PassageFields({required this.draft, required this.onRemove});

  final GroupDraft draft;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    if (draft.passages.isEmpty) {
      return Text(
        'Chưa có passage. Với P6/P7 nên có ít nhất 1 passage.',
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    return Column(
      children: [
        for (var i = 0; i < draft.passages.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Passage ${i + 1}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Xoá passage',
                        onPressed: () => onRemove(i),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: draft.passages[i].type,
                          decoration: const InputDecoration(
                            labelText: 'type (email/article/notice/chat…)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: draft.passages[i].title,
                          decoration: const InputDecoration(
                            labelText: 'title',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: draft.passages[i].body,
                    minLines: 6,
                    maxLines: 14,
                    decoration: const InputDecoration(
                      labelText: 'body (markdown-ish)',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _QuestionFields extends StatelessWidget {
  const _QuestionFields({
    required this.draft,
    required this.onChanged,
    required this.onRemove,
    required this.markDirty,
  });

  final GroupDraft draft;
  final VoidCallback onChanged;
  final ValueChanged<int> onRemove;
  final VoidCallback markDirty;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < draft.questions.length; i++)
          _QuestionEditor(
            key: ObjectKey(draft.questions[i]),
            part: draft.part,
            question: draft.questions[i],
            index: i,
            initiallyExpanded: i == 0,
            canRemove: draft.questions.length > 1,
            onChanged: onChanged,
            onRemove: () => onRemove(i),
            markDirty: markDirty,
          ),
      ],
    );
  }
}

class _QuestionEditor extends StatelessWidget {
  const _QuestionEditor({
    super.key,
    required this.part,
    required this.question,
    required this.index,
    required this.initiallyExpanded,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
    required this.markDirty,
  });

  final int part;
  final QuestionDraft question;
  final int index;
  final bool initiallyExpanded;
  final bool canRemove;
  final VoidCallback onChanged;
  final VoidCallback onRemove;
  final VoidCallback markDirty;

  @override
  Widget build(BuildContext context) {
    final baseLetters = part == 2
        ? const ['A', 'B', 'C']
        : const ['A', 'B', 'C', 'D'];
    final answerLetters = [
      ...baseLetters,
      if (!baseLetters.contains(question.answer) &&
          RegExp(r'^[A-D]$').hasMatch(question.answer))
        question.answer,
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        maintainState: true,
        title: Text('Question ${index + 1} · câu ${question.no.text}'),
        subtitle: Text(
          question.prompt.text.isEmpty
              ? 'chưa có prompt'
              : question.prompt.text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 100,
                child: TextField(
                  controller: question.no,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Câu số',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 125,
                child: DropdownButtonFormField<String>(
                  initialValue: RegExp(r'^[A-D]$').hasMatch(question.answer)
                      ? question.answer
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Đáp án',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final letter in answerLetters)
                      DropdownMenuItem(value: letter, child: Text('($letter)')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    question.answer = v;
                    onChanged();
                  },
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: canRemove ? 'Xoá câu' : 'Group cần ít nhất 1 câu',
                onPressed: canRemove ? onRemove : null,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: question.prompt,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: part <= 2
                  ? 'prompt (P1/P2 thường để trống — chỉ nghe)'
                  : 'prompt',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          Text('Options', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          for (final option in question.options)
            if (baseLetters.contains(option.key))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: option.text,
                  decoration: InputDecoration(
                    labelText: '(${option.key})',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
          const SizedBox(height: 4),
          TextField(
            controller: question.explanationVi,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Giải thích VI',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: question.explanation,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Giải thích EN',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: question.tags,
            decoration: const InputDecoration(
              labelText: 'tags (ngăn cách bằng dấu phẩy)',
              hintText: 'inference, grammar:tense',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Vocab', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () {
                  final v = VocabDraft();
                  v.attach(markDirty);
                  question.vocab.add(v);
                  onChanged();
                },
                icon: const Icon(Icons.add),
                label: const Text('Thêm từ'),
              ),
            ],
          ),
          for (var i = 0; i < question.vocab.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: question.vocab[i].word,
                      decoration: const InputDecoration(
                        labelText: 'word',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: TextField(
                      controller: question.vocab[i].meaningVi,
                      decoration: const InputDecoration(
                        labelText: 'meaningVi',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Xoá vocab',
                    onPressed: () {
                      question.vocab.removeAt(i).dispose();
                      onChanged();
                    },
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off, size: 44),
          const SizedBox(height: 10),
          Text('Không tìm thấy group $groupId'),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () => context.go('/bank'),
            child: const Text('Về question bank'),
          ),
        ],
      ),
    );
  }
}
