import 'package:alhambra_data/alhambra_data.dart';
import 'package:ky_billing_application/ky_billing_application.dart';

/// Durable SQLite approval state and append-only decision history.
///
/// The host supplies an already-open database. Each transition, event append
/// and current-state update share one transaction.
final class BillingSqliteDraftApprovalStore
    implements BillingDraftApprovalStore {
  const BillingSqliteDraftApprovalStore({required Database database})
    : _database = database;

  final Database _database;

  @override
  Future<BillingDraftApprovalReceipt> transition({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
    required String actorId,
    required DateTime occurredAt,
  }) {
    if (actorId != scope.actorId) {
      throw const BillingDraftApprovalConflict('actor_scope_mismatch');
    }
    return _database.transaction((tx) async {
    final existingEvent = await tx.query(
      '''
      SELECT draft_id, draft_revision, from_status, to_status, actor_id,
             occurred_at_micros, reason
      FROM billing_draft_approval_events
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND event_id = :eventId
      ''',
      parameters: {
        'tenant': scope.tenantId,
        'entity': scope.legalEntityId,
        'eventId': request.eventId,
      },
    );
    if (existingEvent.isNotEmpty) {
      final eventRow = existingEvent.single;
      if (!_matchesEvent(eventRow, request, actorId, occurredAt)) {
        throw const BillingDraftApprovalConflict('event_id_reused');
      }
      final current = await _readState(tx, scope, request.draftId);
      if (current.draftRevision != request.draftRevision) {
        throw const BillingDraftApprovalConflict('draft_revision_changed');
      }
      return BillingDraftApprovalReceipt(
        status: current.status,
        draftRevision: current.draftRevision,
        replayed: true,
        events: await _readEvents(tx, scope, request.draftId),
      );
    }

    final draftRows = await tx.query(
      '''
      SELECT revision FROM billing_drafts
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND draft_id = :draftId
      ''',
      parameters: {
        'tenant': scope.tenantId,
        'entity': scope.legalEntityId,
        'draftId': request.draftId,
      },
    );
    if (draftRows.length != 1) {
      throw const BillingDraftApprovalConflict('draft_not_found');
    }
    final draftRevision = _positiveInt(draftRows.single['revision'], 'revision');
    if (draftRevision != request.draftRevision) {
      throw const BillingDraftApprovalConflict('draft_revision_changed');
    }

    final current = await _readState(tx, scope, request.draftId);
    if (current.status != request.expectedStatus) {
      throw const BillingDraftApprovalConflict('approval_status_changed');
    }
    if (!_allowed(current.status, request.targetStatus)) {
      throw const BillingDraftApprovalConflict('invalid_transition');
    }

    final timestamp = occurredAt.toUtc().microsecondsSinceEpoch;
    await tx.execute(
      '''
      INSERT INTO billing_draft_approval_events(
        tenant_id, legal_entity_id, event_id, draft_id, draft_revision,
        from_status, to_status, actor_id, occurred_at_micros, reason
      ) VALUES (
        :tenant, :entity, :eventId, :draftId, :draftRevision,
        :fromStatus, :toStatus, :actorId, :occurredAt, :reason
      )
      ''',
      parameters: {
        'tenant': scope.tenantId,
        'entity': scope.legalEntityId,
        'eventId': request.eventId,
        'draftId': request.draftId,
        'draftRevision': request.draftRevision,
        'fromStatus': _statusCode(request.expectedStatus),
        'toStatus': _statusCode(request.targetStatus),
        'actorId': actorId,
        'occurredAt': timestamp,
        'reason': request.reason,
      },
    );
    await tx.execute(
      '''
      UPDATE billing_draft_approval_state
      SET status = :nextStatus, updated_at_micros = :updatedAt
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND draft_id = :draftId AND draft_revision = :draftRevision
        AND status = :expectedStatus
      ''',
      parameters: {
        'nextStatus': _statusCode(request.targetStatus),
        'updatedAt': timestamp,
        'tenant': scope.tenantId,
        'entity': scope.legalEntityId,
        'draftId': request.draftId,
        'draftRevision': request.draftRevision,
        'expectedStatus': _statusCode(request.expectedStatus),
      },
    );
    final after = await _readState(tx, scope, request.draftId);
    if (after.draftRevision != request.draftRevision ||
        after.status != request.targetStatus) {
      throw const BillingDraftApprovalConflict('transition_compare_failed');
    }
    return BillingDraftApprovalReceipt(
      status: after.status,
      draftRevision: after.draftRevision,
      replayed: false,
      events: await _readEvents(tx, scope, request.draftId),
    );
    });
  }

  Future<_ApprovalState> _readState(
    DatabaseTransaction tx,
    BillingScope scope,
    String draftId,
  ) async {
    final rows = await tx.query(
      '''
      SELECT draft_revision, status
      FROM billing_draft_approval_state
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND draft_id = :draftId
      ''',
      parameters: {
        'tenant': scope.tenantId,
        'entity': scope.legalEntityId,
        'draftId': draftId,
      },
    );
    if (rows.length != 1) {
      throw const BillingDraftApprovalConflict('approval_state_not_found');
    }
    return _ApprovalState(
      _positiveInt(rows.single['draft_revision'], 'draft_revision'),
      _parseStatus(rows.single['status']),
    );
  }

  Future<List<BillingDraftApprovalEvent>> _readEvents(
    DatabaseTransaction tx,
    BillingScope scope,
    String draftId,
  ) async {
    final rows = await tx.query(
      '''
      SELECT event_id, draft_id, draft_revision, from_status, to_status,
             actor_id, occurred_at_micros, reason
      FROM billing_draft_approval_events
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND draft_id = :draftId
      ORDER BY occurred_at_micros, event_id
      ''',
      parameters: {
        'tenant': scope.tenantId,
        'entity': scope.legalEntityId,
        'draftId': draftId,
      },
    );
    return rows.map((row) => BillingDraftApprovalEvent(
      eventId: row['event_id'] as String,
      draftId: row['draft_id'] as String,
      draftRevision: _positiveInt(row['draft_revision'], 'draft_revision'),
      fromStatus: _parseStatus(row['from_status']),
      toStatus: _parseStatus(row['to_status']),
      actorId: row['actor_id'] as String,
      occurredAt: DateTime.fromMicrosecondsSinceEpoch(
        _integer(row['occurred_at_micros'], 'occurred_at_micros'),
        isUtc: true,
      ),
      reason: row['reason'] as String?,
    )).toList(growable: false);
  }

  bool _matchesEvent(
    Map<String, Object?> row,
    BillingDraftApprovalRequest request,
    String actorId,
    DateTime occurredAt,
  ) =>
      // The persisted timestamp is store-generated on the first attempt;
      // a retry may arrive with a later clock reading but the same intent.
      row['draft_id'] == request.draftId &&
      row['draft_revision'] == request.draftRevision &&
      row['from_status'] == _statusCode(request.expectedStatus) &&
      row['to_status'] == _statusCode(request.targetStatus) &&
      row['actor_id'] == actorId &&
      row['reason'] == request.reason;

  bool _allowed(BillingDraftApprovalStatus from, BillingDraftApprovalStatus to) =>
      switch ((from, to)) {
        (BillingDraftApprovalStatus.draft, BillingDraftApprovalStatus.submitted) => true,
        (BillingDraftApprovalStatus.submitted, BillingDraftApprovalStatus.approved) => true,
        (BillingDraftApprovalStatus.submitted, BillingDraftApprovalStatus.rejected) => true,
        (BillingDraftApprovalStatus.submitted, BillingDraftApprovalStatus.withdrawn) => true,
        _ => false,
      };
}

final class _ApprovalState {
  const _ApprovalState(this.draftRevision, this.status);
  final int draftRevision;
  final BillingDraftApprovalStatus status;
}

String _statusCode(BillingDraftApprovalStatus status) => status.name;

BillingDraftApprovalStatus _parseStatus(Object? value) {
  for (final status in BillingDraftApprovalStatus.values) {
    if (status.name == value) return status;
  }
  throw FormatException('Unknown Billing draft approval status.', value);
}

int _positiveInt(Object? value, String field) {
  if (value is int && value > 0) return value;
  throw FormatException('Expected positive integer $field.', value);
}

int _integer(Object? value, String field) {
  if (value is int) return value;
  throw FormatException('Expected integer $field.', value);
}
