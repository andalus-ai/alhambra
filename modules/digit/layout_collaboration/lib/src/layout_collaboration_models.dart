import 'package:alhambra_layout_core/layout_core.dart';

/// A participant's ephemeral presence in one editor document.
final class LayoutEditorPresence {
  LayoutEditorPresence({
    required this.participantId,
    required this.sessionId,
    required this.displayName,
    required this.lastSeenAt,
    this.avatarAssetId,
    this.cursorX,
    this.cursorY,
    Iterable<String> selectedNodeIds = const [],
    this.activeAsset,
  }) : selectedNodeIds = List.unmodifiable(selectedNodeIds) {
    if (participantId.trim().isEmpty ||
        sessionId.trim().isEmpty ||
        displayName.trim().isEmpty) {
      throw ArgumentError('Presence identity and display name are required.');
    }
    _requireUtc(lastSeenAt, 'lastSeenAt');
    if ((cursorX == null) != (cursorY == null) ||
        (cursorX != null && (!cursorX.isFinite || !cursorY!.isFinite))) {
      throw ArgumentError('Cursor coordinates must both be finite or absent.');
    }
    if (this.selectedNodeIds.any((id) => id.trim().isEmpty) ||
        this.selectedNodeIds.toSet().length != this.selectedNodeIds.length) {
      throw ArgumentError('Selected node IDs must be nonblank and unique.');
    }
    activeAsset?.validate();
  }

  final String participantId;
  final String sessionId;
  final String displayName;
  final String? avatarAssetId;
  final DateTime lastSeenAt;
  final double? cursorX;
  final double? cursorY;
  final List<String> selectedNodeIds;
  final LayoutMetadataAssetReference? activeAsset;

  bool isFreshAt(DateTime nowUtc, Duration ttl) {
    _requireUtc(nowUtc, 'nowUtc');
    if (ttl <= Duration.zero) {
      throw ArgumentError.value(ttl, 'ttl');
    }
    return !lastSeenAt.isAfter(nowUtc) &&
        nowUtc.difference(lastSeenAt) <= ttl;
  }
}

/// Snapshot replacement is intentional: the transport/host owns ordering and
/// expiry; consumers never infer presence by merging out-of-order messages.
final class LayoutPresenceSnapshot {
  LayoutPresenceSnapshot({
    required this.documentId,
    required this.capturedAt,
    required Iterable<LayoutEditorPresence> participants,
  }) : participants = List.unmodifiable(participants) {
    if (documentId.trim().isEmpty) {
      throw ArgumentError.value(documentId, 'documentId');
    }
    _requireUtc(capturedAt, 'capturedAt');
    final sessions = this.participants.map((p) => p.sessionId).toSet();
    if (sessions.length != this.participants.length) {
      throw ArgumentError('Presence session IDs must be unique per snapshot.');
    }
  }

  final String documentId;
  final DateTime capturedAt;
  final List<LayoutEditorPresence> participants;

  List<LayoutEditorPresence> freshParticipants(Duration ttl) =>
      participants.where((p) => p.isFreshAt(capturedAt, ttl)).toList();
}

/// A server-issued edit lease. [fencingToken] must increase whenever ownership
/// is reassigned; stale holders must be rejected by the host at commit time.
final class LayoutEditLease {
  const LayoutEditLease({
    required this.asset,
    required this.ownerParticipantId,
    required this.ownerSessionId,
    required this.fencingToken,
    required this.expiresAt,
  });

  final LayoutMetadataAssetReference asset;
  final String ownerParticipantId;
  final String ownerSessionId;
  final int fencingToken;
  final DateTime expiresAt;

  LayoutEditLease validated() {
    asset.validate();
    if (ownerParticipantId.trim().isEmpty ||
        ownerSessionId.trim().isEmpty ||
        fencingToken <= 0) {
      throw ArgumentError('Lease owner and positive fencing token required.');
    }
    _requireUtc(expiresAt, 'expiresAt');
    return this;
  }

  bool isActiveAt(DateTime nowUtc) {
    validated();
    _requireUtc(nowUtc, 'nowUtc');
    return expiresAt.isAfter(nowUtc);
  }

  bool isOwnedBy(String participantId, String sessionId) =>
      ownerParticipantId == participantId && ownerSessionId == sessionId;
}

enum LayoutLeaseDisposition {
  unowned,
  ownedBySelf,
  ownedByOther,
  expired,
  stale,
}

