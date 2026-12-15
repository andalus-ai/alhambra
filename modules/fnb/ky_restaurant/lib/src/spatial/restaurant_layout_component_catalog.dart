import 'package:alhambra_layout_core/layout_core.dart';

import 'restaurant_spatial_models.dart';

/// Restaurant-owned palette definition; dimensions are millimetres.
class RestaurantLayoutComponentDefinition {
  const RestaurantLayoutComponentDefinition({
    required this.kind,
    required this.label,
    required this.description,
    required this.defaultWidthMm,
    required this.defaultHeightMm,
    this.defaultTableCapacity,
    this.defaultSeatCount = 0,
  });

  final RestaurantSpatialObjectKind kind;
  final String label;
  final String description;
  final double defaultWidthMm;
  final double defaultHeightMm;
  final int? defaultTableCapacity;
  final int defaultSeatCount;

  bool get createsTable => kind == RestaurantSpatialObjectKind.table;
}

/// Default catalog for the first Restaurant authoring slice.
///
/// This catalog deliberately exposes only kinds supported by schema v1 and
/// the current Restaurant renderer. Custom assets and templates are later work.
abstract final class RestaurantLayoutComponentCatalog {
  static const List<RestaurantLayoutComponentDefinition> definitions = [
    RestaurantLayoutComponentDefinition(
      kind: RestaurantSpatialObjectKind.table,
      label: 'Table',
      description: 'Create a table with its own operational identity.',
      defaultWidthMm: 900,
      defaultHeightMm: 900,
      defaultTableCapacity: 4,
      defaultSeatCount: 4,
    ),
    RestaurantLayoutComponentDefinition(
      kind: RestaurantSpatialObjectKind.wall,
      label: 'Wall',
      description: 'Add a wall segment.',
      defaultWidthMm: 2400,
      defaultHeightMm: 150,
    ),
    RestaurantLayoutComponentDefinition(
      kind: RestaurantSpatialObjectKind.door,
      label: 'Door',
      description: 'Add a door opening marker.',
      defaultWidthMm: 900,
      defaultHeightMm: 120,
    ),
    RestaurantLayoutComponentDefinition(
      kind: RestaurantSpatialObjectKind.window,
      label: 'Window',
      description: 'Add a window marker.',
      defaultWidthMm: 1200,
      defaultHeightMm: 120,
    ),
    RestaurantLayoutComponentDefinition(
      kind: RestaurantSpatialObjectKind.furniture,
      label: 'Furniture',
      description: 'Add a generic furniture instance.',
      defaultWidthMm: 900,
      defaultHeightMm: 700,
    ),
    RestaurantLayoutComponentDefinition(
      kind: RestaurantSpatialObjectKind.obstacle,
      label: 'Obstacle',
      description: 'Mark a fixed obstacle or restricted footprint.',
      defaultWidthMm: 600,
      defaultHeightMm: 600,
    ),
    RestaurantLayoutComponentDefinition(
      kind: RestaurantSpatialObjectKind.label,
      label: 'Label',
      description: 'Add a text-label placeholder.',
      defaultWidthMm: 1200,
      defaultHeightMm: 300,
    ),
  ];

  static RestaurantLayoutComponentDefinition forKind(
    RestaurantSpatialObjectKind kind,
  ) => definitions.firstWhere((item) => item.kind == kind);
}

/// One atomic placement request. A table placement includes its canonical
/// table and seat records; non-table placements contain no business entities.
class RestaurantLayoutPlacementDraft {
  RestaurantLayoutPlacementDraft({
    required this.object,
    this.table,
    Iterable<RestaurantSeat> seats = const [],
  }) : seats = List.unmodifiable(seats);

  final RestaurantSpatialObject object;
  final RestaurantTable? table;
  final List<RestaurantSeat> seats;
}

/// Creates domain-safe placement drafts using host-supplied identity functions.
///
/// The host must persist [table], [seats] and [object] together. ID generation
/// and table-code allocation remain injected so this package does not invent
/// persistence, tenancy or uniqueness policies.
abstract final class RestaurantLayoutPlacementFactory {
  static RestaurantLayoutPlacementDraft create({
    required RestaurantSpatialObjectKind kind,
    required String areaId,
    required LayoutPoint origin,
    required String Function() createId,
    required String Function() createTableCode,
  }) {
    if (areaId.trim().isEmpty) {
      throw ArgumentError('Area ID must not be empty.');
    }
    origin.validated();
    final definition = RestaurantLayoutComponentCatalog.forKind(kind);
    final generatedIds = <String>{};
    String allocateId() {
      final id = createId();
      if (id.trim().isEmpty || !generatedIds.add(id)) {
        throw ArgumentError('Generated IDs must be unique and non-empty.');
      }
      return id;
    }

    final objectId = allocateId();
    RestaurantTable? table;
    var seats = <RestaurantSeat>[];
    if (definition.createsTable) {
      final tableId = allocateId();
      final capacity = definition.defaultTableCapacity!;
      seats = [
        for (var index = 0; index < definition.defaultSeatCount; index++)
          RestaurantSeat(
            id: allocateId(),
            tableId: tableId,
            label: '${index + 1}',
          ),
      ];
      final tableCode = createTableCode();
      if (tableCode.trim().isEmpty) {
        throw ArgumentError('Generated table code must not be empty.');
      }
      table = RestaurantTable(
        id: tableId,
        code: tableCode,
        capacity: capacity,
        seatIds: seats.map((seat) => seat.id),
      );
    }

    return RestaurantLayoutPlacementDraft(
      object: RestaurantSpatialObject(
        id: objectId,
        areaId: areaId,
        kind: kind,
        bounds: LayoutRect(
          left: origin.x,
          top: origin.y,
          width: definition.defaultWidthMm,
          height: definition.defaultHeightMm,
        ),
        tableId: table?.id,
      ),
      table: table,
      seats: seats,
    );
  }
}
