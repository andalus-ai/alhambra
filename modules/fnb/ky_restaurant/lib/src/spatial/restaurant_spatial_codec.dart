import 'package:alhambra_layout_core/layout_core.dart';

import 'restaurant_spatial_models.dart';

/// Strict JSON codec for the first Restaurant spatial document schema.
///
/// Unknown schema versions and malformed required fields fail explicitly;
/// migration is a separate, versioned operation.
abstract final class RestaurantSpatialCodec {
  static Map<String, Object?> encode(RestaurantSpatialDocument document) {
    document.validated();
    return {
      'schemaVersion': document.schemaVersion,
      'venue': {
        'id': document.venue.id,
        'name': document.venue.name,
      },
      'revision': {
        'id': document.revision.id,
        'venueId': document.revision.venueId,
        'number': document.revision.number,
        'createdAtUtc': document.revision.createdAtUtc.toUtc().toIso8601String(),
        'basedOnRevisionId': document.revision.basedOnRevisionId,
      },
      'floors': [
        for (final item in document.floors)
          {
            'id': item.id,
            'venueId': item.venueId,
            'name': item.name,
            'widthMm': item.widthMm,
            'heightMm': item.heightMm,
            'level': item.level,
          },
      ],
      'areas': [
        for (final item in document.areas)
          {
            'id': item.id,
            'floorId': item.floorId,
            'name': item.name,
            'bounds': _rectToJson(item.bounds),
            'serviceZoneId': item.serviceZoneId,
          },
      ],
      'tables': [
        for (final item in document.tables)
          {
            'id': item.id,
            'code': item.code,
            'capacity': item.capacity,
            'seatIds': item.seatIds,
          },
      ],
      'seats': [
        for (final item in document.seats)
          {'id': item.id, 'tableId': item.tableId, 'label': item.label},
      ],
      'objects': [
        for (final item in document.objects)
          {
            'id': item.id,
            'areaId': item.areaId,
            'kind': item.kind.name,
            'bounds': _rectToJson(item.bounds),
            'rotationDegrees': item.rotationDegrees,
            'assetId': item.assetId,
            'tableId': item.tableId,
          },
      ],
    };
  }

  static RestaurantSpatialDocument decode(Map<String, Object?> json) {
    final version = _int(json, 'schemaVersion');
    if (version != restaurantSpatialSchemaVersion) {
      throw FormatException('Unsupported Restaurant spatial schema: $version');
    }
    final venueJson = _map(json, 'venue');
    final revisionJson = _map(json, 'revision');
    final document = RestaurantSpatialDocument(
      schemaVersion: version,
      venue: RestaurantVenue(
        id: _string(venueJson, 'id'),
        name: _string(venueJson, 'name'),
      ),
      revision: RestaurantLayoutRevision(
        id: _string(revisionJson, 'id'),
        venueId: _string(revisionJson, 'venueId'),
        number: _int(revisionJson, 'number'),
        createdAtUtc: DateTime.parse(_string(revisionJson, 'createdAtUtc')).toUtc(),
        basedOnRevisionId: _optionalString(revisionJson, 'basedOnRevisionId'),
      ),
      floors: _list(json, 'floors').map((value) {
        final item = _asMap(value);
        return RestaurantFloor(
          id: _string(item, 'id'),
          venueId: _string(item, 'venueId'),
          name: _string(item, 'name'),
          widthMm: _double(item, 'widthMm'),
          heightMm: _double(item, 'heightMm'),
          level: _int(item, 'level'),
        );
      }),
      areas: _list(json, 'areas').map((value) {
        final item = _asMap(value);
        return RestaurantArea(
          id: _string(item, 'id'),
          floorId: _string(item, 'floorId'),
          name: _string(item, 'name'),
          bounds: _rectFromJson(_map(item, 'bounds')),
          serviceZoneId: _optionalString(item, 'serviceZoneId'),
        );
      }),
      tables: _list(json, 'tables').map((value) {
        final item = _asMap(value);
        return RestaurantTable(
          id: _string(item, 'id'),
          code: _string(item, 'code'),
          capacity: _int(item, 'capacity'),
          seatIds: _list(item, 'seatIds').cast<String>(),
        );
      }),
      seats: _list(json, 'seats').map((value) {
        final item = _asMap(value);
        return RestaurantSeat(
          id: _string(item, 'id'),
          tableId: _string(item, 'tableId'),
          label: _string(item, 'label'),
        );
      }),
      objects: _list(json, 'objects').map((value) {
        final item = _asMap(value);
        final kindName = _string(item, 'kind');
        final kind = RestaurantSpatialObjectKind.values
            .where((value) => value.name == kindName)
            .firstOrNull;
        if (kind == null) {
          throw FormatException('Unknown spatial object kind: $kindName');
        }
        return RestaurantSpatialObject(
          id: _string(item, 'id'),
          areaId: _string(item, 'areaId'),
          kind: kind,
          bounds: _rectFromJson(_map(item, 'bounds')),
          rotationDegrees: _double(item, 'rotationDegrees'),
          assetId: _optionalString(item, 'assetId'),
          tableId: _optionalString(item, 'tableId'),
        );
      }),
    );
    return document.validated();
  }
}

Map<String, Object?> _rectToJson(LayoutRect rect) => {
  'left': rect.left,
  'top': rect.top,
  'width': rect.width,
  'height': rect.height,
};

LayoutRect _rectFromJson(Map<String, Object?> json) => LayoutRect(
  left: _double(json, 'left'),
  top: _double(json, 'top'),
  width: _double(json, 'width'),
  height: _double(json, 'height'),
);

Map<String, Object?> _map(Map<String, Object?> json, String key) =>
    _asMap(json[key]);

Map<String, Object?> _asMap(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.cast<String, Object?>();
  throw FormatException('Expected an object.');
}

List<Object?> _list(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is List) return value.cast<Object?>();
  throw FormatException('Expected "$key" to be an array.');
}

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('Expected "$key" to be a non-empty string.');
}

String? _optionalString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is String) return value;
  throw FormatException('Expected "$key" to be a string or null.');
}

int _int(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Expected "$key" to be an integer.');
}

double _double(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is num) return value.toDouble();
  throw FormatException('Expected "$key" to be numeric.');
}
