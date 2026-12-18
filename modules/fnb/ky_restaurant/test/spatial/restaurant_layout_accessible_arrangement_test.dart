import 'package:alhambra_layout_core/layout_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_restaurant/ky_restaurant.dart';

void main() {
  final spatial = RestaurantSpatialDocument(
    venue: const RestaurantVenue(id: 'venue-1', name: 'Test venue'),
    revision: RestaurantLayoutRevision(
      id: 'revision-1',
      venueId: 'venue-1',
      number: 1,
      createdAtUtc: DateTime.utc(2026),
    ),
    floors: const [
      RestaurantFloor(
        id: 'floor-1',
        venueId: 'venue-1',
        name: 'Ground',
        widthMm: 12000,
        heightMm: 9000,
      ),
    ],
    areas: const [
      RestaurantArea(
        id: 'area-1',
        floorId: 'floor-1',
        name: 'Dining',
        bounds: LayoutRect(left: 0, top: 0, width: 12000, height: 9000),
      ),
    ],
    tables: const [],
    seats: const [],
    objects: const [],
  );

  LayoutDocument editorDocument() => LayoutDocument(
        id: 'area-1',
        nodes: [
          LayoutNode(
            id: 'furniture-1',
            kind: 'restaurant.furniture',
            geometry: const LayoutRect(
              left: 1000, top: 1000, width: 1000, height: 1000,
            ),
          ),
          LayoutNode(
            id: 'furniture-2',
            kind: 'restaurant.furniture',
            geometry: const LayoutRect(
              left: 6000, top: 2000, width: 1000, height: 1000,
            ),
          ),
        ],
      );

  Widget host({
    required LayoutDocument document,
    required ValueChanged<LayoutDocument> onChanged,
  }) =>
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: RestaurantLayoutEditorCanvas(
              document: document,
              spatialDocument: spatial,
              onDocumentChanged: onChanged,
            ),
          ),
        ),
      );

  testWidgets('exposes the shared canvas semantic description in Restaurant',
      (tester) async {
    await tester.pumpWidget(
      host(document: editorDocument(), onChanged: (_) {}),
    );

    expect(
      find.bySemanticsLabel(RegExp('Layout editor canvas')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('arrange commands preserve Restaurant millimetre geometry',
      (tester) async {
    LayoutDocument? committed;
    await tester.pumpWidget(
      host(
        document: editorDocument(),
        onChanged: (next) => committed = next,
      ),
    );

    // The 12,000 x 9,000 mm area is fitted to 400 x 300 logical pixels.
    await tester.tapAt(const Offset(50, 50));
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tapAt(const Offset(215, 83));
    await tester.pump();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);

    expect(find.text('Align left'), findsOneWidget);
    await tester.tap(find.text('Align left'));
    await tester.pump();

    expect(committed, isNotNull);
    expect(committed!.revision, 1);
    expect(committed!.nodeById('furniture-1')!.geometry.left, 1000);
    expect(committed!.nodeById('furniture-2')!.geometry.left, 1000);
    expect(committed!.nodeById('furniture-1')!.geometry.top, 1000);
    expect(committed!.nodeById('furniture-2')!.geometry.top, 2000);
    expect(tester.takeException(), isNull);
  });
}
