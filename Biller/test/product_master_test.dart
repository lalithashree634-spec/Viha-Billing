import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:biller/screens/masters/product_master_screen.dart';

void main() {
  testWidgets('ProductMasterScreen renders with ZERO overflow at 1024x575 (user screen)', (WidgetTester tester) async {
    // Set screen size to exact dimensions from user's screen
    tester.view.physicalSize = const Size(1024, 575);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      const MaterialApp(
        home: ProductMasterScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify zero exceptions / overflows caught
    expect(tester.takeException(), isNull);

    // Verify key UI elements exist
    expect(find.text('Product Master'), findsOneWidget);
    expect(find.text('BARCODE / SKU'), findsOneWidget);
    expect(find.text('PRODUCT NAME'), findsOneWidget);
    expect(find.text('STATUS'), findsOneWidget);
    expect(find.text('ACTIONS'), findsOneWidget);

    // Reset physical size
    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('ProductMasterScreen renders with ZERO overflow on narrow tablet 768x1024', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(768, 1024);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(
      const MaterialApp(
        home: ProductMasterScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    addTearDown(tester.view.resetPhysicalSize);
  });
}
