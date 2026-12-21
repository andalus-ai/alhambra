import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_restaurant/ky_restaurant.dart';

void main() {
  Widget harness(Widget child) {
    return MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('Restaurant status pill delegates neutral rendering to AHStatusPill', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const RestaurantStatusPill(
          status: RestaurantServiceStatus.busy,
          compact: false,
        ),
      ),
    );

    expect(find.byType(AHStatusPill), findsOneWidget);
    expect(find.text('Busy'), findsOneWidget);
    expect(find.byIcon(Icons.timelapse_outlined), findsOneWidget);

    final pill = tester.widget<AHStatusPill>(find.byType(AHStatusPill));
    expect(pill.showBorder, isFalse);
    expect(pill.backgroundColor, const Color(0xFFFFF3D6));
    expect(pill.iconSize, 15);
    expect(pill.iconGap, 6);
    expect(pill.textStyle?.fontWeight, FontWeight.w700);
  });

  testWidgets('Restaurant compact status preserves compact typography and overrides', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const RestaurantStatusPill(
          status: RestaurantServiceStatus.critical,
          label: 'Needs attention',
          icon: Icons.warning_amber_rounded,
          compact: true,
        ),
      ),
    );

    expect(find.text('Needs attention'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    final pill = tester.widget<AHStatusPill>(find.byType(AHStatusPill));
    expect(pill.iconSize, 14);
    expect(pill.iconGap, 5);
    expect(pill.textStyle?.fontWeight, FontWeight.w800);
  });
}
