import 'kitchen_order_dispatch.dart';
import 'kitchen_order_dispatch_transaction.dart';

/// Coordinates acceptance of an already-accepted Commerce order by Kitchen.
///
/// This is a composition service, not an authorization or persistence adapter.
/// The host must obtain [trustedScopeId] from authenticated request context,
/// compute [payloadFingerprint] from a canonical serialization of every
/// dispatch-relevant field, and call this service only after Commerce has
/// committed the order revision.
class KitchenOrderDispatchAcceptanceService {
  const KitchenOrderDispatchAcceptanceService({required this.transactions});

  final KitchenOrderDispatchTransactionPort transactions;

  /// Maps and atomically commits one accepted Commerce order revision.
  ///
  /// Exact retries are resolved by the host transaction port. The host must
  /// enforce uniqueness on (trusted scope, idempotency key), compare the
  /// canonical fingerprint, and commit all station tickets with one outbox
  /// event in the same database transaction.
  Future<KitchenDispatchCommitResult> accept({
    required AcceptedCommerceOrderSnapshot acceptedOrder,
    required String trustedScopeId,
    required String payloadFingerprint,
    required DateTime occurredAt,
  }) {
    _requireTrustedValue(trustedScopeId, 'trustedScopeId');
    _requireTrustedValue(payloadFingerprint, 'payloadFingerprint');

    final batch =
        KitchenOrderDispatchBatch.fromAcceptedOrder(acceptedOrder);
    return transactions.commitAcceptedBatch(
      trustedScopeId: trustedScopeId,
      payloadFingerprint: payloadFingerprint,
      batch: batch,
      occurredAt: occurredAt.toUtc(),
    );
  }
}

void _requireTrustedValue(String value, String field) {
  if (value.trim().isEmpty || value != value.trim()) {
    throw ArgumentError.value(
      value,
      field,
      'Must be a non-empty stable value supplied by the host.',
    );
  }
}
