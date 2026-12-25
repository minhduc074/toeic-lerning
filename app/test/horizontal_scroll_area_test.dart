import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toeic_app/core/ui/horizontal_scroll_area.dart';

void main() {
  testWidgets('mouse wheel scrolls a horizontal strip on web-like input', (
    t,
  ) async {
    t.view.physicalSize = const Size(400, 240);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    ScrollController? controller;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HorizontalScrollArea(
            height: 48,
            builder: (c) {
              controller = c;
              return ListView(
                controller: c,
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < 10; i++)
                    SizedBox(width: 100, child: Text('item $i')),
                ],
              );
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(controller!.position.pixels, 0);

    final center = t.getCenter(find.byType(HorizontalScrollArea));
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await t.sendEventToBinding(mouse.addPointer(location: center));
    await t.sendEventToBinding(mouse.hover(center));
    await t.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
    await t.pump();

    expect(controller!.position.pixels, greaterThan(0));
    expect(controller!.position.pixels, lessThanOrEqualTo(120));
  });

  testWidgets('mouse drag scrolls a horizontal strip on web-like input', (
    t,
  ) async {
    t.view.physicalSize = const Size(400, 240);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    ScrollController? controller;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HorizontalScrollArea(
            height: 48,
            builder: (c) {
              controller = c;
              return ListView(
                controller: c,
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < 10; i++)
                    SizedBox(width: 100, child: Text('item $i')),
                ],
              );
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();

    final center = t.getCenter(find.byType(HorizontalScrollArea));
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: center);
    await mouse.down(center);
    await mouse.moveBy(const Offset(-120, 0));
    await mouse.up();
    await t.pump();

    expect(controller!.position.pixels, greaterThan(0));
  });
}
