class PostingSourceIdentity {
  PostingSourceIdentity({
    required this.tenantId, required this.companyId,
    required this.sourceSystem, required this.sourceType,
    required this.sourceId, required this.eventVersion,
  }) {
    if ([tenantId, companyId, sourceSystem, sourceType, sourceId]
        .any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Posting source identity fields must not be blank');
    }
    if (eventVersion < 1) {
      throw ArgumentError.value(eventVersion, 'eventVersion', 'Must be positive');
    }
  }
  final String tenantId, companyId, sourceSystem, sourceType, sourceId;
  final int eventVersion;
  @override
  bool operator ==(Object other) => other is PostingSourceIdentity &&
      other.tenantId == tenantId && other.companyId == companyId &&
      other.sourceSystem == sourceSystem && other.sourceType == sourceType &&
      other.sourceId == sourceId && other.eventVersion == eventVersion;
  @override
  int get hashCode => Object.hash(tenantId, companyId, sourceSystem, sourceType, sourceId, eventVersion);
}

class PostingIdempotencyRecord {
  PostingIdempotencyRecord({required this.source, required this.contentFingerprint, required this.postingId, required this.recordedAt}) {
    if (contentFingerprint.trim().isEmpty || postingId.trim().isEmpty) throw ArgumentError('Fingerprint and posting ID must not be blank');
  }
  final PostingSourceIdentity source;
  final String contentFingerprint, postingId;
  final DateTime recordedAt;
}

class AccountingPostingAuditRecord {
  AccountingPostingAuditRecord({required this.id, required this.source, required this.postingId, required this.actorId, required this.action, required this.occurredAt, this.detailsJson = '{}'}) {
    if ([id, postingId, actorId, action].any((value) => value.trim().isEmpty)) throw ArgumentError('Audit identity, actor and action are required');
  }
  final String id, postingId, actorId, action, detailsJson;
  final PostingSourceIdentity source;
  final DateTime occurredAt;
}

class AccountingPostingOutboxMessage {
  AccountingPostingOutboxMessage({required this.eventId, required this.aggregateId, required this.eventType, required this.occurredAt, required this.payloadJson}) {
    if ([eventId, aggregateId, eventType, payloadJson].any((value) => value.trim().isEmpty)) throw ArgumentError('Outbox event identity, type and payload are required');
  }
  final String eventId, aggregateId, eventType, payloadJson;
  final DateTime occurredAt;
}
