import 'dart:math' as math;

import 'package:alhambra_layout_core/layout_core.dart';

import 'restaurant_spatial_models.dart';

enum RestaurantValidationSeverity { info, warning, error, blocking }

class RestaurantValidationFinding {
  const RestaurantValidationFinding({
    required this.code,
    required this.severity,
    required this.message,
    this.objectIds = const [],
    this.areaId,
    this.floorId,
  });
  final String code;
  final RestaurantValidationSeverity severity;
  final String message;
  final List<String> objectIds;
  final String? areaId;
  final String? floorId;
  bool get blocksPublish => severity == RestaurantValidationSeverity.error ||
      severity == RestaurantValidationSeverity.blocking;
}

class RestaurantValidationReport {
  RestaurantValidationReport(Iterable<RestaurantValidationFinding> findings)
      : findings = List.unmodifiable(findings);
  final List<RestaurantValidationFinding> findings;
  bool get canPublish => !findings.any((finding) => finding.blocksPublish);
  int count(RestaurantValidationSeverity severity) =>
      findings.where((finding) => finding.severity == severity).length;
}

/// Policy values are millimetres. Physical standards are injected by the host.
class RestaurantSpatialValidationPolicy {
  const RestaurantSpatialValidationPolicy({
    this.overlapSeverity = RestaurantValidationSeverity.warning,
    this.minimumAisleWidthMm,
    this.minimumDoorApproachWidthMm,
    this.doorApproachDepthMm,
    this.minimumTableWidthMm,
    this.minimumTableHeightMm,
    this.checkAreaOverlap = false,
  });
  final RestaurantValidationSeverity overlapSeverity;
  final double? minimumAisleWidthMm;
  final double? minimumDoorApproachWidthMm;
  final double? doorApproachDepthMm;
  final double? minimumTableWidthMm;
  final double? minimumTableHeightMm;
  final bool checkAreaOverlap;
}

/// Pure-Dart validation. Findings never mutate the draft or grant publish
/// authority. AABB checks for rotated objects are conservative approximations.
class RestaurantSpatialValidator {
  const RestaurantSpatialValidator({
    this.policy = const RestaurantSpatialValidationPolicy(),
  });
  final RestaurantSpatialValidationPolicy policy;

  RestaurantValidationReport validate(RestaurantSpatialDocument document) {
    document.validated();
    final findings = <RestaurantValidationFinding>[];
    final floors = {for (final floor in document.floors) floor.id: floor};
    final areas = {for (final area in document.areas) area.id: area};
    final tables = {for (final table in document.tables) table.id: table};

    final codes = <String, String>{};
    for (final table in document.tables) {
      final normalized = table.code.trim().toLowerCase();
      final previous = codes[normalized];
      if (previous != null) {
        findings.add(RestaurantValidationFinding(
          code: 'table.duplicate_code',
          severity: RestaurantValidationSeverity.error,
          message: 'Table codes must be unique within the venue.',
          objectIds: [previous, table.id],
        ));
      } else {
        codes[normalized] = table.id;
      }
      final labels = <String>{};
      for (final seatId in table.seatIds) {
        final seat = document.seats.firstWhere((item) => item.id == seatId);
        final label = seat.label.trim().toLowerCase();
        if (label.isNotEmpty && !labels.add(label)) {
          findings.add(RestaurantValidationFinding(
            code: 'seat.duplicate_label',
            severity: RestaurantValidationSeverity.warning,
            message: 'Seat labels should be unique within a table.',
            objectIds: [table.id, seat.id],
          ));
        }
      }
    }

    for (final area in document.areas) {
      final floor = floors[area.floorId]!;
      if (!_contains(_Bounds(0, 0, floor.widthMm, floor.heightMm),
          _Bounds.fromRect(area.bounds))) {
        findings.add(RestaurantValidationFinding(
          code: 'area.outside_floor',
          severity: RestaurantValidationSeverity.error,
          message: 'Area "${area.name}" extends beyond its floor bounds.',
          areaId: area.id,
          floorId: floor.id,
        ));
      }
    }

    if (policy.checkAreaOverlap) {
      for (var i = 0; i < document.areas.length; i++) {
        for (var j = i + 1; j < document.areas.length; j++) {
          final a = document.areas[i];
          final b = document.areas[j];
          if (a.floorId == b.floorId &&
              _overlaps(_Bounds.fromRect(a.bounds), _Bounds.fromRect(b.bounds))) {
            findings.add(RestaurantValidationFinding(
              code: 'area.overlap',
              severity: policy.overlapSeverity,
              message: 'Areas "${a.name}" and "${b.name}" overlap.',
              areaId: a.id,
              floorId: a.floorId,
            ));
          }
        }
      }
    }

    final byArea = <String, List<RestaurantSpatialObject>>{};
    for (final object in document.objects) {
      byArea.putIfAbsent(object.areaId, () => []).add(object);
      final area = areas[object.areaId]!;
      final bounds = _effectiveBounds(object);
      if (!_contains(_Bounds(0, 0, area.bounds.width, area.bounds.height), bounds)) {
        findings.add(RestaurantValidationFinding(
          code: 'object.outside_area',
          severity: RestaurantValidationSeverity.error,
          message: 'Object "${object.id}" extends beyond its area.',
          objectIds: [object.id],
          areaId: area.id,
          floorId: area.floorId,
        ));
      }
      if (object.kind == RestaurantSpatialObjectKind.table) {
        final table = tables[object.tableId]!;
        if (policy.minimumTableWidthMm case final minimum?
            when bounds.width < minimum) {
          findings.add(RestaurantValidationFinding(
            code: 'table.width_below_policy',
            severity: RestaurantValidationSeverity.warning,
            message: 'Table "${table.code}" is narrower than the configured minimum.',
            objectIds: [object.id], areaId: area.id, floorId: area.floorId,
          ));
        }
        if (policy.minimumTableHeightMm case final minimum?
            when bounds.height < minimum) {
          findings.add(RestaurantValidationFinding(
            code: 'table.height_below_policy',
            severity: RestaurantValidationSeverity.warning,
            message: 'Table "${table.code}" is shorter than the configured minimum.',
            objectIds: [object.id], areaId: area.id, floorId: area.floorId,
          ));
        }
        if (table.seatIds.length < table.capacity) {
          findings.add(RestaurantValidationFinding(
            code: 'table.capacity_unseated',
            severity: RestaurantValidationSeverity.info,
            message: 'Table "${table.code}" has capacity beyond its configured seat identities.',
            objectIds: [object.id], areaId: area.id, floorId: area.floorId,
          ));
        }
      }
    }

    for (final entry in byArea.entries) {
      final area = areas[entry.key]!;
      final objects = entry.value;
      for (var i = 0; i < objects.length; i++) {
        for (var j = i + 1; j < objects.length; j++) {
          final a = objects[i];
          final b = objects[j];
          if (_overlaps(_effectiveBounds(a), _effectiveBounds(b))) {
            findings.add(RestaurantValidationFinding(
              code: 'object.overlap',
              severity: policy.overlapSeverity,
              message: 'Spatial objects overlap; review the placement.',
              objectIds: [a.id, b.id], areaId: area.id, floorId: area.floorId,
            ));
          }
        }
      }
      _validateDoorApproaches(objects, area, findings);
      _validateAisleGaps(objects, area, findings);
    }
    return RestaurantValidationReport(findings);
  }

