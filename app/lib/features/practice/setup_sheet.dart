import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/exam.dart';
import '../../core/models/practice_session.dart';
import '../../core/offline/offline_providers.dart';
import 'scope_store.dart';
import 'session_controller.dart';

/// Tests that have published groups for [part], for the random scope picker.
final partScopeTestsProvider = FutureProvider.autoDispose
    .family<List<String>, int>((ref, part) async {
      final content = ref.watch(contentRepositoryProvider);
      final index = await content.publishedPartIndex(part);
      if (index.byTest.isNotEmpty) return index.testIds;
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
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: _SetupSheet(part: part, initialSource: source),
    ),
  );
}

class _SetupSheet extends ConsumerStatefulWidget {
  const _SetupSheet({required this.part, required this.initialSource});

  final int part;
  final SessionSource initialSource;

  @override
  ConsumerState<_SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends ConsumerState<_SetupSheet> {
  static const _maxCount = 50;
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
      final saved = await ScopeStore.load(widget.part);
      if (!mounted || _touched || saved.isEmpty) return;
      setState(() => _testIds = saved);
    } catch (_) {
      // Local storage unavailable: start with all tests.
    }
  }

  void _setScope(Set<String> next) {
    _touched = true;
    setState(() => _testIds = next);
    ScopeStore.save(widget.part, next).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final groupWord = switch (widget.part) {
      3 || 4 => 'bộ hội thoại/bài nói',
      6 || 7 => 'đoạn',
      _ => 'câu',
    };

    final wrong =
        ref.watch(appUserProvider).value?.stats.forPart(widget.part)?.wrong ??
        0;
    final tests = ref.watch(partScopeTestsProvider(widget.part));
    final available = tests.value;
    final selected = available == null
        ? _testIds
        : _testIds.where(available.contains).toSet();
    final scoped = selected.isNotEmpty;
    final scopeLabel = selected.map(examTestShortLabel).join(', ');

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Luyện Part ${widget.part}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text(
                'Số $groupWord mỗi phiên',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Giảm',
                    icon: const Icon(Icons.remove),
                    onPressed: _count > 1
                        ? () => setState(() => _count--)
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      '$_count',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'Tăng',
                    icon: const Icon(Icons.add),
                    onPressed: _count < _maxCount
                        ? () => setState(() => _count++)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Nguồn câu hỏi',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              SegmentedButton<SessionSource>(
                segments: [
                  const ButtonSegment(
                    value: SessionSource.fresh,
                    label: Text('Câu mới'),
                  ),
                  const ButtonSegment(
                    value: SessionSource.mixed,
                    label: Text('Trộn'),
                  ),
                  ButtonSegment(
                    value: SessionSource.wrong,
                    enabled: wrong > 0,
                    label: Text('Câu sai ($wrong)'),
                  ),
                ],
                selected: {_source},
                onSelectionChanged: (s) => setState(() => _source = s.first),
              ),
              const SizedBox(height: 8),
              Text(switch (_source) {
                SessionSource.fresh =>
                  scoped
                      ? 'Ngẫu nhiên, không lặp lại cho đến khi hết câu '
                            'trong phạm vi đã chọn.'
                      : 'Ngẫu nhiên, không lặp lại cho đến khi hết ngân hàng.',
                SessionSource.mixed =>
                  scoped
                      ? 'Ngẫu nhiên trong các đề đã chọn, kể cả đã làm.'
                      : 'Ngẫu nhiên trong toàn bộ ngân hàng, kể cả đã làm.',
                SessionSource.wrong =>
                  scoped
                      ? 'Ôn các câu đã làm sai trong các đề đã chọn; làm đúng '
                            'sẽ được gỡ khỏi danh sách.'
                      : 'Ôn các câu đã làm sai; làm đúng sẽ được gỡ khỏi danh '
                            'sách.',
                SessionSource.exam =>
                  'Toàn bộ câu của một đề, theo đúng thứ tự.',
              }, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              Text('Phạm vi đề', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 4),
              Text(
                scoped
                    ? 'Chỉ rút câu từ: $scopeLabel.'
                    : 'Rút câu từ tất cả đề có Part ${widget.part}.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              tests.when(
                loading: () => const LinearProgressIndicator(minHeight: 2),
                error: (_, _) => const SizedBox.shrink(),
                data: (ids) {
                  if (ids.isEmpty) return const SizedBox.shrink();
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('Tất cả đề'),
                          selected: !scoped,
                          onSelected: (_) => _setScope({}),
                        ),
                        for (final id in ids) ...[
                          const SizedBox(width: 8),
                          Tooltip(
                            message: examTestTitle(id),
                            child: FilterChip(
                              label: Text(examTestShortLabel(id)),
                              selected: selected.contains(id),
                              onSelected: (on) {
                                final current = available == null
                                    ? _testIds
                                    : _testIds
                                          .where(available.contains)
                                          .toSet();
                                final next = {...current};
                                if (on) {
                                  next.add(id);
                                } else {
                                  next.remove(id);
                                }
                                _setScope(next);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Text('Chế độ', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<SessionMode>(
                segments: const [
                  ButtonSegment(
                    value: SessionMode.practice,
                    label: Text('Luyện tập'),
                    icon: Icon(Icons.school_outlined),
                  ),
                  ButtonSegment(
                    value: SessionMode.test,
                    label: Text('Thi thử'),
                    icon: Icon(Icons.timer_outlined),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
              const SizedBox(height: 8),
              Text(
                _mode == SessionMode.practice
                    ? 'Biết đáp án ngay sau mỗi câu, nghe lại thoải mái.'
                    : widget.part <= 4
                    ? 'Không xem đáp án đến khi nộp bài, audio nghe 1 lần.'
                    : 'Không xem đáp án đến khi nộp bài, được quay lại sửa '
                          'đáp án.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: const Text('Bắt đầu'),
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
      ),
    );
  }
}
