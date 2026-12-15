import 'package:alhambra_layout_core/layout_core.dart';

import 'restaurant_spatial_models.dart';

/// Host-provided policy for destructive changes that could affect bookings.
typedef RestaurantSeatRemovalPolicy = bool Function(
  String tableId,
  List<String> removedSeatIds,
);

typedef RestaurantTableDeletionPolicy = bool Function(
  String tableId,
  List<String> seatIds,
);

/// Immutable result of one accepted semantic draft command.
class RestaurantSpatialCommandResult {
  const RestaurantSpatialCommandResult({
    required this.document,
    required this.replayed,
  });

  final RestaurantSpatialDocument document;
  final bool replayed;
}

/// Revision-safe, in-memory command application for Restaurant spatial drafts.
///
/// This class is deliberately not a persistence or authorization boundary.
/// The host must supply trusted scope, authorization, durable ID generators,
/// reservation-aware policies and an atomic persistence transaction. Its
/// idempotency cache is process-local; durable replay protection belongs in
/// the host transaction/outbox boundary.
class RestaurantSpatialCommandService {
  RestaurantSpatialCommandService({
    required this.newId,
    required this.newRevisionId,
    required this.nowUtc,
    required this.allowSeatRemoval,
    required this.allowTableDeletion,
  });

  final String Function() newId;
  final String Function() newRevisionId;
  final DateTime Function() nowUtc;
  final RestaurantSeatRemovalPolicy allowSeatRemoval;
  final RestaurantTableDeletionPolicy allowTableDeletion;

  final Map<String, _CachedCommand> _completed = {};

  RestaurantSpatialCommandResult updateTable({
    required RestaurantSpatialDocument document,
    required int expectedRevision,
    required String idempotencyKey,
    required String tableId,
    required String code,
    required int capacity,
  }) {
    final normalizedCode = code.trim();
    final fingerprint = 'updateTable|$tableId|$normalizedCode|$capacity';
    return _execute(document, expectedRevision, idempotencyKey, fingerprint, () {
      if (normalizedCode.isEmpty) {
        throw const RestaurantSpatialCommandException('emptyTableCode');
      }
      if (capacity <= 0) {
        throw const RestaurantSpatialCommandException('invalidCapacity');
      }
      final table = _table(document, tableId);
      if (table.seatIds.length > capacity) {
        throw const RestaurantSpatialCommandException('capacityBelowSeatCount');
      }
      _ensureUniqueCode(document, normalizedCode, excludingTableId: tableId);
      final tables = [
        for (final item in document.tables)
          if (item.id == tableId)
            RestaurantTable(
              id: item.id,
              code: normalizedCode,
              capacity: capacity,
              seatIds: item.seatIds,
            )
          else
            item,
      ];
      return _copy(document, tables: tables);
    });
  }

  /// Reconciles seat labels while preserving existing seat IDs by position.
  /// Removed identities are checked by the host-supplied reservation policy.
  RestaurantSpatialCommandResult reconcileSeats({
    required RestaurantSpatialDocument document,
    required int expectedRevision,
    required String idempotencyKey,
    required String tableId,
    required List<String> seatLabels,
  }) {
    final labels = List<String>.unmodifiable(seatLabels.map((e) => e.trim()));
    final fingerprint = 'reconcileSeats|$tableId|${labels.join("\u001f")}';
    return _execute(document, expectedRevision, idempotencyKey, fingerprint, () {
      final table = _table(document, tableId);
      if (labels.any((label) => label.isEmpty)) {
        throw const RestaurantSpatialCommandException('emptySeatLabel');
      }
      if (labels.length > table.capacity) {
        throw const RestaurantSpatialCommandException('capacityBelowSeatCount');
      }
      final oldSeats = [
        for (final id in table.seatIds) _seat(document, id),
      ];
      final retainedCount = labels.length < oldSeats.length
          ? labels.length
          : oldSeats.length;
      final removed = oldSeats.skip(retainedCount).map((seat) => seat.id).toList();
      if (removed.isNotEmpty && !allowSeatRemoval(tableId, removed)) {
        throw const RestaurantSpatialCommandException('seatRemovalBlocked');
      }

      final nextSeats = <RestaurantSeat>[];
      for (var i = 0; i < labels.length; i++) {
        if (i < oldSeats.length) {
          nextSeats.add(RestaurantSeat(
            id: oldSeats[i].id,
            tableId: tableId,
            label: labels[i],
          ));
        } else {
          nextSeats.add(RestaurantSeat(
            id: _freshId(document, nextSeats.map((e) => e.id).toSet()),
            tableId: tableId,
            label: labels[i],
          ));
        }
      }
      final retainedIds = nextSeats.map((seat) => seat.id).toSet();
      final seats = [
        for (final seat in document.seats)
          if (seat.tableId != tableId || retainedIds.contains(seat.id)) seat,
      ];
      seats.addAll(nextSeats.where((seat) => !document.seats.any((old) => old.id == seat.id)));
      final tables = [
        for (final item in document.tables)
          if (item.id == tableId)
            RestaurantTable(
              id: item.id,
              code: item.code,
              capacity: item.capacity,
              seatIds: nextSeats.map((seat) => seat.id),
            )
          else
            item,
      ];
      return _copy(document, tables: tables, seats: seats);
    });
  }

