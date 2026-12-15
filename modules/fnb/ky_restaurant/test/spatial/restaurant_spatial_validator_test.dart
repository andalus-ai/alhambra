import 'package:alhambra_layout_core/layout_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_restaurant/ky_restaurant.dart';

void main() {
  group('RestaurantSpatialValidator', () {
    late RestaurantSpatialDocument document;

    setUp(() {
      document = RestaurantSpatialDocument(
        venue: const RestaurantVenue(id: 'venue-1', name: 'Demo'),
        revision: RestaurantLayoutRevision(
          id: 'revision-1',
          venueId: 'venue-1',
          number: 1,
          createdAtUtc: DateTime.utc(2026, 12, 15),
        ),
        floors: const [
          RestaurantFloor(
            id: 'floor-1',
            venueId: 'venue-1',
            name: 'Ground',
            widthMm: 10000,
            heightMm: 8000,
          ),
        ],
        areas: const [
          RestaurantArea(
            id: 'area-1',
            floorId: 'floor-1',
            name: 'Dining',
            bounds: LayoutRect(left: 0, top: 0, width: 8000, height: 6000),
          ),
        ],
        tables: [
          RestaurantTable(id: 'table-1', code: 'T-01', capacity: 4,
              seatIds: ['seat-1']),
        ],
        seats: const [
          RestaurantSeat(id: 'seat-1', tableId: 'table-1', label: '1'),
        ],
        objects: const [
          RestaurantSpatialObject(
            id: 'table-placement',
            areaId: 'area-1',
            kind: RestaurantSpatialObjectKind.table,
            bounds: LayoutRect(left: 100, top: 100, width: 1000, height: 800),
            tableId: 'table-1',
          ),
          RestaurantSpatialObject(
            id: 'chair',
            areaId: 'area-1',
            kind: RestaurantSpatialObjectKind.furniture,
            bounds: LayoutRect(left: 1200, top: 100, width: 300, height: 300),
          ),
        ],
      ).validated();
    });

    test('reports area and object containment errors as publish-blocking', () {
      final invalid = RestaurantSpatialDocument(
        venue: document.venue,
        revision: document.revision,
        floors: document.floors,
        areas: [
          const RestaurantArea(
            id: 'area-1',
            floorId: 'floor-1',
            name: 'Dining',
            bounds: LayoutRect(left: 9000, top: 0, width: 2000, height: 6000),
          ),
        ],
        tables: document.tables,
        seats: document.seats,
        objects: [
          const RestaurantSpatialObject(
            id: 'table-placement',
            areaId: 'area-1',
            kind: RestaurantSpatialObjectKind.table,
            bounds: LayoutRect(left: 100, top: 100, width: 1000, height: 800),
            tableId: 'table-1',
          ),
        ],
      ).validated();
      final report = const RestaurantSpatialValidator().validate(invalid);
      expect(report.findings.map((f) => f.code),
          containsAll(['area.outside_floor', 'object.outside_area']));
      expect(report.canPublish, isFalse);
    });

    test('reports object overlap with configurable severity', () {
      final overlapping = RestaurantSpatialDocument(
        venue: document.venue,
        revision: document.revision,
        floors: document.floors,
        areas: document.areas,
        tables: document.tables,
        seats: document.seats,
        objects: [
          ...document.objects,
          const RestaurantSpatialObject(
            id: 'second-table',
            areaId: 'area-1',
            kind: RestaurantSpatialObjectKind.furniture,
            bounds: LayoutRect(left: 500, top: 500, width: 500, height: 500),
          ),
        ],
      ).validated();
      final report = const RestaurantSpatialValidator().validate(overlapping);
      expect(report.findings.any((f) => f.code == 'object.overlap'), isTrue);
      expect(report.canPublish, isTrue);
      final strict = RestaurantSpatialValidator(
        policy: const RestaurantSpatialValidationPolicy(
          overlapSeverity: RestaurantValidationSeverity.blocking,
        ),
      ).validate(overlapping);
      expect(strict.canPublish, isFalse);
    });

    test('checks configured aisle width and door approach clearance', () {
      final withDoor = RestaurantSpatialDocument(
        venue: document.venue,
        revision: document.revision,
        floors: document.floors,
        areas: document.areas,
        tables: document.tables,
        seats: document.seats,
        objects: [
          const RestaurantSpatialObject(
            id: 'door',
            areaId: 'area-1',
            kind: RestaurantSpatialObjectKind.door,
            bounds: LayoutRect(left: 1000, top: 100, width: 900, height: 100),
          ),
          const RestaurantSpatialObject(
            id: 'obstacle',
            areaId: 'area-1',
            kind: RestaurantSpatialObjectKind.obstacle,
            bounds: LayoutRect(left: 1200, top: 250, width: 400, height: 300),
          ),
        ],
      ).validated();
      final report = RestaurantSpatialValidator(
        policy: const RestaurantSpatialValidationPolicy(
          minimumAisleWidthMm: 500,
          minimumDoorApproachWidthMm: 1200,
          doorApproachDepthMm: 1000,
        ),
      ).validate(withDoor);
      expect(report.findings.any((f) => f.code == 'door.approach_obstructed'), isTrue);
    });

    test('reports table dimensions below configured policy', () {
      final report = RestaurantSpatialValidator(
        policy: const RestaurantSpatialValidationPolicy(
          minimumTableWidthMm: 1200,
          minimumTableHeightMm: 900,
        ),
      ).validate(document);
      expect(report.findings.map((f) => f.code),
          containsAll(['table.width_below_policy', 'table.height_below_policy']));
    });

    test('reports unassigned capacity as informational, not a publish blocker', () {
      final report = const RestaurantSpatialValidator().validate(document);
      expect(report.findings.any((f) => f.code == 'table.capacity_unseated'), isTrue);
      expect(report.canPublish, isTrue);
    });
  });
}
