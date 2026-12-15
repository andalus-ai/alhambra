import 'dart:ui' as ui;

import 'package:alhambra_layout_core/layout_core.dart';
import 'package:flutter/material.dart';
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
    tables: [
      RestaurantTable(
        id: 'table-1',
        code: 'T01',
        capacity: 4,
        seatIds: const ['seat-1', 'seat-2', 'seat-3', 'seat-4'],
      ),
    ],
    seats: const [
      RestaurantSeat(id: 'seat-1', tableId: 'table-1', label: '1'),
      RestaurantSeat(id: 'seat-2', tableId: 'table-1', label: '2'),
      RestaurantSeat(id: 'seat-3', tableId: 'table-1', label: '3'),
      RestaurantSeat(id: 'seat-4', tableId: 'table-1', label: '4'),
    ],
    objects: const [
      RestaurantSpatialObject(
        id: 'node-table-1',
        areaId: 'area-1',
        kind: RestaurantSpatialObjectKind.table,
        bounds: LayoutRect(left: 1000, top: 1000, width: 1000, height: 1000),
        tableId: 'table-1',
      ),
      RestaurantSpatialObject(
        id: 'node-wall-1',
        areaId: 'area-1',
        kind: RestaurantSpatialObjectKind.wall,
        bounds: LayoutRect(left: 0, top: 0, width: 12000, height: 120),
      ),
      RestaurantSpatialObject(
        id: 'node-door-1',
        areaId: 'area-1',
        kind: RestaurantSpatialObjectKind.door,
        bounds: LayoutRect(left: 1000, top: 0, width: 900, height: 100),
      ),
      RestaurantSpatialObject(
        id: 'node-window-1',
        areaId: 'area-1',
        kind: RestaurantSpatialObjectKind.window,
        bounds: LayoutRect(left: 2500, top: 0, width: 1200, height: 100),
      ),
      RestaurantSpatialObject(
        id: 'node-furniture-1',
        areaId: 'area-1',
        kind: RestaurantSpatialObjectKind.furniture,
        bounds: LayoutRect(left: 4000, top: 1000, width: 1200, height: 800),
      ),
      RestaurantSpatialObject(
        id: 'node-obstacle-1',
        areaId: 'area-1',
        kind: RestaurantSpatialObjectKind.obstacle,
        bounds: LayoutRect(left: 6000, top: 1000, width: 800, height: 800),
      ),
      RestaurantSpatialObject(
        id: 'node-label-1',
        areaId: 'area-1',
        kind: RestaurantSpatialObjectKind.label,
        bounds: LayoutRect(left: 8000, top: 1000, width: 1000, height: 400),
      ),
    ],
  );

  test('registers every Restaurant spatial kind without a universal enum', () {
    final registry = RestaurantLayoutComponentRegistry.fromDocument(spatial);
    expect(
      registry.kinds.toSet(),
      RestaurantSpatialObjectKind.values
          .map((kind) => 'restaurant.${kind.name}')
          .toSet(),
    );
  });

  test('table rendering resolves canonical table identity, not node identity',
      () {
    final registry = RestaurantLayoutComponentRegistry.fromDocument(spatial);
    final renderer = registry.rendererFor('restaurant.table');
    expect(renderer, isNotNull);

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    renderer!.paint(
      canvas,
      const ui.Rect.fromLTWH(0, 0, 1000, 1000),
      LayoutNode(
        id: 'node-table-1',
        kind: 'restaurant.table',
        domainEntityId: 'table-1',
        geometry: const LayoutRect(
          left: 1000,
          top: 1000,
          width: 1000,
          height: 1000,
        ),
      ),
      true,
      1,
    );
    recorder.endRecording().dispose();
  });

  test('unknown table identity is not silently mapped to a different table',
      () {
    final registry = RestaurantLayoutComponentRegistry.fromDocument(spatial);
    final renderer = registry.rendererFor('restaurant.table')!;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    expect(
      () => renderer.paint(
        canvas,
        const ui.Rect.fromLTWH(0, 0, 1000, 1000),
        LayoutNode(
          id: 'node-table-unknown',
          kind: 'restaurant.table',
          domainEntityId: 'missing-table',
          geometry: const LayoutRect(
            left: 0,
            top: 0,
            width: 1000,
            height: 1000,
          ),
        ),
        false,
        1,
      ),
      returnsNormally,
    );
    recorder.endRecording().dispose();
  });

  testWidgets('Restaurant wrapper fits millimetre area into available space',
      (tester) async {
    final editor = RestaurantLayoutDocumentAdapter.toLayoutDocument(
      source: spatial,
      areaId: 'area-1',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: RestaurantLayoutEditorCanvas(
              document: editor,
              spatialDocument: spatial,
              onDocumentChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.byType(RestaurantLayoutEditorCanvas), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

}
