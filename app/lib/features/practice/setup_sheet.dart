import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/exam.dart';
import '../../core/models/practice_session.dart';
import '../../core/offline/offline_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_buttons.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/horizontal_scroll_area.dart';
import '../../core/ui/part_accent.dart';
import 'scope_store.dart';
import 'session_controller.dart';

/// Tests that have published groups for [part], for the random scope picker.
final partScopeTestsProvider = FutureProvider.autoDispose
    .family<List<String>, int>((ref, part) async {
      final content = ref.watch(contentRepositoryProvider);
      final index = await content.publishedPartIndex(part);
      if (index.byTest.isNotEmpty) return [...index.testIds]..sort();
      final section = examSectionForPart(part);
      if (section == null) return const [];
      final catalog = await content.examCatalog();
      return [
        for (final test in catalog)
          if (!test.statusFor(section).isEmpty) test.testId,
      ]..sort();
    });

/// Bottom sheet to configure a practice session for [part].
Future<void> showSessionSetup(
  BuildContext context,
  int part, {
  SessionSource source = SessionSource.fresh,
  Set<String>? initialScope,
  ValueChanged<Set<String>>? onScopeChanged,
}) {
  final size = MediaQuery.sizeOf(context);
  final sheet = _SetupSheet(
    part: part,
    initialSource: source,
    initialScope: initialScope,
    onScopeChanged: onScopeChanged,
  );
  if (size.width >= 900) {
    return showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: size.height * 0.88,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Material(color: dialogContext.tokens.surface, child: sheet),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: sheet,
        ),
      ),
    ),
  );
}

class _SetupSheet extends ConsumerStatefulWidget {
  const _SetupSheet({
    required this.part,
    required this.initialSource,
    this.initialScope,
    this.onScopeChanged,
  });

  final int part;
  final SessionSource initialSource;
  final Set<String>? initialScope;
  final ValueChanged<Set<String>>? onScopeChanged;

  @override
  ConsumerState<_SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends ConsumerState<_SetupSheet> {
  static const _maxCount = 50;
  static const _presets = [3, 5, 10, 20];

  int _count = 5;
  SessionMode _mode = SessionMode.practice;
  late SessionSource _source = widget.initialSource;
  Set<String> _testIds = {};
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _loadSavedScope();
  }

  Future<void> _loadSavedScope() async {
    try {
      final initial = widget.initialScope;
      final saved = initial ?? await ScopeStore.load(widget.part);
      if (!mounted || _touched || saved.isEmpty) return;
      setState(() => _testIds = saved);
    } catch (_) {
      // Local storage unavailable: start with all tests.
    }
  }

  void _setScope(Set<String> next) {
    _touched = true;
    setState(() => _testIds = next);
    widget.onScopeChanged?.call({...next});
    ScopeStore.save(widget.part, next).ignore();
  }

  String get _unit => partUnitLabel(widget.part);

  String get _partEnglishName => switch (widget.part) {
    1 => 'Photographs',
    2 => 'Question–Response',
    3 => 'Conversations',
    4 => 'Talks',
    5 => 'Incomplete Sentences',
    6 => 'Text Completion',
    _ => 'Reading',
  };

  String get _partDetail => switch (widget.part) {
    1 => '1 câu mỗi ảnh',
    2 => '1 câu mỗi lượt nghe',
    3 || 4 => '3 câu mỗi bài',
    5 => '1 câu mỗi câu hỏi',
    6 => '4 câu mỗi bài',
    _ => '2–5 câu mỗi bài',
  };

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colors = partAccentColors(context, widget.part);
    final tt = Theme.of(context).textTheme;
    final wrong =
        ref.watch(appUserProvider).value?.stats.forPart(widget.part)?.wrong ??
        0;
    final tests = ref.watch(partScopeTestsProvider(widget.part));
    final available = tests.value;
    final selected = available == null
        ? _testIds
        : _testIds.where(available.contains).toSet();
    final scoped = selected.isNotEmpty;
    final orderedSelected = available == null
        ? (selected.toList()..sort())
        : available.where(selected.contains).toList();
    final scopeLabel = orderedSelected.map(examTestShortLabel).join(', ');
    final scopeSummary = scoped
        ? scopeLabel.length <= 24
              ? scopeLabel
              : '${selected.length} đề đã chọn'
        : 'Tất cả đề';

