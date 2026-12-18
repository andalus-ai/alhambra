import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

/// Scope resolved by the authenticated host/composition root.
///
/// This is a trusted input boundary, not a DTO to deserialize from a request.
/// Only pass values produced by the host's authentication and membership
/// resolution flow. Dart visibility is not a security boundary: callers that
/// can construct this value are trusted application composition code.
final class InventoryExecutionScope {
  InventoryExecutionScope({
    required this.tenantId,
    required this.workspaceId,
    required this.principalId,
    required Set<String> warehouseIds,
  }) : warehouseIds = Set.unmodifiable(warehouseIds) {
    for (final value in [tenantId, workspaceId, principalId]) {
      if (value.trim().isEmpty) {
        throw ArgumentError('Execution scope identifiers must not be empty.');
      }
    }
    if (this.warehouseIds.isEmpty ||
        this.warehouseIds.any((value) => value.trim().isEmpty)) {
      throw ArgumentError('At least one valid warehouse scope is required.');
    }
  }

  final String tenantId;
  final String workspaceId;
  final String principalId;
  final Set<String> warehouseIds;

  /// Stable database partition key. It is not an authorization credential.
  String get persistenceScope => '${tenantId.length}:$tenantId${workspaceId.length}:$workspaceId';
}

abstract interface class InventoryAuthorizationPort {
  Future<bool> canReceive({
    required InventoryExecutionScope scope,
    required String productId,
    required String warehouseId,
  });
}

abstract interface class InventoryReceivingTransactionPort {
  /// Must atomically persist receipt, lot, idempotency result, audit and outbox.
  Future<InventoryLotSnapshot> receive({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotReceiptCommand command,
    required String payloadFingerprint,
    required String lotId,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  });
}

abstract interface class InventoryIdGenerator {
  String nextId(String purpose);
}

/// Thrown when a scoped idempotency key is reused for a different request.
final class InventoryIdempotencyConflict implements Exception {
  const InventoryIdempotencyConflict();

  @override
  String toString() => 'Inventory idempotency key conflicts with prior request.';
}

/// Thrown when a receipt identifier has already been accepted.
final class InventoryReceiptConflict implements Exception {
  const InventoryReceiptConflict();

  @override
  String toString() => 'Inventory receipt identifier already exists.';
}

/// A source document line has already been received in this scope.
final class InventoryReceiptSourceConflict implements Exception {
  const InventoryReceiptSourceConflict();

  @override
  String toString() => 'Inventory receipt source line already exists.';
}
