import 'package:alhambra_layout_core/layout_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_restaurant/ky_restaurant.dart';

void main() {
  test('catalog covers only the supported Restaurant spatial kinds', () {
    expect(
      RestaurantLayoutComponentCatalog.definitions
          .map((definition) => definition.kind)
          .toSet(),
      RestaurantSpatialObjectKind.values.toSet(),
    );
  });

  test('table placement creates separate table, seat and node identities', () {
    var nextId = 0;
    final draft = RestaurantLayoutPlacementFactory.create(
      kind: RestaurantSpatialObjectKind.table,
      areaId: 'area-1',
      origin: const LayoutPoint(1200, 2400),
      createId: () => 'generated-${nextId++}',
      createTableCode: () => 'T-NEW',
    );

    expect(draft.object.id, 'generated-0');
    expect(draft.table!.id, 'generated-1');
    expect(draft.object.tableId, draft.table!.id);
    expect(draft.object.id, isNot(draft.table!.id));
    expect(draft.seats, hasLength(4));
    expect(draft.table!.seatIds, orderedEquals(draft.seats.map((seat) => seat.id)));
    expect(draft.seats.every((seat) => seat.tableId == draft.table!.id), isTrue);
    expect(draft.object.bounds.left, 1200);
    expect(draft.object.bounds.top, 2400);
  });

  test('non-table placement creates no Restaurant business entity', () {
    var nextId = 0;
    final draft = RestaurantLayoutPlacementFactory.create(
      kind: RestaurantSpatialObjectKind.wall,
      areaId: 'area-1',
      origin: const LayoutPoint(0, 0),
      createId: () => 'node-${nextId++}',
      createTableCode: () => 'unused',
    );

    expect(draft.object.kind, RestaurantSpatialObjectKind.wall);
    expect(draft.object.tableId, isNull);
    expect(draft.table, isNull);
    expect(draft.seats, isEmpty);
  });

  test('rejects a non-unique host ID generator', () {
    expect(
      () => RestaurantLayoutPlacementFactory.create(
        kind: RestaurantSpatialObjectKind.table,
        areaId: 'area-1',
        origin: const LayoutPoint(0, 0),
        createId: () => 'same-id',
        createTableCode: () => 'T-1',
      ),
      throwsArgumentError,
    );
  });

  testWidgets('palette emits a table draft from the host insertion point',
      (tester) async {
    var nextId = 0;
    RestaurantLayoutPlacementDraft? emitted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RestaurantLayoutPalette(
            areaId: 'area-1',
            insertionPoint: () => const LayoutPoint(500, 700),
            createId: () => 'palette-${nextId++}',
            createTableCode: () => 'T-PALETTE',
            onPlacementRequested: (draft) => emitted = draft,
          ),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel('Add Table'));
    expect(emitted, isNotNull);
    expect(emitted!.object.areaId, 'area-1');
    expect(emitted!.object.bounds.left, 500);
    expect(emitted!.table!.code, 'T-PALETTE');
  });
}
