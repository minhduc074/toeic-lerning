import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/practice_session.dart';
import 'session_controller.dart';

/// Bottom sheet to configure a practice session for [part].
Future<void> showSessionSetup(BuildContext context, int part) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: _SetupSheet(part: part),
    ),
  );
}

class _SetupSheet extends ConsumerStatefulWidget {
  const _SetupSheet({required this.part});

  final int part;

  @override
  ConsumerState<_SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends ConsumerState<_SetupSheet> {
  int _count = 5;
  SessionMode _mode = SessionMode.practice;

  bool get _isListening => widget.part <= 4;

  @override
  Widget build(BuildContext context) {
    final groupWord = switch (widget.part) {
      3 || 4 => 'bộ hội thoại/bài nói',
      6 || 7 => 'đoạn',
      _ => 'câu',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Luyện Part ${widget.part}',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Text('Số $groupWord mỗi phiên',
              style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: [
              for (final n in [3, 5, 10])
                ButtonSegment(value: n, label: Text('$n')),
            ],
            selected: {_count},
            onSelectionChanged: (s) => setState(() => _count = s.first),
          ),
          const SizedBox(height: 16),
          Text('Chế độ', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<SessionMode>(
            segments: const [
              ButtonSegment(
                  value: SessionMode.practice,
                  label: Text('Luyện tập'),
                  icon: Icon(Icons.school_outlined)),
              ButtonSegment(
                  value: SessionMode.test,
                  label: Text('Thi thử'),
                  icon: Icon(Icons.timer_outlined)),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 8),
          Text(
            _mode == SessionMode.practice
                ? 'Biết đáp án ngay sau mỗi câu, nghe lại thoải mái.'
                : 'Không xem đáp án đến khi kết thúc, audio nghe 1 lần.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('Bắt đầu'),
            onPressed: () {
              ref.read(sessionControllerProvider.notifier).start(
                  part: widget.part, mode: _mode, count: _count);
              context.pop();
              context.push('/practice/${widget.part}');
            },
          ),
          if (_isListening) ...[
            const SizedBox(height: 8),
            Text('Câu hỏi được chọn ngẫu nhiên, không lặp lại cho đến khi hết ngân hàng.',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
