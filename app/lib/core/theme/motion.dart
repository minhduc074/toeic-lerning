import 'dart:ui' show clampDouble;

import 'package:flutter/widgets.dart';

/// Motion tokens from the Blue Study design lab.
abstract final class AppMotion {
  static const micro = Duration(milliseconds: 140);
  static const fast = Duration(milliseconds: 180);
  static const base = Duration(milliseconds: 240);
  static const panel = Duration(milliseconds: 300);
  static const score = Duration(milliseconds: 760);

  static const easeOut = Cubic(0.22, 1, 0.36, 1);
  static const easeSoft = Cubic(0.4, 0, 0.2, 1);
  static const easeSpring = Cubic(0.34, 1.56, 0.64, 1);

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  /// Collapse animation duration when reduced motion is enabled.
  static Duration duration(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;

  /// Scale any time-based motion value according to platform accessibility.
  static double timeScale(BuildContext context) => reduced(context)
      ? 0
      : clampDouble(MediaQuery.textScalerOf(context).scale(1), 0.5, 2);

  static AnimationController controller({
    required TickerProvider vsync,
    required Duration duration,
    required BuildContext context,
  }) => AnimationController(
    vsync: vsync,
    duration: AppMotion.duration(context, duration),
  );
}

/// Drop-in replacement for [AnimatedContainer] that honours reduced motion.
class ReducedAnimatedContainer extends StatelessWidget {
  const ReducedAnimatedContainer({
    super.key,
    required this.duration,
    this.curve = Curves.linear,
    this.alignment,
    this.padding,
    this.color,
    this.decoration,
    this.foregroundDecoration,
    this.width,
    this.height,
    this.constraints,
    this.margin,
    this.transform,
    this.transformAlignment,
    this.clipBehavior = Clip.none,
    this.child,
  });

  final Duration duration;
  final Curve curve;
  final AlignmentGeometry? alignment;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Decoration? decoration;
  final Decoration? foregroundDecoration;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final EdgeInsetsGeometry? margin;
  final Matrix4? transform;
  final AlignmentGeometry? transformAlignment;
  final Clip clipBehavior;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final effectiveDuration = AppMotion.duration(context, duration);
    if (effectiveDuration == Duration.zero) {
      return Container(
        alignment: alignment,
        padding: padding,
        color: color,
        decoration: decoration,
        foregroundDecoration: foregroundDecoration,
        width: width,
        height: height,
        constraints: constraints,
        margin: margin,
        transform: transform,
        transformAlignment: transformAlignment,
        clipBehavior: clipBehavior,
        child: child,
      );
    }
    return AnimatedContainer(
      duration: effectiveDuration,
      curve: curve,
      alignment: alignment,
      padding: padding,
      color: color,
      decoration: decoration,
      foregroundDecoration: foregroundDecoration,
      width: width,
      height: height,
      constraints: constraints,
      margin: margin,
      transform: transform,
      transformAlignment: transformAlignment,
      clipBehavior: clipBehavior,
      child: child,
    );
  }
}
