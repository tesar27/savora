import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idealapp/features/mvp/consumer_screen.dart';

void main() {
  testWidgets(
    'Kazakhstan phone sign-in rejects incomplete numbers without sending SMS',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PhoneScreen()));
      expect(find.text('Send code'), findsOneWidget);
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a Kazakhstan mobile number: +7 7xx xxx xxxx'),
        findsOneWidget,
      );
      expect(find.text('Verify & continue'), findsNothing);
    },
  );

  testWidgets('phone sign-in rejects non-Kazakhstan mobile prefixes', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PhoneScreen()));
    await tester.enterText(find.byType(TextField), '+14155552671');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a Kazakhstan mobile number: +7 7xx xxx xxxx'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('small-screen phone flow remains scrollable without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: PhoneScreen()));
    expect(find.byType(ListView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