/// Deterministic lease interpretation. Caller supplies authoritative time and
/// the last observed fencing token; this type never reads a local clock.
LayoutLeaseDisposition classifyLayoutLease({
  required LayoutEditLease? lease,
  required String participantId,
  required String sessionId,
  required DateTime nowUtc,
  required int highestObservedFencingToken,
}) {
  _requireUtc(nowUtc, 'nowUtc');
  if (highestObservedFencingToken < 0) {
    throw ArgumentError.value(
      highestObservedFencingToken,
      'highestObservedFencingToken',
    );
  }
  if (lease == null) return LayoutLeaseDisposition.unowned;
  lease.validated();
  if (lease.fencingToken < highestObservedFencingToken) {
    return LayoutLeaseDisposition.stale;
  }
  if (!lease.isActiveAt(nowUtc)) return LayoutLeaseDisposition.expired;
  return lease.isOwnedBy(participantId, sessionId)
      ? LayoutLeaseDisposition.ownedBySelf
      : LayoutLeaseDisposition.ownedByOther;
}

/// Request contract only. The host must perform acquire/renew/release
/// atomically and verify the fencing token on every write.
final class LayoutEditLeaseRequest {
  const LayoutEditLeaseRequest({
    required this.asset,
    required this.participantId,
    required this.sessionId,
    required this.requestedTtl,
    this.expectedFencingToken,
  });

  final LayoutMetadataAssetReference asset;
  final String participantId;
  final String sessionId;
  final Duration requestedTtl;
  final int? expectedFencingToken;

  LayoutEditLeaseRequest validated() {
    asset.validate();
    if (participantId.trim().isEmpty ||
        sessionId.trim().isEmpty ||
        requestedTtl <= Duration.zero ||
        (expectedFencingToken != null && expectedFencingToken! <= 0)) {
      throw ArgumentError('Invalid edit lease request.');
    }
    return this;
  }
}

enum LayoutCollaborationChangeKind { versionPublished, leaseChanged }

/// Small notification envelope; consumers reload the authoritative snapshot
/// instead of treating this event as a replicated document mutation.
final class LayoutCollaborationChange {
  LayoutCollaborationChange({
    required this.changeId,
    required this.kind,
    required this.asset,
    required this.actorParticipantId,
    required this.actorSessionId,
    required this.occurredAt,
    this.previousAsset,
    this.sourceRevision,
    this.sequence,
    Iterable<String> changedPartIds = const [],
  }) : changedPartIds = List.unmodifiable(changedPartIds) {
    if (changeId.trim().isEmpty ||
        actorParticipantId.trim().isEmpty ||
        actorSessionId.trim().isEmpty) {
      throw ArgumentError('Change and actor identities are required.');
    }
    asset.validate();
    if (sequence != null && sequence! <= 0) {
      throw ArgumentError.value(sequence, 'sequence');
    }
    _requireUtc(occurredAt, 'occurredAt');
    previousAsset?.validate();
    if (kind == LayoutCollaborationChangeKind.versionPublished) {
      if (previousAsset == null ||
          previousAsset!.assetId != asset.assetId ||
          previousAsset!.version + 1 != asset.version ||
          sourceRevision == null ||
          sourceRevision! < 0) {
        throw ArgumentError('Published change requires immediate version lineage.');
      }
    }
    if (kind == LayoutCollaborationChangeKind.leaseChanged &&
        (previousAsset != null || sourceRevision != null)) {
      throw ArgumentError('Lease changes cannot carry version lineage.');
    }
    if (this.changedPartIds.any((id) => id.trim().isEmpty) ||
        this.changedPartIds.toSet().length != this.changedPartIds.length) {
      throw ArgumentError('Changed part IDs must be nonblank and unique.');
    }
  }

  final String changeId;
  final LayoutCollaborationChangeKind kind;
  final LayoutMetadataAssetReference asset;
  final LayoutMetadataAssetReference? previousAsset;
  final String actorParticipantId;
  final String actorSessionId;
  final DateTime occurredAt;
  final int? sourceRevision;
  /// Host-assigned, monotonically increasing sequence within the document.
  /// Null is retained only for legacy invalidation-only transports.
  final int? sequence;
  final List<String> changedPartIds;
}

/// A conflict observation, not a resolution or automatic rebase instruction.
final class LayoutCollaborationConflict {
  const LayoutCollaborationConflict({
    required this.expectedAsset,
    required this.actualAsset,
    required this.expectedRevision,
    required this.actualRevision,
    required this.observedAt,
  });

