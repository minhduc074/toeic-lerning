import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/motion.dart';

class SwipeNavigationSurface extends StatefulWidget {
  const SwipeNavigationSurface({
    super.key,
    required this.child,
    this.onSwipePrevious,
    this.onSwipeNext,
    this.enabled = true,
    this.edgeGuard = 28,
    this.minDistance = 72,
    this.minVelocity = 650,
    this.minFlingDistance = 32,
  });

  final Widget child;
  final VoidCallback? onSwipePrevious;
  final VoidCallback? onSwipeNext;
  final bool enabled;
  final double edgeGuard;
  final double minDistance;
  final double minVelocity;
  final double minFlingDistance;

  @override
  State<SwipeNavigationSurface> createState() => _SwipeNavigationSurfaceState();
}

class _SwipeNavigationSurfaceState extends State<SwipeNavigationSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _settle;
  bool _dragging = false;
  bool _ignored = false;
  double _distance = 0;
  double _dragOffset = 0;
  double _settleFrom = 0;

  @override
  void initState() {
    super.initState();
    _settle = AnimationController(vsync: this, value: 1);
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  double get _visualOffset {
    if (_dragging) return _dragOffset;
    return _settleFrom * (1 - AppMotion.easeOut.transform(_settle.value));
  }

  void _onStart(DragStartDetails details) {
    _settle.stop();
    _settleFrom = 0;
    _dragging = true;
    _distance = 0;
    _dragOffset = 0;
    final width = MediaQuery.sizeOf(context).width;
    final x = details.globalPosition.dx;
    _ignored = x < widget.edgeGuard || x > width - widget.edgeGuard;
  }

  void _onUpdate(DragUpdateDetails details) {
    if (_ignored) return;
    _distance += details.delta.dx;
    setState(() {
      _dragOffset = (_distance * 0.18).clamp(-28.0, 28.0).toDouble();
    });
  }

  void _onEnd(DragEndDetails details) {
    if (_ignored) {
      _dragging = false;
      _dragOffset = 0;
      return;
    }
    final velocity = details.primaryVelocity ?? 0;
    final committed =
        _distance.abs() >= widget.minDistance ||
        (velocity.abs() >= widget.minVelocity &&
            _distance.abs() >= widget.minFlingDistance);
    _dragging = false;
    _settleFrom = _dragOffset;
    _settle.duration = AppMotion.duration(context, AppMotion.fast);
    _settle.forward(from: 0);
    if (!committed) return;
    if (_distance < 0) {
      widget.onSwipeNext?.call();
    } else {
      widget.onSwipePrevious?.call();
    }
  }

  void _onCancel() {
    _dragging = false;
    _ignored = false;
    _settleFrom = _dragOffset;
    _settle.duration = AppMotion.duration(context, AppMotion.fast);
    _settle.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final enabled =
        widget.enabled &&
        (widget.onSwipePrevious != null || widget.onSwipeNext != null);
    return RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: enabled
          ? {
              HorizontalDragGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    HorizontalDragGestureRecognizer
                  >(
                    () => HorizontalDragGestureRecognizer(
                      supportedDevices: const {
                        PointerDeviceKind.touch,
                        PointerDeviceKind.stylus,
                      },
                    ),
                    (recognizer) => recognizer
                      ..dragStartBehavior = DragStartBehavior.down
                      ..onStart = _onStart
                      ..onUpdate = _onUpdate
                      ..onEnd = _onEnd
                      ..onCancel = _onCancel,
                  ),
            }
          : const {},
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _settle,
          child: widget.child,
          builder: (context, child) => Transform.translate(
            offset: Offset(_visualOffset, 0),
            child: child,
          ),
        ),
      ),
    );
  }
}