  /// Semantic duplication creates a new table, placement and every seat ID.
  RestaurantSpatialCommandResult duplicateTable({
    required RestaurantSpatialDocument document,
    required int expectedRevision,
    required String idempotencyKey,
    required String tableId,
    required String newCode,
    required String areaId,
  }) {
    final code = newCode.trim();
    final fingerprint = 'duplicateTable|$tableId|$code|$areaId';
    return _execute(document, expectedRevision, idempotencyKey, fingerprint, () {
      final source = _table(document, tableId);
      if (code.isEmpty) {
        throw const RestaurantSpatialCommandException('emptyTableCode');
      }
      _ensureUniqueCode(document, code);
      final sourcePlacement = document.objects.where(
        (object) => object.kind == RestaurantSpatialObjectKind.table &&
            object.tableId == tableId && object.areaId == areaId,
      ).firstOrNull;
      if (sourcePlacement == null) {
        throw const RestaurantSpatialCommandException('tablePlacementNotFound');
      }
      final tableIdNew = _freshId(document, {});
      final placementIdNew = _freshId(document, {tableIdNew});
      final newSeats = <RestaurantSeat>[];
      for (final seatId in source.seatIds) {
        final seat = _seat(document, seatId);
        newSeats.add(RestaurantSeat(
          id: _freshId(document, {
            tableIdNew,
            placementIdNew,
            ...newSeats.map((item) => item.id),
          }),
          tableId: tableIdNew,
          label: seat.label,
        ));
      }
      final newTable = RestaurantTable(
        id: tableIdNew,
        code: code,
        capacity: source.capacity,
        seatIds: newSeats.map((seat) => seat.id),
      );
      final newPlacement = RestaurantSpatialObject(
        id: placementIdNew,
        areaId: sourcePlacement.areaId,
        kind: RestaurantSpatialObjectKind.table,
        bounds: LayoutRect(
          left: sourcePlacement.bounds.left,
          top: sourcePlacement.bounds.top,
          width: sourcePlacement.bounds.width,
          height: sourcePlacement.bounds.height,
        ),
        rotationDegrees: sourcePlacement.rotationDegrees,
        assetId: sourcePlacement.assetId,
        tableId: tableIdNew,
      );
      return _copy(
        document,
        tables: [...document.tables, newTable],
        seats: [...document.seats, ...newSeats],
        objects: [...document.objects, newPlacement],
      );
    });
  }

  /// Removes only the visual placement; canonical table and seats are retained.
  RestaurantSpatialCommandResult detachTablePlacement({
    required RestaurantSpatialDocument document,
    required int expectedRevision,
    required String idempotencyKey,
    required String placementId,
  }) {
    final fingerprint = 'detachTablePlacement|$placementId';
    return _execute(document, expectedRevision, idempotencyKey, fingerprint, () {
      final placement = document.objects.where((item) => item.id == placementId).firstOrNull;
      if (placement == null || placement.kind != RestaurantSpatialObjectKind.table) {
        throw const RestaurantSpatialCommandException('tablePlacementNotFound');
      }
      return _copy(
        document,
        objects: document.objects.where((item) => item.id != placementId),
      );
    });
  }

