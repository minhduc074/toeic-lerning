import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/motion.dart';

/// Standard Blue Study route transition: soft fade + small vertical drift.
Page<T> blueStudyPage<T>({
  required LocalKey key,
  required Widget child,
  bool instant = false,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: instant ? Duration.zero : AppMotion.base,
    reverseTransitionDuration: instant ? Duration.zero : AppMotion.fast,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (instant || AppMotion.reduced(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.easeOut,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
