import 'package:flutter/material.dart';

import '../theme/motion.dart';
import 'app_icons.dart';

/// Full-screen pinch/double-tap image viewer shared by P1/P3/P4/P7 visuals.
Future<void> showFullScreenImage(
  BuildContext context, {
  required ImageProvider image,
  String? heroTag,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: true,
      barrierColor: Colors.black,
      transitionDuration: AppMotion.base,
      reverseTransitionDuration: AppMotion.fast,
      pageBuilder: (_, _, _) =>
          _FullScreenImagePage(image: image, heroTag: heroTag),
      transitionsBuilder: (context, animation, _, child) {
        if (AppMotion.reduced(context)) return child;
        return FadeTransition(opacity: animation, child: child);
      },
    ),
  );
}

class _FullScreenImagePage extends StatefulWidget {
  const _FullScreenImagePage({required this.image, this.heroTag});

  final ImageProvider image;
  final String? heroTag;

  @override
  State<_FullScreenImagePage> createState() => _FullScreenImagePageState();
}

class _FullScreenImagePageState extends State<_FullScreenImagePage> {
  final _controller = TransformationController();
  TapDownDetails? _doubleTapDetails;

  void _handleDoubleTap() {
    final position = _doubleTapDetails?.localPosition ?? Offset.zero;
    final current = _controller.value.getMaxScaleOnAxis();
    if (current > 1.05) {
      _controller.value = Matrix4.identity();
      return;
    }
    const scale = 2.4;
    final x = -position.dx * (scale - 1);
    final y = -position.dy * (scale - 1);
    _controller.value = Matrix4.identity()
      ..translate(x, y)
      ..scale(scale);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget image = Image(
      image: widget.image,
      fit: BoxFit.contain,
      width: double.infinity,
      height: double.infinity,
    );
    if (widget.heroTag != null) {
      image = Hero(tag: widget.heroTag!, child: image);
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onDoubleTapDown: (details) => _doubleTapDetails = details,
                onDoubleTap: _handleDoubleTap,
                child: InteractiveViewer(
                  transformationController: _controller,
                  minScale: 1,
                  maxScale: 5,
                  child: image,
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: IconButton.filled(
                tooltip: 'Đóng',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(AppIcons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
