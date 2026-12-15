import 'package:alhambra_layout_core/layout_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_restaurant/ky_restaurant.dart';

void main() {
  final source = RestaurantSpatialDocument(
    venue: const RestaurantVenue(id: 'venue-1', name: 'Andalus Dining'),
    revision: RestaurantLayoutRevision(
      id: 'published-7',
      venueId: 'venue-1',
      number: 7,
      createdAtUtc: DateTime.utc(2026, 12, 15),
    ),
    floors: const [
      RestaurantFloor(
        id: 'floor-ground',
        venueId: 'venue-1',
        name: 'Ground Floor',
        widthMm: 12000,
        heightMm: 9000,
      ),
    ],
    areas: const [
      RestaurantArea(
        id: 'area-main',
        floorId: 'floor-ground',
        name: 'Main Dining',
        bounds: LayoutRect(left: 0, top: 0, width: 8000, height: 6000),
      ),
      RestaurantArea(
        id: 'area-terrace',
        floorId: 'floor-ground',
        name: 'Terrace',
        bounds: LayoutRect(left: 8000, top: 0, width: 4000, height: 3000),
      ),
    ],
    tables: [
      RestaurantTable(id: 'table-12', code: 'T12', capacity: 4),
    ],
    seats: const [],
    objects: const [
      RestaurantSpatialObject(
        id: 'node-table-12',
        areaId: 'area-main',
        kind: RestaurantSpatialObjectKind.table,
        bounds: LayoutRect(left: 1200, top: 900, width: 1400, height: 800),
        rotationDegrees: 90,
        assetId: 'asset-round-table',
        tableId: 'table-12',
      ),
      RestaurantSpatialObject(
        id: 'node-wall-1',
        areaId: 'area-main',
        kind: RestaurantSpatialObjectKind.wall,
        bounds: LayoutRect(left: 0, top: 0, width: 8000, height: 120),
      ),
      RestaurantSpatialObject(
        id: 'node-door-1',
        areaId: 'area-terrace',
        kind: RestaurantSpatialObjectKind.door,
        bounds: LayoutRect(left: 200, top: 0, width: 900, height: 100),
      ),
    ],
  );

  test('projects only the selected area to shared editor nodes', () {
    final editor = RestaurantLayoutDocumentAdapter.toLayoutDocument(
      source: source,
      areaId: 'area-main',
    );

    expect(editor.id, 'area-main');
    expect(editor.revision, 0);
    expect(editor.nodes.map((node) => node.id), [
      'node-table-12',
      'node-wall-1',
    ]);
    final tableNode = editor.nodes.first;
    expect(tableNode.kind, 'restaurant.table');
    expect(tableNode.domainEntityId, 'table-12');
    expect(tableNode.geometry.left, 1200);
    expect(tableNode.properties['rotationDegrees'], 90);
    expect(tableNode.properties['assetId'], 'asset-round-table');
  });

  test('round-trips area placements without confusing table and node IDs', () {
    final editor = RestaurantLayoutDocumentAdapter.toLayoutDocument(
      source: source,
      areaId: 'area-main',
    );
    final decoded = RestaurantLayoutDocumentAdapter.fromLayoutDocument(
      edited: editor,
      areaId: 'area-main',
      tableIds: {'table-12'},
    );

    expect(decoded.map((item) => item.id), ['node-table-12', 'node-wall-1']);
    expect(decoded.first.id, isNot('table-12'));
    expect(decoded.first.tableId, 'table-12');
    expect(decoded.first.rotationDegrees, 90);
    expect(decoded.first.assetId, 'asset-round-table');
    expect(decoded.last.tableId, isNull);
  });

  test('rejects an editor document for another area', () {
    final editor = RestaurantLayoutDocumentAdapter.toLayoutDocument(
      source: source,
      areaId: 'area-main',
    );
    expect(
      () => RestaurantLayoutDocumentAdapter.fromLayoutDocument(
        edited: editor,
        areaId: 'area-terrace',
        tableIds: {'table-12'},
      ),
      throwsArgumentError,
    );
  });

  test('rejects unknown component kinds instead of coercing them', () {
    final editor = LayoutDocument(
      id: 'area-main',
      nodes: [
        LayoutNode(
          id: 'unknown',
          kind: 'restaurant.future_shape',
          kindVersion: 1,
          geometry: const LayoutRect(left: 0, top: 0, width: 100, height: 100),
        ),
      ],
    );
    expect(
      () => RestaurantLayoutDocumentAdapter.fromLayoutDocument(
        edited: editor,
        areaId: 'area-main',
        tableIds: {'table-12'},
      ),
      throwsFormatException,
    );
  });

  test('rejects zero-sized geometry from an editor document', () {
    final editor = LayoutDocument(
      id: 'area-main',
      nodes: [
        LayoutNode(
          id: 'zero-width',
          kind: 'restaurant.wall',
          kindVersion: 1,
          geometry: const LayoutRect(left: 0, top: 0, width: 0, height: 100),
        ),
      ],
    );
    expect(
      () => RestaurantLayoutDocumentAdapter.fromLayoutDocument(
        edited: editor,
        areaId: 'area-main',
        tableIds: {'table-12'},
      ),
      throwsFormatException,
    );
  });

  test('rejects unrecognized extension properties instead of dropping them', () {
    final editor = LayoutDocument(
      id: 'area-main',
      nodes: [
        LayoutNode(
          id: 'future-wall',
          kind: 'restaurant.wall',
          kindVersion: 1,
          geometry: const LayoutRect(left: 0, top: 0, width: 100, height: 100),
          properties: {'futureField': 'must-not-disappear'},
        ),
      ],
    );
    expect(
      () => RestaurantLayoutDocumentAdapter.fromLayoutDocument(
        edited: editor,
        areaId: 'area-main',
        tableIds: {'table-12'},
      ),
      throwsFormatException,
    );
  });

  test('rejects table nodes without a canonical table reference', () {
    final editor = LayoutDocument(
      id: 'area-main',
      nodes: [
        LayoutNode(
          id: 'table-node',
          kind: 'restaurant.table',
          kindVersion: 1,
          geometry: const LayoutRect(left: 0, top: 0, width: 100, height: 100),
        ),
      ],
    );
    expect(
      () => RestaurantLayoutDocumentAdapter.fromLayoutDocument(
        edited: editor,
        areaId: 'area-main',
        tableIds: {'table-12'},
      ),
      throwsFormatException,
    );
  });
}
