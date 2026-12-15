import 'package:alhambra_layout_core/layout_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_restaurant/ky_restaurant.dart';

void main() {
  RestaurantSpatialDocument fixture() => RestaurantSpatialDocument(
    venue: const RestaurantVenue(id: 'venue-1', name: 'Andalus Dining'),
    revision: RestaurantLayoutRevision(
      id: 'revision-1',
      venueId: 'venue-1',
      number: 1,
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
        id: 'area-terrace',
        floorId: 'floor-ground',
        name: 'Terrace',
        bounds: LayoutRect(left: 0, top: 0, width: 4000, height: 3000),
        serviceZoneId: 'terrace-zone',
      ),
    ],
    tables: [
      RestaurantTable(id: 'table-1', code: 'T1', capacity: 2, seatIds: ['seat-1']),
    ],
    seats: const [
      RestaurantSeat(id: 'seat-1', tableId: 'table-1', label: 'A'),
    ],
    objects: const [
      RestaurantSpatialObject(
        id: 'node-1',
        areaId: 'area-terrace',
        kind: RestaurantSpatialObjectKind.table,
        bounds: LayoutRect(left: 500, top: 600, width: 800, height: 800),
        tableId: 'table-1',
      ),
      RestaurantSpatialObject(
        id: 'wall-1',
        areaId: 'area-terrace',
        kind: RestaurantSpatialObjectKind.wall,
        bounds: LayoutRect(left: 0, top: 0, width: 4000, height: 100),
      ),
    ],
  );

  test('spatial document round-trips stable identities and millimetre geometry', () {
    final document = fixture();
    final encoded = RestaurantSpatialCodec.encode(document);
    final decoded = RestaurantSpatialCodec.decode(encoded);

    expect(decoded.venue.id, 'venue-1');
    expect(decoded.floors.single.widthMm, 12000);
    expect(decoded.areas.single.serviceZoneId, 'terrace-zone');
    expect(decoded.tables.single.seatIds, ['seat-1']);
    expect(decoded.objects.first.id, 'node-1');
    expect(decoded.objects.first.tableId, 'table-1');
    expect(decoded.objects.first.bounds, const LayoutRect(
      left: 500, top: 600, width: 800, height: 800,
    ));
    expect(decoded.revision.createdAtUtc.isUtc, isTrue);
    expect(RestaurantSpatialCodec.encode(decoded), encoded);
  });

  test('document rejects duplicate IDs and invalid references', () {
    final document = fixture();
    expect(
      () => RestaurantSpatialDocument(
        venue: document.venue,
        revision: document.revision,
        floors: [...document.floors, document.floors.single],
        areas: document.areas,
        tables: document.tables,
        seats: document.seats,
        objects: document.objects,
      ).validated(),
      throwsArgumentError,
    );
    expect(
      () => RestaurantSpatialDocument(
        venue: document.venue,
        revision: document.revision,
        floors: document.floors,
        areas: document.areas,
        tables: document.tables,
        seats: document.seats,
        objects: [
          RestaurantSpatialObject(
            id: 'orphan',
            areaId: 'missing-area',
            kind: RestaurantSpatialObjectKind.furniture,
            bounds: const LayoutRect(left: 0, top: 0, width: 1, height: 1),
          ),
        ],
      ).validated(),
      throwsArgumentError,
    );
  });

  test('codec rejects unsupported schema versions', () {
    final json = RestaurantSpatialCodec.encode(fixture())..['schemaVersion'] = 2;
    expect(() => RestaurantSpatialCodec.decode(json), throwsFormatException);
  });

  test('table placement cannot omit its semantic table identity', () {
    final document = fixture();
    expect(
      () => RestaurantSpatialDocument(
        venue: document.venue,
        revision: document.revision,
        floors: document.floors,
        areas: document.areas,
        tables: document.tables,
        seats: document.seats,
        objects: [
          const RestaurantSpatialObject(
            id: 'bad-table-placement',
            areaId: 'area-terrace',
            kind: RestaurantSpatialObjectKind.table,
            bounds: LayoutRect(left: 0, top: 0, width: 100, height: 100),
          ),
        ],
      ).validated(),
      throwsArgumentError,
    );
  });
}