    final sourceHelp = switch (_source) {
      SessionSource.fresh =>
        scoped
            ? 'Ngẫu nhiên, không lặp lại cho đến khi hết $_unit trong phạm vi đã chọn.'
            : 'Ngẫu nhiên, không lặp lại cho đến khi hết ngân hàng.',
      SessionSource.mixed =>
        scoped
            ? 'Ngẫu nhiên trong các đề đã chọn, kể cả đã làm.'
            : 'Ngẫu nhiên trong toàn bộ ngân hàng, kể cả đã làm.',
      SessionSource.attempted =>
        scoped
            ? 'Ngẫu nhiên trong các bài bạn đã làm thuộc phạm vi đã chọn, không phân biệt đúng sai. Chỉ ghi nhận từ bản cập nhật này.'
            : 'Ngẫu nhiên trong các bài bạn đã làm, không phân biệt đúng sai. Chỉ ghi nhận từ bản cập nhật này.',
      SessionSource.wrong =>
        scoped
            ? 'Ôn các câu đã làm sai trong các đề đã chọn; làm đúng sẽ được gỡ khỏi danh sách.'
            : 'Ôn các câu đã làm sai; làm đúng sẽ được gỡ khỏi danh sách.',
      SessionSource.exam => 'Toàn bộ câu của một đề, theo đúng thứ tự.',
    };
    final modeHelp = _mode == SessionMode.practice
        ? 'Biết đáp án ngay sau mỗi câu, nghe lại thoải mái.'
        : widget.part <= 4
        ? 'Không xem đáp án đến khi nộp bài, audio nghe 1 lần.'
        : 'Không xem đáp án đến khi nộp bài, được quay lại sửa đáp án.';

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 10, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Luyện Part ${widget.part}', style: tt.titleLarge),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colors.soft,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: colors.border),
                              ),
                              child: Text(
                                'P${widget.part}',
                                style: tt.labelSmall?.copyWith(
                                  color: colors.accent,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                '$_partEnglishName · $_partDetail',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(AppIcons.close),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FieldLabel(
                      label: 'Số $_unit mỗi phiên',
                      hint: 'Tối đa $_maxCount',
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 58,
                      decoration: BoxDecoration(
                        color: tokens.surface2,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tokens.border),
                      ),
                      child: Row(
                        children: [
                          StepperButton(
                            icon: Icons.remove,
                            tooltip: 'Giảm',
                            onPressed: _count > 1
                                ? () => setState(() => _count--)
                                : null,
                          ),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '$_count ',
                                    style: tt.headlineSmall?.copyWith(
                                      color: colors.accent,
                                    ),
                                  ),
                                  TextSpan(text: _unit, style: tt.bodySmall),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          StepperButton(
                            icon: Icons.add,
                            tooltip: 'Tăng',
                            onPressed: _count < _maxCount
                                ? () => setState(() => _count++)
                                : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in _presets)
                          SmallChoiceChip(
                            label: '$preset $_unit',
                            selected: _count == preset,
                            onTap: () => setState(() => _count = preset),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const FieldLabel(label: 'Nguồn câu hỏi'),
                    const SizedBox(height: 8),
                    SourceSegmented(
                      source: _source,
                      wrongCount: wrong,
                      onChanged: (source) => setState(() => _source = source),
                    ),
                    const SizedBox(height: 6),
                    Text(sourceHelp, style: tt.bodySmall),
                    const SizedBox(height: 18),
                    FieldLabel(label: 'Phạm vi đề', hint: scopeSummary),
                    if (!scoped) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Rút câu từ tất cả đề có Part ${widget.part}.',
                        style: tt.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    tests.when(
                      loading: () =>
                          const LinearProgressIndicator(minHeight: 2),
                      error: (_, _) => const SizedBox.shrink(),
                      data: (ids) {
                        if (ids.isEmpty) return const SizedBox.shrink();
                        final chips = [
                          ScopeChoiceChip(
                            label: 'Tất cả đề',
                            selected: !scoped,
                            onTap: () => _setScope({}),
                          ),
                          for (final id in ids)
                            ScopeChoiceChip(
                              label: examTestShortLabel(id),
                              tooltip: examTestTitle(id),
                              selected: selected.contains(id),
                              onTap: () {
                                final current = available == null
                                    ? _testIds
                                    : _testIds
                                          .where(available.contains)
                                          .toSet();
                                final next = {...current};
                                if (!next.remove(id)) next.add(id);
                                _setScope(next);
                              },
                            ),
                        ];
                        return HorizontalScrollArea(
                          builder: (controller) => SingleChildScrollView(
                            controller: controller,
                            scrollDirection: Axis.horizontal,
                            child: Row(children: chips),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    const FieldLabel(label: 'Chế độ'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ModeCard(
                            icon: AppIcons.practiceMode,
                            title: 'Luyện tập',
                            desc:
                                'Biết đáp án ngay sau mỗi câu, nghe lại thoải mái.',
                            selected: _mode == SessionMode.practice,
                            onTap: () =>
                                setState(() => _mode = SessionMode.practice),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ModeCard(
                            icon: AppIcons.timer,
                            title: 'Thi thử',
                            desc: widget.part <= 4
                                ? 'Ẩn đáp án đến khi nộp, audio nghe 1 lần.'
                                : 'Ẩn đáp án đến khi nộp, được quay lại sửa.',
                            selected: _mode == SessionMode.test,
                            onTap: () =>
                                setState(() => _mode = SessionMode.test),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(modeHelp, style: tt.bodySmall),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              decoration: BoxDecoration(
                color: tokens.surface,
                border: Border(top: BorderSide(color: tokens.border)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '$_count $_unit · ${_mode == SessionMode.practice ? 'Luyện tập' : 'Thi thử'} · $scopeSummary',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall,
                  ),
                  const SizedBox(height: 9),
                  PrimaryButton(
                    label: 'Bắt đầu',
                    icon: AppIcons.play,
                    onPressed: () {
                      ref
                          .read(sessionControllerProvider.notifier)
                          .start(
                            part: widget.part,
                            mode: _mode,
                            count: _count,
                            source: _source,
                            testIds: selected,
                          );
                      context.pop();
                      context.push('/practice/${widget.part}');
                    },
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

class FieldLabel extends StatelessWidget {
  const FieldLabel({super.key, required this.label, this.hint});

  final String label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(child: Text(label, style: tt.labelLarge)),
        if (hint != null)
          Flexible(
            child: Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.labelSmall,
            ),
          ),
      ],
    );
  }
}

class StepperButton extends StatelessWidget {
  const StepperButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPressed,
        child: SizedBox(
          width: 58,
          height: 58,
          child: Icon(
            icon,
            color: onPressed == null ? tokens.text3 : tokens.primaryStrong,
          ),
        ),
      ),
    );
  }
}

class SmallChoiceChip extends StatelessWidget {
  const SmallChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? tokens.primarySoft : tokens.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? tokens.primaryBorder : tokens.border,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: selected ? tokens.primaryStrong : tokens.text2,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class ScopeChoiceChip extends StatelessWidget {
  const ScopeChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.tooltip,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final chip = SmallChoiceChip(
      label: label,
      selected: selected,
      onTap: onTap,
    );
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: tooltip == null ? chip : Tooltip(message: tooltip!, child: chip),
    );
  }
}

class SourceSegmented extends StatelessWidget {
  const SourceSegmented({
    super.key,
    required this.source,
    required this.wrongCount,
    required this.onChanged,
  });

  final SessionSource source;
  final int wrongCount;
  final ValueChanged<SessionSource> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    Widget item(SessionSource value, String label, {bool enabled = true}) {
      final selected = source == value;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: enabled ? () => onChanged(value) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? tokens.primarySoft : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: selected ? tokens.primaryBorder : Colors.transparent,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: !enabled
                    ? tokens.text3
                    : selected
                    ? tokens.primaryStrong
                    : tokens.text2,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.surface2,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              item(SessionSource.fresh, 'Câu mới'),
              const SizedBox(width: 3),
              item(SessionSource.mixed, 'Trộn'),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              item(SessionSource.attempted, 'Đã làm'),
              const SizedBox(width: 3),
              item(
                SessionSource.wrong,
                'Câu sai ($wrongCount)',
                enabled: wrongCount > 0,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ModeCard extends StatelessWidget {
  const ModeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.desc,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String desc;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected ? tokens.primarySoft : tokens.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? tokens.primary : tokens.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: selected ? tokens.primary : tokens.surface2,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    icon,
                    size: 18,
                    color: selected ? tokens.onAccent : tokens.text2,
                  ),
                ),
                const Spacer(),
                AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 140),
                  child: Icon(
                    Icons.check_circle,
                    color: tokens.primary,
                    size: 19,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 3),
            Text(
              desc,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
