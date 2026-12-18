import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idealapp/features/mvp/deal_panel.dart';

void main() {
  Future<void> mount(WidgetTester tester, {double height = 844}) async {
    tester.view.physicalSize = Size(390, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DealPanel(
            top: 161,
            bottom: 84,
            controls: (white) => SizedBox(
              height: 161,
              child: Text(white ? 'White' : 'Transparent'),
            ),
            mapBuilder: (onDrag, _) => GestureDetector(
              onPanStart: (_) => onDrag(),
              child: const ColoredBox(key: Key('map'), color: Colors.blue),
            ),
            itemCount: 20,
            actions: const SizedBox.shrink(),
            empty: const SizedBox.shrink(),
            itemBuilder: (_, i, h) => SizedBox(
              height: h,
              child: Center(child: Text('Deal $i')),
            ),
          ),
        ),
      ),
    );
  }

  final title = find.text('Browse all deals');
  testWidgets('long pull from the map can reach the full list in one gesture', (
    tester,
  ) async {
    await mount(tester);
    await tester.dragFrom(const Offset(100, 272), const Offset(48, 5));
    await tester.pumpAndSettle();
    expect(find.text('Deal 0').hitTestable(), findsNothing);
    await tester.drag(title, const Offset(0, -460));
    await tester.pumpAndSettle();
    expect(find.text('White'), findsOneWidget);
    expect(find.byKey(const Key('map')), findsNothing);
    await tester.drag(title, const Offset(0, 10));
    await tester.pumpAndSettle();
    expect(find.text('Deal 1').hitTestable(), findsOneWidget);
    expect(find.text('Deal 2').hitTestable(), findsNothing);
  });
  testWidgets('short upward pull opens all deals from either map position', (
    tester,
  ) async {
    await mount(tester);
    final start = tester.getTopLeft(title).dy;
    expect(tester.getBottomLeft(find.text('Deal 1')).dy, lessThan(760));
    expect(tester.getTopLeft(find.text('Deal 2')).dy, greaterThan(760));
    await tester.dragFrom(const Offset(100, 272), const Offset(48, 5));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, greaterThan(690));
    expect(tester.getTopLeft(find.text('Deal 0')).dy, greaterThan(760));
    await tester.drag(title, const Offset(0, -15));
    await tester.pumpAndSettle();
    expect(find.text('White'), findsOneWidget);
    await tester.drag(find.text('Map'), const Offset(0, 14));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, closeTo(start, .5));
    await tester.drag(find.text('Deal 1'), const Offset(0, -15));
    await tester.pumpAndSettle();
    expect(find.text('White'), findsOneWidget);
    expect(find.byKey(const Key('map')), findsNothing);
    expect(tester.getTopLeft(title).dy, closeTo(189, 1));
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, closeTo(start, .5));
    expect(find.text('Transparent'), findsOneWidget);
  });
  testWidgets(
    'scroll up normally then a slight pull anywhere follows the finger and snaps to preview',
    (tester) async {
      await mount(tester);
      final initial = tester.getTopLeft(title).dy;
      await tester.tap(title);
      await tester.pumpAndSettle();
      final full = tester.getTopLeft(title).dy;
      await tester.timedDragFrom(
        const Offset(170, 600),
        const Offset(0, -200),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title).dy, full);
      expect(tester.getTopLeft(find.text('Deal 2')).dy, lessThan(420));
      final drag = await tester.startGesture(const Offset(110, 500));
      await drag.moveBy(const Offset(0, 12));
      await tester.pump();
      expect(tester.getTopLeft(title).dy, closeTo(full + 12, 1));
      expect(find.byKey(const Key('map')), findsOneWidget);
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title).dy, closeTo(initial, .5));
      expect(tester.getTopLeft(find.text('Deal 0')).dy, greaterThan(initial));
    },
  );
  testWidgets('short phone keeps a usable strip of map and two preview rows', (
    tester,
  ) async {
    await mount(tester, height: 568);
    expect(tester.getTopLeft(title).dy, greaterThan(240));
    expect(tester.getBottomLeft(find.text('Deal 1')).dy, lessThan(484));
  });
}