  void _validateDoorApproaches(List<RestaurantSpatialObject> objects,
      RestaurantArea area, List<RestaurantValidationFinding> findings) {
    final width = policy.minimumDoorApproachWidthMm;
    final depth = policy.doorApproachDepthMm;
    if (width == null || depth == null || width <= 0 || depth <= 0) return;
    for (final door in objects.where((o) => o.kind == RestaurantSpatialObjectKind.door)) {
      final d = _effectiveBounds(door);
      final approach = _Bounds(
        d.left - (width - d.width) / 2, d.bottom,
        d.left + (width + d.width) / 2, d.bottom + depth,
      );
      for (final obstacle in objects.where((o) => o.id != door.id)) {
        if (_overlaps(approach, _effectiveBounds(obstacle))) {
          findings.add(RestaurantValidationFinding(
            code: 'door.approach_obstructed',
            severity: RestaurantValidationSeverity.warning,
            message: 'Configured door approach clearance is obstructed.',
            objectIds: [door.id, obstacle.id], areaId: area.id,
          ));
        }
      }
    }
  }

  void _validateAisleGaps(List<RestaurantSpatialObject> objects,
      RestaurantArea area, List<RestaurantValidationFinding> findings) {
    final minimum = policy.minimumAisleWidthMm;
    if (minimum == null || minimum <= 0) return;
    final items = objects.where((o) => o.kind != RestaurantSpatialObjectKind.label).toList();
    for (var i = 0; i < items.length; i++) {
      for (var j = i + 1; j < items.length; j++) {
        final a = _effectiveBounds(items[i]);
        final b = _effectiveBounds(items[j]);
        final overlapY = a.top < b.bottom && b.top < a.bottom;
        final overlapX = a.left < b.right && b.left < a.right;
        final gap = overlapY
            ? math.max(a.left, b.left) - math.min(a.right, b.right)
            : overlapX
                ? math.max(a.top, b.top) - math.min(a.bottom, b.bottom)
                : double.infinity;
        if (gap > 0 && gap < minimum) {
          findings.add(RestaurantValidationFinding(
            code: 'aisle.below_configured_width',
            severity: RestaurantValidationSeverity.warning,
            message: 'Gap between objects is below the configured aisle width.',
            objectIds: [items[i].id, items[j].id], areaId: area.id,
          ));
        }
      }
    }
  }
}

class _Bounds {
  const _Bounds(this.left, this.top, this.right, this.bottom);
  factory _Bounds.fromRect(LayoutRect r) =>
      _Bounds(r.left, r.top, r.left + r.width, r.top + r.height);
  final double left, top, right, bottom;
  double get width => right - left;
  double get height => bottom - top;
}

_Bounds _effectiveBounds(RestaurantSpatialObject object) {
  final b = _Bounds.fromRect(object.bounds);
  final radians = object.rotationDegrees * math.pi / 180;
  final c = math.cos(radians).abs();
  final s = math.sin(radians).abs();
  final width = b.width * c + b.height * s;
  final height = b.width * s + b.height * c;
  final cx = (b.left + b.right) / 2;
  final cy = (b.top + b.bottom) / 2;
  return _Bounds(cx - width / 2, cy - height / 2, cx + width / 2, cy + height / 2);
}

bool _contains(_Bounds outer, _Bounds inner) =>
    inner.left >= outer.left && inner.top >= outer.top &&
    inner.right <= outer.right && inner.bottom <= outer.bottom;

bool _overlaps(_Bounds a, _Bounds b) =>
    a.left < b.right && a.right > b.left &&
    a.top < b.bottom && a.bottom > b.top;