  /// Deletes a canonical table only after the host confirms reference safety.
  RestaurantSpatialCommandResult deleteTable({
    required RestaurantSpatialDocument document,
    required int expectedRevision,
    required String idempotencyKey,
    required String tableId,
  }) {
    final fingerprint = 'deleteTable|$tableId';
    return _execute(document, expectedRevision, idempotencyKey, fingerprint, () {
      final table = _table(document, tableId);
      if (!allowTableDeletion(tableId, table.seatIds)) {
        throw const RestaurantSpatialCommandException('tableDeletionBlocked');
      }
      return _copy(
        document,
        tables: document.tables.where((item) => item.id != tableId),
        seats: document.seats.where((item) => item.tableId != tableId),
        objects: document.objects.where((item) => item.tableId != tableId),
      );
    });
  }

  RestaurantSpatialCommandResult _execute(
    RestaurantSpatialDocument document,
    int expectedRevision,
    String key,
    String fingerprint,
    RestaurantSpatialDocument Function() apply,
  ) {
    if (key.trim().isEmpty) {
      throw const RestaurantSpatialCommandException('emptyIdempotencyKey');
    }
    final cached = _completed[key];
    if (cached != null) {
      if (cached.fingerprint != fingerprint) {
        throw const RestaurantSpatialCommandException('idempotencyKeyConflict');
      }
      return RestaurantSpatialCommandResult(
        document: cached.document,
        replayed: true,
      );
    }
    if (document.revision.number != expectedRevision) {
      throw const RestaurantSpatialCommandException('staleRevision');
    }
    document.validated();
    final changed = apply();
    final nextRevision = RestaurantLayoutRevision(
      id: newRevisionId(),
      venueId: document.venue.id,
      number: document.revision.number + 1,
      createdAtUtc: nowUtc().toUtc(),
      basedOnRevisionId: document.revision.id,
    );
    final resultDocument = RestaurantSpatialDocument(
      schemaVersion: changed.schemaVersion,
      venue: changed.venue,
      revision: nextRevision,
      floors: changed.floors,
      areas: changed.areas,
      tables: changed.tables,
      seats: changed.seats,
      objects: changed.objects,
    ).validated();
    _completed[key] = _CachedCommand(fingerprint, resultDocument);
    return RestaurantSpatialCommandResult(document: resultDocument, replayed: false);
  }

  RestaurantSpatialDocument _copy(
    RestaurantSpatialDocument source, {
    Iterable<RestaurantTable>? tables,
    Iterable<RestaurantSeat>? seats,
    Iterable<RestaurantSpatialObject>? objects,
  }) => RestaurantSpatialDocument(
    schemaVersion: source.schemaVersion,
    venue: source.venue,
    revision: source.revision,
    floors: source.floors,
    areas: source.areas,
    tables: tables ?? source.tables,
    seats: seats ?? source.seats,
    objects: objects ?? source.objects,
  );

  RestaurantTable _table(RestaurantSpatialDocument document, String id) =>
      document.tables.where((item) => item.id == id).firstOrNull ??
      (throw const RestaurantSpatialCommandException('tableNotFound'));

  RestaurantSeat _seat(RestaurantSpatialDocument document, String id) =>
      document.seats.where((item) => item.id == id).firstOrNull ??
      (throw const RestaurantSpatialCommandException('seatNotFound'));

  void _ensureUniqueCode(
    RestaurantSpatialDocument document,
    String code, {
    String? excludingTableId,
  }) {
    final normalized = code.toLowerCase();
    if (document.tables.any((table) =>
        table.id != excludingTableId && table.code.trim().toLowerCase() == normalized)) {
      throw const RestaurantSpatialCommandException('duplicateTableCode');
    }
  }

  String _freshId(RestaurantSpatialDocument document, Set<String> additional) {
    final id = newId();
    final used = <String>{
      document.venue.id,
      ...document.floors.map((e) => e.id),
      ...document.areas.map((e) => e.id),
      ...document.tables.map((e) => e.id),
      ...document.seats.map((e) => e.id),
      ...document.objects.map((e) => e.id),
      ...additional,
    };
    if (id.trim().isEmpty || used.contains(id)) {
      throw const RestaurantSpatialCommandException('generatedIdCollision');
    }
    return id;
  }
}

class RestaurantSpatialCommandException implements Exception {
  const RestaurantSpatialCommandException(this.code);
  final String code;

  @override
  String toString() => 'RestaurantSpatialCommandException($code)';
}

class _CachedCommand {
  const _CachedCommand(this.fingerprint, this.document);
  final String fingerprint;
  final RestaurantSpatialDocument document;
}
