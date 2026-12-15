import 'package:alhambra_layout_core/layout_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_restaurant/ky_restaurant.dart';

void main() {
  group('RestaurantLayoutInspector', () {
    testWidgets('submits validated geometry in millimetres', (tester) async {
      final object = RestaurantSpatialObject(
        id: 'placement-1',
        areaId: 'area-1',
        kind: RestaurantSpatialObjectKind.furniture,
        bounds: const LayoutRect(left: 100, top: 200, width: 900, height: 700),
      );
      RestaurantLayoutGeometryPatch? submitted;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 420,
              child: RestaurantLayoutInspector(
                object: object,
                onGeometrySubmitted: (patch) => submitted = patch,
              ),
            ),
          ),
        ),
      );

      await tester.enterText(find.byKey(const ValueKey('restaurant-layout-inspector-X')), '1250');
      await tester.enterText(
        find.byKey(const ValueKey('restaurant-layout-inspector-Width')),
        '1100',
      );
      await tester.tap(find.text('Apply geometry'));
      await tester.pump();

      expect(submitted, isNotNull);
      expect(submitted!.objectId, 'placement-1');
      expect(submitted!.bounds.left, 1250);
      expect(submitted!.bounds.top, 200);
      expect(submitted!.bounds.width, 1100);
      expect(submitted!.bounds.height, 700);
    });

    testWidgets('rejects non-positive dimensions', (tester) async {
      final object = RestaurantSpatialObject(
        id: 'placement-2',
        areaId: 'area-1',
        kind: RestaurantSpatialObjectKind.wall,
        bounds: const LayoutRect(left: 0, top: 0, width: 1000, height: 100),
      );
      var submitted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RestaurantLayoutInspector(
              object: object,
              onGeometrySubmitted: (_) => submitted = true,
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const ValueKey('restaurant-layout-inspector-Height')),
        '0',
      );
      await tester.tap(find.text('Apply geometry'));
      await tester.pump();

      expect(submitted, isFalse);
      expect(find.text('Must be greater than zero'), findsOneWidget);
    });

    testWidgets('shows canonical table details as read-only', (tester) async {
      final object = RestaurantSpatialObject(
        id: 'placement-table',
        areaId: 'area-1',
        kind: RestaurantSpatialObjectKind.table,
        bounds: const LayoutRect(left: 0, top: 0, width: 900, height: 900),
        tableId: 'table-1',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RestaurantLayoutInspector(
              object: object,
              table: RestaurantTable(
                id: 'table-1',
                code: 'T-01',
                capacity: 4,
                seatIds: ['s1', 's2', 's3', 's4'],
              ),
              seatCount: 4,
              onGeometrySubmitted: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('T-01'), findsOneWidget);
      expect(find.text('Capacity'), findsOneWidget);
      expect(find.text('Seats'), findsOneWidget);
      expect(
        find.text('Table details are managed through Restaurant commands.'),
        findsOneWidget,
      );
    });
  });
}
