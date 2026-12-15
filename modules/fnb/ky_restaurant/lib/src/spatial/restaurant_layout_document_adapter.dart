import 'package:alhambra_layout_core/layout_core.dart';

import 'restaurant_spatial_models.dart';

/// Converts one Restaurant area to and from the shared editor document model.
///
/// Restaurant owns spatial meaning and physical identities. Layout core owns
/// editor-node mechanics. The adapter is deliberately explicit about units:
/// both sides use millimetres here, never Flutter logical/device pixels.
abstract final class RestaurantLayoutDocumentAdapter {
  static const int componentKindVersion = 1;

  /// Projects only [areaId]'s objects into an editor-local document.
  ///
  /// The editor document revision starts at zero because it is a local editing
  /// counter, not the Restaurant's persisted layout revision.
  static LayoutDocument toLayoutDocument({
    required RestaurantSpatialDocument source,
    required String areaId,
  }) {
    source.validated();
    final area = _areaById(source, areaId);
    final areaObjects = source.objects.where((item) => item.areaId == area.id);

    return LayoutDocument(
      id: area.id,
      nodes: [
        for (final object in areaObjects)
          LayoutNode(
            id: object.id,
            kind: _kindKey(object.kind),
            kindVersion: componentKindVersion,
            domainEntityId: object.tableId,
            geometry: object.bounds,
            properties: {
              'rotationDegrees': object.rotationDegrees,
              if (object.assetId != null) 'assetId': object.assetId,
            },
          ),
      ],
    );
  }

  /// Converts editor nodes back to Restaurant spatial objects for [areaId].
  ///
  /// The caller supplies the canonical table IDs from the current Restaurant
  /// draft. This method returns only the selected area's placements; the host
  /// is responsible for merging them into a draft and assigning a new durable
  /// Restaurant revision when saving/publishing.
  static List<RestaurantSpatialObject> fromLayoutDocument({
    required LayoutDocument edited,
    required String areaId,
    required Set<String> tableIds,
  }) {
    if (edited.id != areaId) {
      throw ArgumentError(
        'Editor document "${edited.id}" does not belong to area "$areaId".',
      );
    }

    final objects = <RestaurantSpatialObject>[];
    for (final node in edited.nodes) {
      final kind = _kindFromKey(node.kind);
      if (node.kindVersion != componentKindVersion) {
        throw FormatException(
          'Unsupported ${node.kind} component version: ${node.kindVersion}.',
        );
      }

      if (!node.geometry.isValid ||
          node.geometry.width <= 0 ||
          node.geometry.height <= 0) {
        throw FormatException(
          'Spatial node "${node.id}" must have positive, finite geometry.',
        );
      }

      final properties = node.properties;
      final unknownKeys = properties.keys
          .where((key) => key != 'rotationDegrees' && key != 'assetId')
          .toList();
      if (unknownKeys.isNotEmpty) {
        throw FormatException(
          'Unsupported properties for ${node.kind}: ${unknownKeys.join(', ')}.',
        );
      }

      final rotationValue = properties['rotationDegrees'];
      final rotationDegrees = switch (rotationValue) {
        null => 0.0,
        num value => value.toDouble(),
        _ => throw FormatException(
            'rotationDegrees must be numeric for node "${node.id}".',
          ),
      };
      if (!rotationDegrees.isFinite) {
        throw FormatException(
          'rotationDegrees must be finite for node "${node.id}".',
        );
      }

      final assetValue = properties['assetId'];
      if (assetValue != null &&
          (assetValue is! String || assetValue.trim().isEmpty)) {
        throw FormatException(
          'assetId must be a non-empty string for node "${node.id}".',
        );
      }

      final tableId = node.domainEntityId;
      if (kind == RestaurantSpatialObjectKind.table) {
        if (tableId == null || !tableIds.contains(tableId)) {
          throw FormatException(
            'Table node "${node.id}" must reference a known Restaurant table.',
          );
        }
      } else if (tableId != null) {
        throw FormatException(
          'Non-table node "${node.id}" cannot reference a Restaurant table.',
        );
      }

      objects.add(
        RestaurantSpatialObject(
          id: node.id,
          areaId: areaId,
          kind: kind,
          bounds: node.geometry,
          rotationDegrees: rotationDegrees,
          assetId: assetValue as String?,
          tableId: tableId,
        ),
      );
    }
    return List.unmodifiable(objects);
  }

  static RestaurantArea _areaById(
    RestaurantSpatialDocument source,
    String areaId,
  ) {
    for (final area in source.areas) {
      if (area.id == areaId) return area;
    }
    throw ArgumentError.value(areaId, 'areaId', 'Unknown Restaurant area.');
  }

  static String _kindKey(RestaurantSpatialObjectKind kind) =>
      'restaurant.${kind.name}';

  static RestaurantSpatialObjectKind _kindFromKey(String key) {
    const prefix = 'restaurant.';
    if (!key.startsWith(prefix)) {
      throw FormatException('Unsupported Restaurant component kind: $key.');
    }
    final name = key.substring(prefix.length);
    for (final kind in RestaurantSpatialObjectKind.values) {
      if (kind.name == name) return kind;
    }
    throw FormatException('Unknown Restaurant spatial object kind: $key.');
  }
}
