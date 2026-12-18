import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:idealapp/core/backend.dart';
import 'package:idealapp/features/mvp/consumer_screen.dart';
import 'package:idealapp/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Read-only smoke test using the pilot catalog. Requires a network connection.
  testWidgets('Cities and real map/list gestures on a phone', (tester) async {
    await app.main();
    final backend = Backend.instance;
    await tester.pump();
    for (var i = 0; i < 200 && backend.loading; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(backend.error, isNull);
    expect(backend.venues, isNotEmpty);
    await tester.pumpAndSettle();
    await tester.tap(find.text(backend.city).first);
    await tester.pumpAndSettle();
    expect(find.byType(CityPicker), findsOneWidget);
    expect(
      tester.getCenter(find.byTooltip('Close')).dx,
      greaterThan(tester.getRect(find.text('Cities')).right),
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('pill-2')));
    await tester.pumpAndSettle();
    final heading = find.text('Browse all deals');
    final preview = tester.getTopLeft(heading).dy;
    final rows = find.byType(PlaceTile);
    final map = find.byType(FlutterMap);
    expect(rows.hitTestable(), findsNWidgets(2));
    expect(map, findsOneWidget);
    final camera = tester.widget<FlutterMap>(map).mapController!;
    final original = camera.camera.center;
    final search = find.byType(TextField);
    final top = tester.getBottomLeft(search).dy + 74;
    await tester.dragFrom(
      Offset(100, (top + preview - 28) / 2),
      const Offset(58, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(heading).dy, greaterThan(preview));
    expect(rows.hitTestable(), findsNothing);
    final moved = camera.camera.center;
    expect(moved, isNot(original));

    await tester.drag(heading, const Offset(0, -16));
    await tester.pumpAndSettle();
    expect(map, findsNothing);
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(rows.hitTestable(), findsNWidgets(2));
    await tester.drag(rows.first, const Offset(0, -16));
    await tester.pumpAndSettle();
    expect(map, findsNothing);
    expect(find.text('Map'), findsOneWidget);
    final full = tester.getTopLeft(heading).dy;
    expect(full, lessThan(preview));
    final pull = await tester.startGesture(tester.getCenter(rows.at(1)));
    await pull.moveBy(const Offset(0, 12));
    await tester.pump();
    expect(tester.getTopLeft(heading).dy, closeTo(full + 12, 1));
    await pull.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(heading).dy, closeTo(preview, 1));
    expect(rows.hitTestable(), findsNWidgets(2));
    expect(camera.camera.center, moved);
  });
}