  final LayoutMetadataAssetReference expectedAsset;
  final LayoutMetadataAssetReference actualAsset;
  final int expectedRevision;
  final int actualRevision;
  final DateTime observedAt;

  LayoutCollaborationConflict validated() {
    expectedAsset.validate();
    actualAsset.validate();
    _requireUtc(observedAt, 'observedAt');
    if (expectedRevision < 0 || actualRevision < 0) {
      throw ArgumentError('Conflict revisions must be nonnegative.');
    }
    return this;
  }
}


/// Outcome of an atomic, lease-fenced publication attempt.
enum LayoutFencedPublicationStatus {
  published,
  alreadyPublished,
  revisionConflict,
  leaseRejected,
  idempotencyKeyConflict,
}

/// Immutable command envelope for publishing one new asset version.
///
/// [contentDigest] is a host-verified digest of the exact immutable content
/// being committed. It is also part of the idempotency identity; a retry with
/// the same key but a different digest must be rejected.
final class LayoutFencedPublicationRequest {
  LayoutFencedPublicationRequest({
    required this.documentId,
    required this.lease,
    required this.expectedAsset,
    required this.expectedRevision,
    required this.publishedAsset,
    required this.sourceRevision,
    required this.idempotencyKey,
    required this.contentDigest,
    Iterable<String> changedPartIds = const [],
  }) : changedPartIds = List.unmodifiable(changedPartIds);

  final String documentId;
  final LayoutEditLease lease;
  final LayoutMetadataAssetReference expectedAsset;
  final int expectedRevision;
  final LayoutMetadataAssetReference publishedAsset;
  final int sourceRevision;
  final String idempotencyKey;
  final String contentDigest;
  final List<String> changedPartIds;

  LayoutFencedPublicationRequest validated() {
    lease.validated();
    expectedAsset.validate();
    publishedAsset.validate();
    if (documentId.trim().isEmpty ||
        expectedRevision < 0 ||
        sourceRevision < 0 ||
        idempotencyKey.trim().isEmpty ||
        contentDigest.trim().isEmpty) {
      throw ArgumentError('Invalid fenced publication request.');
    }
    if (lease.asset.assetId != expectedAsset.assetId ||
        lease.asset.version != expectedAsset.version ||
        publishedAsset.assetId != expectedAsset.assetId ||
        publishedAsset.version != expectedAsset.version + 1) {
      throw ArgumentError(
        'Lease, expected asset and next published version must share one asset lineage.',
      );
    }
    if (changedPartIds.any((id) => id.trim().isEmpty) ||
        changedPartIds.toSet().length != changedPartIds.length) {
      throw ArgumentError('Changed part IDs must be nonblank and unique.');
    }
    return this;
  }
}

/// Result of a fenced publication transaction.
///
/// Successful and idempotent outcomes identify the committed immutable
/// version. Revision conflicts may include the current authoritative version.
final class LayoutFencedPublicationResult {
  const LayoutFencedPublicationResult({
    required this.status,
    this.publishedAsset,
    this.currentAsset,
    this.currentRevision,
  });

  final LayoutFencedPublicationStatus status;
  final LayoutMetadataAssetReference? publishedAsset;
  final LayoutMetadataAssetReference? currentAsset;
  final int? currentRevision;

  LayoutFencedPublicationResult validated() {
    publishedAsset?.validate();
    currentAsset?.validate();
    if (currentRevision != null && currentRevision! < 0) {
      throw ArgumentError.value(currentRevision, 'currentRevision');
    }
    final isSuccess =
        status == LayoutFencedPublicationStatus.published ||
        status == LayoutFencedPublicationStatus.alreadyPublished;
    if (isSuccess && publishedAsset == null) {
      throw ArgumentError('Successful publication must identify its committed asset.');
    }
    if (!isSuccess && publishedAsset != null) {
      throw ArgumentError('Rejected publication must not claim a committed asset.');
    }
    if (status == LayoutFencedPublicationStatus.revisionConflict &&
        (currentAsset == null || currentRevision == null)) {
      throw ArgumentError('Revision conflict must return the current asset and revision.');
    }
    if (status != LayoutFencedPublicationStatus.revisionConflict &&
        (currentAsset != null || currentRevision != null)) {
      throw ArgumentError('Only revision conflicts may return current state.');
    }
    return this;
  }
}

void _requireUtc(DateTime value, String name) {
  if (!value.isUtc) {
    throw ArgumentError('$name must be a UTC DateTime.');
  }
}
