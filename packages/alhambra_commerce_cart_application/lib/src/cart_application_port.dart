import 'package:alhambra_commerce_cart_domain/alhambra_commerce_cart_domain.dart';
import 'cart_execution_scope.dart';

abstract interface class CartAuthorizationPort {
  Future<bool> canRead({required CartExecutionScope scope});
  Future<bool> canAddLine({required CartExecutionScope scope,
    required String productId, required String? variantId});
  Future<bool> canUpdateLine({required CartExecutionScope scope,
    required String lineId});
  Future<bool> canRemoveLine({required CartExecutionScope scope,
    required String lineId});
  Future<bool> canClear({required CartExecutionScope scope});
}

/// Must atomically enforce expected revision and idempotency, persist the
/// mutation, and append audit/outbox records in the same transaction.
abstract interface class CartTransactionPort {
  Future<CartSnapshot> addLine({required CartExecutionScope scope,
    required CartAddLineCommand command, required String payloadFingerprint,
    required String newLineId, required String auditId, required String eventId});
  Future<CartSnapshot> updateLineQuantity({required CartExecutionScope scope,
    required CartUpdateLineQuantityCommand command,
    required String payloadFingerprint, required String auditId,
    required String eventId});
  Future<CartSnapshot> removeLine({required CartExecutionScope scope,
    required CartRemoveLineCommand command, required String payloadFingerprint,
    required String auditId, required String eventId});
  Future<CartSnapshot> clear({required CartExecutionScope scope,
    required CartClearCommand command, required String payloadFingerprint,
    required String auditId, required String eventId});
}

final class CartAuthorizationDenied implements Exception {
  const CartAuthorizationDenied(this.operation);
  final String operation;
  @override
  String toString() => 'Cart operation is not authorized: $operation.';
}
final class CartRevisionConflict implements Exception {
  const CartRevisionConflict();
  @override
  String toString() => 'Cart revision conflicts with current state.';
}
final class CartIdempotencyConflict implements Exception {
  const CartIdempotencyConflict();
  @override
  String toString() => 'Cart idempotency key was reused with a different payload.';
}
