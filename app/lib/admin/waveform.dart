import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Static waveform used in import review. Peaks are produced offline by
/// `ingest-audio`; older clips show a muted placeholder instead of pretending
/// to be a real waveform.
class WaveformPanel extends StatelessWidget {
  const WaveformPanel({super.key, required this.peaks, required this.seed});

  final List<double>? peaks;
  final String seed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final seedValue = seed.codeUnits.fold<int>(0, (a, b) => a + b);
    return Container(
      height: 96,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: WaveformPainter(
                peaks: peaks,
                seed: seedValue,
                color: peaks == null ? scheme.outline : scheme.primary,
              ),
            ),
          ),
          if (peaks == null)
            Positioned(
              right: 10,
              bottom: 8,
              child: Text(
                'chưa có peaks.json — placeholder',
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: scheme.outline),
              ),
            ),
        ],
      ),
    );
  }
}

class WaveformPainter extends CustomPainter {
  const WaveformPainter({
    required this.peaks,
    required this.seed,
    required this.color,
  });

  final List<double>? peaks;
  final int seed;
  final Color color;

  double _pseudoPeak(int i) {
    final x = math.sin((i + 1) * 12.9898 + seed * 0.171) * 43758.5453;
    return 0.18 + x.remainder(1).abs() * 0.62;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8;
    const step = 3.0;
    final count = (size.width / step).ceil();
    final center = size.height / 2;
    for (var i = 0; i < count; i++) {
      final x = i * step + 1;
      final double peak;
      if (peaks == null) {
        peak = _pseudoPeak(i);
      } else {
        final start = (i / count * peaks!.length).floor();
        var end = ((i + 1) / count * peaks!.length).ceil();
        if (end <= start) end = start + 1;
        var v = 0.0;
        for (var j = start; j < end && j < peaks!.length; j++) {
          v = math.max(v, peaks![j]);
        }
        peak = v.clamp(0.03, 1.0);
      }
      final half = math.max(1.5, peak * size.height * 0.44);
      canvas.drawLine(
        Offset(x, center - half),
        Offset(x, center + half),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(WaveformPainter oldDelegate) =>
      oldDelegate.peaks != peaks ||
      oldDelegate.seed != seed ||
      oldDelegate.color != color;
}
