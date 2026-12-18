import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idealapp/app/navigation/custom_bottom_nav_bar.dart';
import 'package:idealapp/app/navigation/nav_tab.dart';
import 'package:idealapp/features/mvp/consumer_screen.dart';

void main() {
  testWidgets(
    'Cities fills the phone up to the safe inset with a separate close button',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => cities(context),
                child: const Text('Choose city'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Choose city'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(CityPicker)).dy, closeTo(47, 1));
      final title = tester.getRect(find.text('Cities'));
      expect(title.center.dx, closeTo(195, 1));
      expect(tester.getCenter(find.byTooltip('Close')).dx, greaterThan(320));
      expect(find.text('Almaty'), findsOneWidget);
      expect(find.text('Astana'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(CityPicker), findsNothing);
    },
  );
  test('slots use Kazakhstan day and leave time before close', () {
    final now = DateTime.utc(2026, 12, 17, 16, 45);
    final times = availableSlots(
      now,
      now.add(const Duration(days: 2)),
      'Demo only · 10:00–22:00',
    );
    expect(stamp(times.first), '2026-12-18 10:00');
    expect(stamp(times.last), '2026-12-19 20:30');
  });
  testWidgets(
    'pill expands through an intermediate width and survives rapid switching',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      int index = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, refresh) => Scaffold(
              bottomNavigationBar: CustomBottomNavBar(
                tabs: [
                  for (int i = 0; i < 5; i++)
                    NavTab(label: 'Bookings', icon: Icons.home),
                ],
                currentIndex: index,
                onSelected: (i) => refresh(() => index = i),
              ),
            ),
          ),
        ),
      );
      double width() =>
          tester.getSize(find.byKey(const ValueKey('pill-1'))).width;
      final start = width();
      await tester.tap(find.byKey(const ValueKey('pill-1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      final halfway = width();
      expect(halfway, greaterThan(start));
      await tester.pumpAndSettle();
      expect(width(), greaterThan(halfway));
      for (int i in [2, 3, 0, 4]) {
        await tester.tap(find.byKey(ValueKey('pill-$i')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
      }
      await tester.pumpAndSettle();
      expect(index, 4);
      expect(tester.takeException(), isNull);
    },
  );
}
