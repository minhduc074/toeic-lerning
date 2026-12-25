import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/firebase/providers.dart';
import 'package:toeic_app/core/theme/app_theme.dart';
import 'package:toeic_app/core/ui/swipe_navigation_surface.dart';
import 'package:toeic_app/features/home/main_shell.dart';

Widget swipeApp({
  VoidCallback? onPrevious,
  VoidCallback? onNext,
  Widget? child,
}) => MaterialApp(
  theme: AppTheme.learnerLight(),
  home: Scaffold(
    body: SwipeNavigationSurface(
      onSwipePrevious: onPrevious,
      onSwipeNext: onNext,
      child: child ?? const SizedBox.expand(),
    ),
  ),
);

void main() {
  testWidgets('touch swipe calls previous/next callbacks', (t) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    var previous = 0;
    var next = 0;
    await t.pumpWidget(
      swipeApp(onPrevious: () => previous++, onNext: () => next++),
    );

    await t.drag(find.byType(SwipeNavigationSurface), const Offset(-160, 0));
    await t.pumpAndSettle();
    expect(next, 1);
    expect(previous, 0);

    await t.drag(find.byType(SwipeNavigationSurface), const Offset(160, 0));
    await t.pumpAndSettle();
    expect(next, 1);
    expect(previous, 1);
  });

  testWidgets('short/vertical/mouse/edge drags do not commit', (t) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    var next = 0;
    await t.pumpWidget(swipeApp(onNext: () => next++));
    final surface = find.byType(SwipeNavigationSurface);

    await t.drag(surface, const Offset(-40, 0));
    await t.pumpAndSettle();
    expect(next, 0);

    await t.drag(surface, const Offset(0, -160));
    await t.pumpAndSettle();
    expect(next, 0);

    final center = t.getCenter(surface);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: center);
    await mouse.down(center);
    await mouse.moveBy(const Offset(-160, 0));
    await mouse.up();
    await t.pumpAndSettle();
    expect(next, 0);

    await t.dragFrom(const Offset(10, 400), const Offset(-160, 0));
    await t.pumpAndSettle();
    expect(next, 0);
  });

  testWidgets('nested horizontal scroller wins over parent swipe', (t) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final controller = ScrollController();
    addTearDown(controller.dispose);
    var next = 0;
    await t.pumpWidget(
      swipeApp(
        onNext: () => next++,
        child: ListView(
          controller: controller,
          scrollDirection: Axis.horizontal,
          children: [
            for (var i = 0; i < 10; i++)
              SizedBox(width: 100, child: Text('item $i')),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();

    await t.drag(find.byType(ListView), const Offset(-160, 0));
    await t.pumpAndSettle();
    expect(next, 0);
    expect(controller.offset, greaterThan(0));
  });

  testWidgets('horizontal slider wins over parent swipe', (t) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    var next = 0;
    var value = 0.5;
    await t.pumpWidget(
      swipeApp(
        onNext: () => next++,
        child: StatefulBuilder(
          builder: (context, setState) => Center(
            child: Slider(
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();

    await t.drag(find.byType(Slider), const Offset(-100, 0));
    await t.pumpAndSettle();
    expect(next, 0);
    expect(value, lessThan(0.5));
  });

  testWidgets('mobile shell swipe changes main tabs without wrap', (t) async {
    t.view.physicalSize = const Size(390, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(null)),
        appUserProvider.overrideWith((ref) => Stream.value(null)),
      ],
    );
    addTearDown(container.dispose);

    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.learnerLight(),
          home: const MainShell(),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(container.read(mainTabProvider), 0);
    await t.drag(find.byType(SwipeNavigationSurface), const Offset(-160, 0));
    await t.pumpAndSettle();
    expect(container.read(mainTabProvider), 1);

    await t.drag(find.byType(SwipeNavigationSurface), const Offset(160, 0));
    await t.pumpAndSettle();
    expect(container.read(mainTabProvider), 0);

    container.read(mainTabProvider.notifier).select(4);
    await t.pumpAndSettle();
    await t.drag(find.byType(SwipeNavigationSurface), const Offset(-160, 0));
    await t.pumpAndSettle();
    expect(container.read(mainTabProvider), 4);
  });
}
