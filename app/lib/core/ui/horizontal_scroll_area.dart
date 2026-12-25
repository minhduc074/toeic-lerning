import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Horizontal scroller that also works with a desktop mouse.
///
/// Flutter's nested vertical scrollables usually win mouse-wheel events on web,
/// and mouse dragging is disabled by default. This wrapper maps wheel deltas to
/// horizontal movement while the strip can still scroll, enables mouse drag,
/// and shows a small draggable scrollbar on web.
class HorizontalScrollArea extends StatefulWidget {
  const HorizontalScrollArea({super.key, required this.builder, this.height});

  final Widget Function(ScrollController controller) builder;
  final double? height;

  @override
  State<HorizontalScrollArea> createState() => _HorizontalScrollAreaState();
}

class _HorizontalScrollAreaState extends State<HorizontalScrollArea> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _canScroll(double delta) {
    if (!_controller.hasClients || delta == 0) return false;
    final position = _controller.position;
    if (delta > 0) return position.pixels < position.maxScrollExtent;
    return position.pixels > position.minScrollExtent;
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    var delta = event.scrollDelta.dx;
    if (delta == 0) delta = event.scrollDelta.dy;
    if (!_canScroll(delta)) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      if (!_controller.hasClients) return;
      final position = _controller.position;
      final target = (position.pixels + delta)
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      position.jumpTo(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final child = MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: Scrollbar(
        controller: _controller,
        thumbVisibility: kIsWeb,
        interactive: true,
        thickness: 3,
        radius: const Radius.circular(99),
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: const {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.stylus,
              PointerDeviceKind.trackpad,
            },
          ),
          child: Listener(
            onPointerSignal: _onPointerSignal,
            child: widget.builder(_controller),
          ),
        ),
      ),
    );
    if (widget.height == null) return child;
    return SizedBox(height: widget.height, child: child);
  }
}
