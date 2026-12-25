import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_icons.dart';
import 'part_accent.dart';

class PartChip extends StatelessWidget {
  const PartChip({super.key, required this.part, this.compact = false});

  final int part;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = partAccentColors(context, part);
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: colors.accent,
      fontWeight: FontWeight.w700,
    );
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: colors.soft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.border),
      ),
      child: Text('P$part', style: style),
    );
  }
}

class TestBadge extends StatelessWidget {
  const TestBadge({super.key, required this.testId, this.tone});

  final String testId;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: tokens.surface2,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: tokens.border),
      ),
      child: Text(
        testId.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: tone ?? tokens.text2,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class MetaPill extends StatelessWidget {
  const MetaPill({
    super.key,
    required this.icon,
    required this.label,
    this.color,
    this.background,
    this.borderColor,
  });

  final IconData icon;
  final String label;
  final Color? color;
  final Color? background;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final c = color ?? tokens.text2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background ?? tokens.surface2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor ?? tokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: c),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: c,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class CountdownPill extends StatelessWidget {
  const CountdownPill({
    super.key,
    required this.seconds,
    this.icon = AppIcons.timer,
    this.urgent = false,
    this.inverse = false,
  });

  final int seconds;
  final IconData icon;
  final bool urgent;
  final bool inverse;

  static String format(int seconds) {
    final s = seconds < 0 ? 0 : seconds;
    final m = s ~/ 60;
    final rem = s % 60;
    return '${m.toString().padLeft(2, '0')}:${rem.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = inverse
        ? Colors.white
        : urgent
        ? tokens.wrong
        : tokens.text;
    final bg = inverse
        ? Colors.white.withValues(alpha: 0.16)
        : urgent
        ? tokens.wrongSoft
        : tokens.surface2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: inverse
              ? Colors.white.withValues(alpha: 0.24)
              : urgent
              ? tokens.wrongBorder
              : tokens.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            format(seconds),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular progress indicator used by Home streak/weekly stat and Result.
class RingProgress extends StatelessWidget {
  const RingProgress({
    super.key,
    required this.value,
    required this.center,
    this.size = 76,
    this.strokeWidth = 7,
    this.color,
    this.trackColor,
    this.animate = false,
  });

  final double value;
  final Widget center;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clamped = value.clamp(0.0, 1.0).toDouble();
    final ringColor = color ?? tokens.primary;
    Widget ring = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          value: clamped,
          color: ringColor,
          trackColor: trackColor ?? tokens.surface3,
          strokeWidth: strokeWidth,
        ),
        child: Center(child: center),
      ),
    );
    if (animate) {
      ring = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: clamped),
        duration: const Duration(milliseconds: 760),
        curve: const Cubic(0.22, 1, 0.36, 1),
        builder: (context, v, _) => SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _RingPainter(
              value: v,
              color: ringColor,
              trackColor: trackColor ?? tokens.surface3,
              strokeWidth: strokeWidth,
            ),
            child: Center(child: center),
          ),
        ),
      );
    }
    return ring;
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.value,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double value;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = math.min(size.width, size.height) / 2 - strokeWidth / 2;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.strokeWidth != strokeWidth;
}
