import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'continuous_listening.dart';

class ContinuousListeningBar extends StatelessWidget {
  const ContinuousListeningBar({
    super.key,
    required this.controller,
    required this.visibleGroupIndex,
    required this.onReturnToAudio,
  });

  final ContinuousListeningController controller;
  final int visibleGroupIndex;
  final VoidCallback onReturnToAudio;

  String _rangeLabel() {
    final group = controller.playbackGroup;
    if (group == null || group.questions.isEmpty) return 'audio';
    final numbers = group.questions.map((q) => q.no).toList();
    return numbers.length == 1
        ? 'Câu ${numbers.first}'
        : 'Câu ${numbers.first}–${numbers.last}';
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final tokens = context.tokens;
      final tt = Theme.of(context).textTheme;
      final completed = controller.completed;
      final preparing = controller.preparing;
      final error = controller.error;
      final diverged =
          !completed &&
          controller.playbackGroupIndex != visibleGroupIndex &&
          controller.ready;
      final duration = controller.duration;
      final value = completed
          ? 1.0
          : duration == null || duration.inMilliseconds == 0
          ? 0.0
          : (controller.position.inMilliseconds / duration.inMilliseconds)
                .clamp(0.0, 1.0)
                .toDouble();

      final status = completed
          ? 'Đã nghe hết — kiểm tra rồi nộp bài'
          : preparing
          ? 'Đang chuẩn bị audio...'
          : error != null
          ? error
          : controller.autoplayBlocked && !controller.playing
          ? 'Nhấn phát để bắt đầu Listening'
          : '${controller.playing ? 'Đang phát' : 'Đã tạm dừng'} · ${_rangeLabel()}';

      return Material(
        color: tokens.surface,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _PlayButton(controller: controller),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          status,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.labelMedium?.copyWith(
                            color: error != null ? tokens.wrong : tokens.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 4,
                            color: tokens.primary,
                            backgroundColor: tokens.surface2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (error != null)
                    TextButton(
                      onPressed: controller.retry,
                      child: const Text('Thử lại'),
                    ),
                ],
              ),
              if (diverged)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onReturnToAudio,
                    icon: const Icon(Icons.headphones_outlined, size: 16),
                    label: Text('Đang xem câu khác · Về câu đang phát'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      visualDensity: VisualDensity.compact,
                      foregroundColor: tokens.primaryStrong,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.controller});

  final ContinuousListeningController controller;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final preparing = controller.preparing;
    final completed = controller.completed;
    final enabled = controller.canToggle;
    final icon = completed
        ? Icons.check_rounded
        : controller.playing
        ? Icons.pause_rounded
        : Icons.play_arrow_rounded;
    final tooltip = completed
        ? 'Đã nghe hết'
        : controller.playing
        ? 'Tạm dừng (Space)'
        : 'Phát (Space)';
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: enabled ? controller.toggle : null,
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: enabled ? tokens.brandMarkGradient : null,
            color: enabled ? null : tokens.surface2,
            shape: BoxShape.circle,
          ),
          child: preparing
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.primaryStrong,
                  ),
                )
              : Icon(
                  icon,
                  size: 22,
                  color: enabled ? tokens.onAccent : tokens.text3,
                ),
        ),
      ),
    );
  }
}
