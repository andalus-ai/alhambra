import 'package:alhambra_layout_core/layout_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_restaurant/ky_restaurant.dart';

void main() {
  group('RestaurantSpatialCommandService', () {
    var sequence = 0;
    late RestaurantSpatialCommandService commands;
    late RestaurantSpatialDocument document;

    setUp(() {
      sequence = 0;
      commands = RestaurantSpatialCommandService(
        newId: () => 'generated-${sequence++}',
        newRevisionId: () => 'revision-${sequence++}',
        nowUtc: () => DateTime.utc(2026, 12, 15),
        allowSeatRemoval: (_, __) => true,
        allowTableDeletion: (_, __) => true,
      );
      document = RestaurantSpatialDocument(
        venue: const RestaurantVenue(id: 'venue-1', name: 'Demo'),
        revision: RestaurantLayoutRevision(
          id: 'revision-1',
          venueId: 'venue-1',
          number: 4,
          createdAtUtc: DateTime.utc(2026, 12, 14),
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
            bounds: LayoutRect(left: 0, top: 0, width: 10000, height: 8000),
          ),
        ],
        tables: [RestaurantTable(
          id: 'table-1',
          code: 'T-01',
          capacity: 4,
          seatIds: ['seat-1', 'seat-2'],
        )],
        seats: const [
          RestaurantSeat(id: 'seat-1', tableId: 'table-1', label: '1'),
          RestaurantSeat(id: 'seat-2', tableId: 'table-1', label: '2'),
        ],
        objects: const [
          RestaurantSpatialObject(
            id: 'placement-1',
            areaId: 'area-1',
            kind: RestaurantSpatialObjectKind.table,
            bounds: LayoutRect(left: 100, top: 200, width: 900, height: 900),
            tableId: 'table-1',
          ),
        ],
      ).validated();
    });

    test('rejects stale revisions without changing the input', () {
      expect(
        () => commands.updateTable(
          document: document,
          expectedRevision: 3,
          idempotencyKey: 'cmd-1',
          tableId: 'table-1',
          code: 'T-02',
          capacity: 4,
        ),
        throwsA(isA<RestaurantSpatialCommandException>().having(
          (error) => error.code,
          'code',
          'staleRevision',
        )),
      );
      expect(document.tables.single.code, 'T-01');
    });

    test('rejects duplicate codes case-insensitively', () {
      final other = RestaurantTable(id: 'table-2', code: 't-02', capacity: 2);
      final withOther = RestaurantSpatialDocument(
        venue: document.venue,
        revision: document.revision,
        floors: document.floors,
        areas: document.areas,
        tables: [...document.tables, other],
        seats: document.seats,
        objects: document.objects,
      ).validated();
      expect(
        () => commands.updateTable(
          document: withOther,
          expectedRevision: 4,
          idempotencyKey: 'cmd-duplicate-code',
          tableId: 'table-1',
          code: 'T-02',
          capacity: 4,
        ),
        throwsA(isA<RestaurantSpatialCommandException>()),
      );
    });

    test('replays same idempotency key and rejects changed payload', () {
      final first = commands.updateTable(
        document: document,
        expectedRevision: 4,
        idempotencyKey: 'cmd-replay',
        tableId: 'table-1',
        code: 'T-01A',
        capacity: 4,
      );
      final replay = commands.updateTable(
        document: document,
        expectedRevision: 4,
        idempotencyKey: 'cmd-replay',
        tableId: 'table-1',
        code: 'T-01A',
        capacity: 4,
      );
      expect(first.document.revision.number, 5);
      expect(replay.replayed, isTrue);
      expect(replay.document.revision.id, first.document.revision.id);
      expect(
        () => commands.updateTable(
          document: document,
          expectedRevision: 4,
          idempotencyKey: 'cmd-replay',
          tableId: 'table-1',
          code: 'T-01B',
          capacity: 4,
        ),
        throwsA(isA<RestaurantSpatialCommandException>().having(
          (error) => error.code,
          'code',
          'idempotencyKeyConflict',
        )),
      );
    });

    test('blocks removal of seats with active references', () {
      final guarded = RestaurantSpatialCommandService(
        newId: () => 'unused',
        newRevisionId: () => 'revision-next',
        nowUtc: () => DateTime.utc(2026, 12, 15),
        allowSeatRemoval: (_, __) => false,
        allowTableDeletion: (_, __) => false,
      );
      expect(
        () => guarded.reconcileSeats(
          document: document,
          expectedRevision: 4,
          idempotencyKey: 'remove-seat',
          tableId: 'table-1',
          seatLabels: ['1'],
        ),
        throwsA(isA<RestaurantSpatialCommandException>().having(
          (error) => error.code,
          'code',
          'seatRemovalBlocked',
        )),
      );
      expect(document.seats.length, 2);
    });

    test('reconciles seats while preserving retained identities', () {
      final result = commands.reconcileSeats(
        document: document,
        expectedRevision: 4,
        idempotencyKey: 'add-seat',
        tableId: 'table-1',
        seatLabels: ['Window', 'Aisle', 'Extra'],
      );
      final table = result.document.tables.single;
      expect(table.seatIds.take(2), ['seat-1', 'seat-2']);
      expect(table.seatIds.length, 3);
      expect(result.document.seats.length, 3);
      expect(result.document.seats.last.label, 'Extra');
      expect(result.document.revision.number, 5);
    });

    test('semantic duplication allocates distinct table, placement and seat IDs', () {
      final result = commands.duplicateTable(
        document: document,
        expectedRevision: 4,
        idempotencyKey: 'duplicate-table',
        tableId: 'table-1',
        newCode: 'T-02',
        areaId: 'area-1',
      );
      expect(result.document.tables.length, 2);
      final copy = result.document.tables.last;
      expect(copy.id, isNot('table-1'));
      expect(copy.code, 'T-02');
      expect(copy.seatIds.toSet().intersection({'seat-1', 'seat-2'}), isEmpty);
      final placement = result.document.objects.last;
      expect(placement.id, isNot('placement-1'));
      expect(placement.tableId, copy.id);
      result.document.validated();
    });

    test('detaching placement preserves canonical table and seats', () {
      final result = commands.detachTablePlacement(
        document: document,
        expectedRevision: 4,
        idempotencyKey: 'detach',
        placementId: 'placement-1',
      );
      expect(result.document.objects, isEmpty);
      expect(result.document.tables.single.id, 'table-1');
      expect(result.document.seats.length, 2);
    });

    test('table deletion requires explicit host approval', () {
      final guarded = RestaurantSpatialCommandService(
        newId: () => 'unused',
        newRevisionId: () => 'revision-next',
        nowUtc: () => DateTime.utc(2026, 12, 15),
        allowSeatRemoval: (_, __) => false,
        allowTableDeletion: (_, __) => false,
      );
      expect(
        () => guarded.deleteTable(
          document: document,
          expectedRevision: 4,
          idempotencyKey: 'delete-table',
          tableId: 'table-1',
        ),
        throwsA(isA<RestaurantSpatialCommandException>().having(
          (error) => error.code,
          'code',
          'tableDeletionBlocked',
        )),
      );
      expect(document.tables.length, 1);
    });
  });
}
