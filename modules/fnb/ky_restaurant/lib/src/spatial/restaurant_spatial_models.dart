import 'package:alhambra_layout_core/layout_core.dart';

/// Physical dimensions in the Restaurant spatial document are millimetres.
///
/// Layout core geometry is unit-agnostic at this boundary: Restaurant defines
/// the meaning of its numeric coordinates as millimetres. Canvas and screen
/// pixels must be converted by the editor adapter and are never persisted.
const int restaurantSpatialSchemaVersion = 1;

enum RestaurantSpatialObjectKind {
  wall,
  door,
  window,
  furniture,
  table,
  obstacle,
  label,
}

/// A versioned venue identity and its spatially authored contents.
class RestaurantSpatialDocument {
  RestaurantSpatialDocument({
    required this.venue,
    required this.revision,
    required Iterable<RestaurantFloor> floors,
    required Iterable<RestaurantArea> areas,
    required Iterable<RestaurantTable> tables,
    required Iterable<RestaurantSeat> seats,
    required Iterable<RestaurantSpatialObject> objects,
    this.schemaVersion = restaurantSpatialSchemaVersion,
  }) : floors = List.unmodifiable(floors),
       areas = List.unmodifiable(areas),
       tables = List.unmodifiable(tables),
       seats = List.unmodifiable(seats),
       objects = List.unmodifiable(objects);

  final int schemaVersion;
  final RestaurantVenue venue;
  final RestaurantLayoutRevision revision;
  final List<RestaurantFloor> floors;
  final List<RestaurantArea> areas;
  final List<RestaurantTable> tables;
  final List<RestaurantSeat> seats;
  final List<RestaurantSpatialObject> objects;

  /// Validates identity relationships and geometry at a trust boundary.
  RestaurantSpatialDocument validated() {
    if (schemaVersion != restaurantSpatialSchemaVersion) {
      throw ArgumentError.value(schemaVersion, 'schemaVersion',
          'Unsupported Restaurant spatial schema version.');
    }
    if (revision.venueId != venue.id) {
      throw ArgumentError('Layout revision must belong to the document venue.');
    }
    _requireUnique(floors.map((item) => item.id), 'floor');
    _requireUnique(areas.map((item) => item.id), 'area');
    _requireUnique(tables.map((item) => item.id), 'table');
    _requireUnique(seats.map((item) => item.id), 'seat');
    _requireUnique(objects.map((item) => item.id), 'spatial object');

    final floorIds = floors.map((item) => item.id).toSet();
    final areaById = {for (final area in areas) area.id: area};
    final tableById = {for (final table in tables) table.id: table};
    final seatById = {for (final seat in seats) seat.id: seat};

    for (final floor in floors) {
      if (floor.venueId != venue.id) {
        throw ArgumentError('Floor "${floor.id}" belongs to another venue.');
      }
      _requirePositive(floor.widthMm, 'floor width');
      _requirePositive(floor.heightMm, 'floor height');
    }
    for (final area in areas) {
      if (!floorIds.contains(area.floorId)) {
        throw ArgumentError('Area "${area.id}" references an unknown floor.');
      }
      _validateRect(area.bounds);
    }
    for (final table in tables) {
      if (table.code.trim().isEmpty) {
        throw ArgumentError('Table codes must be non-empty.');
      }
      if (table.capacity <= 0) {
        throw ArgumentError.value(table.capacity, 'capacity',
            'Table capacity must be positive.');
      }
      if (table.seatIds.toSet().length != table.seatIds.length) {
        throw ArgumentError('Table "${table.id}" contains duplicate seat references.');
      }
      if (table.seatIds.length > table.capacity) {
        throw ArgumentError('Table "${table.id}" has more seats than capacity.');
      }
      for (final seatId in table.seatIds) {
        final seat = seatById[seatId];
        if (seat == null || seat.tableId != table.id) {
          throw ArgumentError('Table "${table.id}" has an invalid seat reference.');
        }
      }
    }
    for (final seat in seats) {
      if (!tableById.containsKey(seat.tableId)) {
        throw ArgumentError('Seat "${seat.id}" references an unknown table.');
      }
    }
    for (final object in objects) {
      if (!areaById.containsKey(object.areaId)) {
        throw ArgumentError('Spatial object "${object.id}" references an unknown area.');
      }
      _validateRect(object.bounds);
      if (!object.rotationDegrees.isFinite) {
        throw ArgumentError.value(object.rotationDegrees, 'rotationDegrees',
            'Rotation must be finite.');
      }
      if (object.kind == RestaurantSpatialObjectKind.table &&
          (object.tableId == null || !tableById.containsKey(object.tableId))) {
        throw ArgumentError('A table placement must reference a Restaurant table.');
      }
      if (object.kind != RestaurantSpatialObjectKind.table &&
          object.tableId != null) {
        throw ArgumentError('Only table placements may reference tableId.');
      }
    }
    return this;
  }
}

