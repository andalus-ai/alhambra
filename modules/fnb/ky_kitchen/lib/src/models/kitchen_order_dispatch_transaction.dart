import 'kitchen_order_dispatch.dart';

/// Immutable notification committed with a Commerce-to-Kitchen dispatch.
///
/// It contains references only; the outbox does not own order or ticket data.
class KitchenOrderDispatchOutboxEvent {
  KitchenOrderDispatchOutboxEvent({
    required this.eventId,
    required this.scopeId,
    required this.idempotencyKey,
    required this.orderId,
    required this.orderRevision,
    required Iterable<String> ticketIds,
    required this.occurredAt,
  }) : ticketIds = List.unmodifiable(ticketIds);

  final String eventId;

  /// Trusted host scope, never copied from a UI or Commerce DTO.
  final String scopeId;
  final String idempotencyKey;
  final String orderId;
  final int orderRevision;
  final List<String> ticketIds;
  final DateTime occurredAt;
}

enum KitchenDispatchCommitOutcome {
  committed,
  duplicate,
  idempotencyConflict,
}

/// Result of atomically persisting a dispatch claim, tickets and outbox event.
class KitchenDispatchCommitResult {
  const KitchenDispatchCommitResult({
    required this.outcome,
    required Iterable<String> ticketIds,
    this.outboxEventId,
  }) : ticketIds = List.unmodifiable(ticketIds);

  final KitchenDispatchCommitOutcome outcome;
  final List<String> ticketIds;
  final String? outboxEventId;
}

/// Atomic write boundary implemented by the trusted application host.
///
/// Implementations must perform one database transaction containing:
/// 1. a unique dispatch claim on (trustedScopeId, idempotencyKey),
/// 2. all station tickets,
/// 3. the outbox event.
///
/// The host computes [payloadFingerprint] from a canonical serialization of
/// every dispatch-relevant field. A duplicate key with a different fingerprint
/// MUST return [KitchenDispatchCommitOutcome.idempotencyConflict]. An exact
/// replay returns the original ticket and event IDs without emitting again.
///
/// This is a persistence contract only. It does not provide a database
/// implementation, tenant authorization or a distributed transaction with
/// Commerce. The caller must obtain trustedScopeId from authenticated host
/// context and call this port only after Commerce has accepted the order.
abstract interface class KitchenOrderDispatchTransactionPort {
  Future<KitchenDispatchCommitResult> commitAcceptedBatch({
    required String trustedScopeId,
    required String payloadFingerprint,
    required KitchenOrderDispatchBatch batch,
    required DateTime occurredAt,
  });
}

enum KitchenDispatchOutboxState { pending, leased, delivered, deadLetter }

/// A leased outbox item returned by the host persistence adapter.
class KitchenDispatchOutboxLease {
  const KitchenDispatchOutboxLease({
    required this.event,
    required this.attempt,
    required this.leaseToken,
    required this.leaseUntil,
  });

  final KitchenOrderDispatchOutboxEvent event;
  final int attempt;
  final String leaseToken;
  final DateTime leaseUntil;
}

/// Durable delivery contract for committed kitchen dispatch events.
///
/// Claiming must be atomic across workers. Acknowledgement and retry must be
/// conditional on the current lease token so an expired worker cannot complete
/// a message reclaimed by another worker. Delivery is at-least-once; consumers
/// deduplicate by eventId.
abstract interface class KitchenOrderDispatchOutboxPort {
  Future<List<KitchenDispatchOutboxLease>> claim({
    required String workerId,
    required DateTime now,
    required Duration leaseDuration,
    required int limit,
    required int maxAttempts,
  });

  Future<bool> markDelivered({
    required String eventId,
    required String leaseToken,
    required DateTime deliveredAt,
  });

  Future<bool> reschedule({
    required String eventId,
    required String leaseToken,
    required DateTime nextAttemptAt,
    required String errorCode,
    required int maxAttempts,
  });
}

/// Publishes a committed dispatch notification to a host-selected transport.
abstract interface class KitchenOrderDispatchPublisher {
  /// Must be safe for duplicate eventId delivery (at-least-once semantics).
  Future<void> publish(KitchenOrderDispatchOutboxEvent event);
}


class KitchenOrderDispatchOutboxReport {
  const KitchenOrderDispatchOutboxReport({
    required this.claimed,
    required this.delivered,
    required this.rescheduled,
    required this.deadLettered,
  });

  final int claimed;
  final int delivered;
  final int rescheduled;
  final int deadLettered;
}

/// Leased, bounded-retry dispatcher for host-persisted kitchen outbox events.
class KitchenOrderDispatchOutboxDispatcher {
  KitchenOrderDispatchOutboxDispatcher({
    required this.store,
    required this.publisher,
    required this.workerId,
    this.leaseDuration = const Duration(seconds: 30),
    this.maxAttempts = 8,
    Duration Function(int attempt)? backoff,
    DateTime Function()? clock,
  }) : backoff = backoff ?? _defaultBackoff,
       clock = clock ?? DateTime.now {
    if (workerId.trim().isEmpty ||
        leaseDuration <= Duration.zero ||
        maxAttempts < 1) {
      throw ArgumentError('Invalid kitchen outbox dispatcher configuration.');
    }
  }

  final KitchenOrderDispatchOutboxPort store;
  final KitchenOrderDispatchPublisher publisher;
  final String workerId;
  final Duration leaseDuration;
  final int maxAttempts;
  final Duration Function(int attempt) backoff;
  final DateTime Function() clock;

  static Duration _defaultBackoff(int attempt) {
    final exponent = attempt.clamp(0, 8) as int;
    return Duration(seconds: 1 << exponent);
  }

  Future<KitchenOrderDispatchOutboxReport> dispatchBatch({int limit = 50}) async {
    if (limit < 1) throw ArgumentError.value(limit, 'limit', 'Must be positive.');
    final claimed = await store.claim(
      workerId: workerId,
      now: clock().toUtc(),
      leaseDuration: leaseDuration,
      limit: limit,
      maxAttempts: maxAttempts,
    );
    var delivered = 0;
    var rescheduled = 0;
    var deadLettered = 0;
    for (final lease in claimed) {
      try {
        await publisher.publish(lease.event);
        if (await store.markDelivered(
          eventId: lease.event.eventId,
          leaseToken: lease.leaseToken,
          deliveredAt: clock().toUtc(),
        )) {
          delivered++;
        }
      } catch (error) {
        final isDead = lease.attempt >= maxAttempts;
        final saved = await store.reschedule(
          eventId: lease.event.eventId,
          leaseToken: lease.leaseToken,
          nextAttemptAt: clock().toUtc().add(backoff(lease.attempt)),
          errorCode: error.runtimeType.toString(),
          maxAttempts: maxAttempts,
        );
        if (saved) {
          if (isDead) {
            deadLettered++;
          } else {
            rescheduled++;
          }
        }
      }
    }
    return KitchenOrderDispatchOutboxReport(
      claimed: claimed.length,
      delivered: delivered,
      rescheduled: rescheduled,
      deadLettered: deadLettered,
    );
  }
}
