import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/firebase/providers.dart';
import '../../core/models/exam.dart';
import '../../core/models/study_group.dart';
import '../exam/exam_setup.dart';

Future<void> showGroupRoundSetup(BuildContext context, StudyGroup group) async {
  final rid = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _GroupRoundSetupSheet(group: group),
  );
  if (rid != null && context.mounted) {
    context.push('/groups/${group.id}/rounds/$rid');
  }
}

class _GroupRoundSetupSheet extends ConsumerStatefulWidget {
  const _GroupRoundSetupSheet({required this.group});

  final StudyGroup group;

  @override
  ConsumerState<_GroupRoundSetupSheet> createState() =>
      _GroupRoundSetupSheetState();
}

class _GroupRoundSetupSheetState extends ConsumerState<_GroupRoundSetupSheet> {
  late final _fromController = TextEditingController(
    text: '${ExamSection.reading.firstQuestionNo}',
  );
  late final _toController = TextEditingController(
    text: '${ExamSection.reading.lastQuestionNo}',
  );
  ExamSection _section = ExamSection.reading;
  String? _testId;
  bool _leaderAudio = false;
  bool _creating = false;
  String? _error;

  int get _from => int.tryParse(_fromController.text) ?? 0;
  int get _to => int.tryParse(_toController.text) ?? 0;
  int get _questionCount => _to - _from + 1;

  String? get _rangeError {
    final section = _section;
    if (_from < section.firstQuestionNo || _to > section.lastQuestionNo) {
      return 'Chọn trong khoảng câu ${section.firstQuestionNo}–'
          '${section.lastQuestionNo}.';
    }
    if (_from > _to) return 'Câu bắt đầu phải nhỏ hơn hoặc bằng câu kết thúc.';
    return null;
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  void _setPartRange(int part) {
    final (from, to) = partQuestionRanges[part]!;
    _fromController.text = '$from';
    _toController.text = '$to';
    setState(() {});
  }

  bool _isPartRange(int part) {
    final (from, to) = partQuestionRanges[part]!;
    return _from == from && _to == to;
  }

  Widget _rangeField(TextEditingController controller, String label) =>
      TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label, isDense: true),
        onChanged: (_) => setState(() => _error = null),
      );

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(examCatalogProvider);
    final rangeError = _rangeError;
    final colors = Theme.of(context).colorScheme;
    final accent = _section == ExamSection.reading
        ? colors.secondary
        : colors.primary;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            0,
            24,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Bài mới · ${widget.group.name}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Chọn đề và dải câu liên tiếp. Có thể chọn nhanh theo Part.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              SegmentedButton<ExamSection>(
                segments: [
                  for (final section in ExamSection.values)
                    ButtonSegment(value: section, label: Text(section.label)),
                ],
                selected: {_section},
                onSelectionChanged: (selection) {
                  final section = selection.first;
                  setState(() {
                    _section = section;
                    _fromController.text = '${section.firstQuestionNo}';
                    _toController.text = '${section.lastQuestionNo}';
                    _testId = null;
                  });
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Phạm vi câu',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _rangeField(_fromController, 'Từ câu')),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('–'),
                  ),
                  Expanded(child: _rangeField(_toController, 'Đến câu')),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final part in _section.parts)
                    ChoiceChip(
                      label: Text(
                        'P$part ${partQuestionRanges[part]!.$1}–'
                        '${partQuestionRanges[part]!.$2}',
                      ),
                      selected: _isPartRange(part),
                      onSelected: (_) {
                        _error = null;
                        _setPartRange(part);
                      },
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 12),
                child: Text(
                  rangeError ??
                      'Bài nhóm sẽ dùng đúng câu $_from–$_to. '
                          'Điểm được ẩn mặc định.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: rangeError == null
                        ? colors.onSurfaceVariant
                        : colors.error,
                  ),
                ),
              ),
              if (_section == ExamSection.listening)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _leaderAudio,
                  onChanged: (value) => setState(() => _leaderAudio = value),
                  title: const Text('Phát audio trên máy tôi cho cả phòng'),
                  subtitle: const Text(
                    'Thành viên có thể nghe loa hoặc tự nghe trên máy mình.',
                  ),
                ),
              catalog.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Column(
                  children: [
                    Text('Không tải được danh sách đề: $error'),
                    TextButton.icon(
                      onPressed: () => ref.invalidate(examCatalogProvider),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Thử lại'),
                    ),
                  ],
                ),
                data: (tests) {
                  final available = [
                    for (final test in tests)
                      if (!test.statusFor(_section).isEmpty) test,
                  ];
                  if (available.isEmpty) {
                    return Column(
                      children: [
                        Text(
                          'Chưa có đề ${_section.label} nào có dữ liệu.',
                          textAlign: TextAlign.center,
                        ),
                        TextButton.icon(
                          onPressed: () => ref.invalidate(examCatalogProvider),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Tải lại danh sách đề'),
                        ),
                      ],
                    );
                  }
                  final selectedId =
                      available
                          .where((test) => test.testId == _testId)
                          .firstOrNull
                          ?.testId ??
                      available.first.testId;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: selectedId,
                        decoration: const InputDecoration(
                          labelText: 'Đề',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          for (final test in available)
                            DropdownMenuItem(
                              value: test.testId,
                              child: Text(
                                '${test.title} · '
                                '${test.statusFor(_section).questionCount} câu',
                              ),
                            ),
                        ],
                        onChanged: (value) => setState(() {
                          _testId = value;
                          _error = null;
                        }),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: rangeError != null || _creating
                            ? null
                            : () => _createRound(selectedId),
                        icon: _creating
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(Icons.groups_2_outlined, color: accent),
                        label: Text(_creating ? 'Đang tạo…' : 'Tạo phòng chờ'),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.error),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createRound(String testId) async {
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final all = await ref
          .read(groupRepositoryProvider)
          .publishedExamGroups(testId, _section);
      final selected = groupsInRange(
        dedupeExamGroups(all),
        from: _from,
        to: _to,
      );
      final questionNumbers = [
        for (final group in selected)
          for (final question in group.questions) question.no,
      ]..sort();
      final expected = List.generate(_questionCount, (i) => _from + i);
      if (questionNumbers.length != expected.length ||
          List.generate(
            questionNumbers.length,
            (i) => questionNumbers[i] == expected[i],
          ).contains(false)) {
        throw StateError(
          'Đề chưa có đủ câu liên tiếp trong phạm vi $_from–$_to.',
        );
      }

      final uid = ref.read(authStateProvider).value?.uid;
      if (uid == null) throw StateError('Bạn cần đăng nhập lại.');
      final rid = await ref
          .read(studyGroupRepositoryProvider)
          .createRound(
            group: widget.group,
            createdBy: uid,
            testId: testId,
            section: _section,
            qStart: _from,
            qEnd: _to,
            groupIds: [for (final group in selected) group.id],
            questionCount: questionNumbers.length,
            leaderAudio: _leaderAudio,
          );
      if (mounted) Navigator.of(context).pop(rid);
    } catch (error) {
      if (mounted) {
        final message = error is StateError ? error.message : '$error';
        setState(() {
          _creating = false;
          _error = 'Không tạo được bài: $message';
        });
      }
    }
  }
}