class RestaurantVenue {
  const RestaurantVenue({required this.id, required this.name});
  final String id;
  final String name;
}

class RestaurantFloor {
  const RestaurantFloor({
    required this.id,
    required this.venueId,
    required this.name,
    required this.widthMm,
    required this.heightMm,
    this.level = 0,
  });
  final String id;
  final String venueId;
  final String name;
  final double widthMm;
  final double heightMm;
  final int level;
}

class RestaurantArea {
  const RestaurantArea({
    required this.id,
    required this.floorId,
    required this.name,
    required this.bounds,
    this.serviceZoneId,
  });
  final String id;
  final String floorId;
  final String name;
  /// Floor-local bounds locating this area on its parent floor.
  final LayoutRect bounds;
  /// Explicit link to an existing operational service zone, if one exists.
  final String? serviceZoneId;
}

class RestaurantTable {
  RestaurantTable({
    required this.id,
    required this.code,
    required this.capacity,
    Iterable<String> seatIds = const [],
  }) : seatIds = List.unmodifiable(seatIds);
  final String id;
  final String code;
  final int capacity;
  final List<String> seatIds;
}

class RestaurantSeat {
  const RestaurantSeat({
    required this.id,
    required this.tableId,
    required this.label,
  });
  final String id;
  final String tableId;
  final String label;
}

class RestaurantSpatialObject {
  const RestaurantSpatialObject({
    required this.id,
    required this.areaId,
    required this.kind,
    required this.bounds,
    this.rotationDegrees = 0,
    this.assetId,
    this.tableId,
  });
  final String id;
  final String areaId;
  final RestaurantSpatialObjectKind kind;
  /// Area-local bounds. The area origin is the local coordinate origin.
  final LayoutRect bounds;
  final double rotationDegrees;
  /// Reference to a reusable asset definition; asset storage is a later phase.
  final String? assetId;
  /// Semantic table identity; never use the editor node ID as the table ID.
  final String? tableId;
}

class RestaurantLayoutRevision {
  const RestaurantLayoutRevision({
    required this.id,
    required this.venueId,
    required this.number,
    required this.createdAtUtc,
    this.basedOnRevisionId,
  });
  final String id;
  final String venueId;
  final int number;
  final DateTime createdAtUtc;
  final String? basedOnRevisionId;
}

void _requireUnique(Iterable<String> values, String label) {
  final seen = <String>{};
  for (final value in values) {
    if (value.trim().isEmpty || !seen.add(value)) {
      throw ArgumentError('Every $label must have a unique, non-empty ID.');
    }
  }
}

void _requirePositive(double value, String label) {
  if (!value.isFinite || value <= 0) {
    throw ArgumentError.value(value, label, 'Must be finite and positive.');
  }
}

void _validateRect(LayoutRect rect) {
  if (!rect.isValid || rect.width <= 0 || rect.height <= 0) {
    throw ArgumentError.value(rect, 'bounds',
        'Spatial bounds must be finite and have positive dimensions.');
  }
}
