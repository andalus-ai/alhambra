import '../models/ledger_posting.dart';

/// Stable identity of an upstream event that may create one ledger posting.
///
/// The identity is scoped by tenant, legal entity, source system and source
/// document/event version. Adapters must enforce uniqueness for all fields
/// together; a client-provided journal ID alone is not an idempotency key.
class PostingSourceIdentity {
  PostingSourceIdentity({
    required this.tenantId,
    required this.companyId,
    required this.sourceSystem,
    required this.sourceType,
    required this.sourceId,
    required this.eventVersion,
  }) {
    if (tenantId.trim().isEmpty ||
        companyId.trim().isEmpty ||
        sourceSystem.trim().isEmpty ||
        sourceType.trim().isEmpty ||
        sourceId.trim().isEmpty) {
      throw ArgumentError('Posting source identity fields must not be blank');
    }
    if (eventVersion < 1) {
      throw ArgumentError.value(eventVersion, 'eventVersion', 'Must be positive');
    }
  }

  final String tenantId;
  final String companyId;
  final String sourceSystem;
  final String sourceType;
  final String sourceId;
  final int eventVersion;

  @override
  bool operator ==(Object other) =>
      other is PostingSourceIdentity &&
      other.tenantId == tenantId &&
      other.companyId == companyId &&
      other.sourceSystem == sourceSystem &&
      other.sourceType == sourceType &&
      other.sourceId == sourceId &&
      other.eventVersion == eventVersion;

  @override
  int get hashCode => Object.hash(
    tenantId,
    companyId,
    sourceSystem,
    sourceType,
    sourceId,
    eventVersion,
  );
}

/// Durable idempotency evidence for a source identity and canonical payload.
class PostingIdempotencyRecord {
  PostingIdempotencyRecord({
    required this.source,
    required this.contentFingerprint,
    required this.postingId,
    required this.recordedAt,
  }) {
    if (contentFingerprint.trim().isEmpty || postingId.trim().isEmpty) {
      throw ArgumentError('Fingerprint and posting ID must not be blank');
    }
  }

  final PostingSourceIdentity source;
  final String contentFingerprint;
  final String postingId;
  final DateTime recordedAt;
}

/// Audit evidence written in the same transaction as a posting.
class AccountingPostingAuditRecord {
  AccountingPostingAuditRecord({
    required this.id,
    required this.source,
    required this.postingId,
    required this.actorId,
    required this.action,
    required this.occurredAt,
    this.detailsJson = '{}',
  }) {
    if (id.trim().isEmpty ||
        postingId.trim().isEmpty ||
        actorId.trim().isEmpty ||
        action.trim().isEmpty) {
      throw ArgumentError('Audit identity, actor and action are required');
    }
  }

  final String id;
  final PostingSourceIdentity source;
  final String postingId;
  final String actorId;
  final String action;
  final DateTime occurredAt;
  final String detailsJson;
}

/// Outbox event persisted atomically with the ledger posting.
///
/// Delivery is expected to be at-least-once. Consumers must deduplicate by
/// [eventId], and dispatchers must only publish committed rows.
class AccountingPostingOutboxMessage {
  AccountingPostingOutboxMessage({
    required this.eventId,
    required this.aggregateId,
    required this.eventType,
    required this.occurredAt,
    required this.payloadJson,
  }) {
    if (eventId.trim().isEmpty ||
        aggregateId.trim().isEmpty ||
        eventType.trim().isEmpty ||
        payloadJson.trim().isEmpty) {
      throw ArgumentError('Outbox event identity, type and payload are required');
    }
  }

  final String eventId;
  final String aggregateId;
  final String eventType;
  final DateTime occurredAt;
  final String payloadJson;
}

/// Transaction-scoped persistence operations for one accounting posting.
///
/// Implementations MUST provide a real database transaction with rollback,
/// isolation appropriate for concurrent source replays, and database-enforced
/// uniqueness for [PostingSourceIdentity]. Every write below must commit or
/// roll back together. An in-memory or preference/snapshot implementation
/// does not satisfy this production contract.
abstract interface class AccountingPostingTransaction {
  /// Returns the posting already associated with [source], if any.
  Future<LedgerPosting?> findPostingBySource(PostingSourceIdentity source);

  /// Inserts a new immutable posting. Duplicate posting/source keys fail.
  Future<void> insertPosting(LedgerPosting posting);

  /// Inserts idempotency evidence. Duplicate source identities fail atomically.
  Future<void> insertIdempotencyRecord(PostingIdempotencyRecord record);

  /// Appends immutable audit evidence.
  Future<void> appendAuditRecord(AccountingPostingAuditRecord record);

  /// Appends an outbox message that is invisible to dispatchers until commit.
  Future<void> appendOutboxMessage(AccountingPostingOutboxMessage message);
}

/// Atomic boundary for posting-related persistence.
///
/// The callback and all its writes either commit together or have no effect.
/// Adapters must not implement this by sequencing independent preference writes.
abstract interface class AccountingPostingUnitOfWork {
  Future<T> runInTransaction<T>(
    Future<T> Function(AccountingPostingTransaction transaction) action,
  );
}
