import 'package:alhambra_data/alhambra_data.dart';
import 'package:ky_billing_application/ky_billing_application.dart';

/// Read-only SQLite adapter for approval detail/history and pending inboxes.
/// Every query is tenant + legal-entity scoped; inbox rows contain no draft
/// payload or monetary/customer data.
final class BillingSqliteDraftApprovalReader
    implements BillingDraftApprovalReadStore {
  const BillingSqliteDraftApprovalReader({required Database database})
    : _database = database;

  final Database _database;

  @override
  Future<BillingDraftApprovalView> readApproval({
    required BillingScope scope,
    required String draftId,
  }) async {
    final states = await _database.query(
      '''
      SELECT draft_revision, status, updated_at_micros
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
    if (states.length != 1) {
      throw const BillingDraftApprovalConflict('approval_state_not_found');
    }
    final state = states.single;
    final rows = await _database.query(
      '''
      SELECT event_id, draft_id, draft_revision, from_status, to_status,
             actor_id, occurred_at_micros, reason
      FROM billing_draft_approval_events
      WHERE tenant_id = :tenant AND legal_entity_id = :entity
        AND draft_id = :draftId
      ORDER BY occurred_at_micros ASC, event_id ASC
      ''',
      parameters: {
        'tenant': scope.tenantId,
        'entity': scope.legalEntityId,
        'draftId': draftId,
      },
    );
    return BillingDraftApprovalView(
      draftId: draftId,
      draftRevision: _positiveInt(state['draft_revision'], 'draft_revision'),
      status: _parseStatus(state['status']),
      updatedAt: _date(state['updated_at_micros'], 'updated_at_micros'),
      events: rows.map(_event).toList(growable: false),
    );
  }

  @override
  Future<BillingPendingApprovalPage> listPending({
    required BillingScope scope,
    required BillingPendingApprovalQuery query,
  }) async {
    final cursor = query.cursor;
    final parameters = <String, Object?>{
      'tenant': scope.tenantId,
      'entity': scope.legalEntityId,
      'limit': query.limit + 1,
    };
    var cursorClause = '';
    if (cursor != null) {
      cursorClause = '''
        AND (
          s.updated_at_micros < :cursorAt
          OR (s.updated_at_micros = :cursorAt AND s.draft_id > :cursorDraft)
        )
      ''';
      parameters['cursorAt'] = cursor.submittedAt.toUtc().microsecondsSinceEpoch;
      parameters['cursorDraft'] = cursor.draftId;
    }
    final rows = await _database.query(
      '''
      SELECT s.draft_id, s.draft_revision, s.updated_at_micros
      FROM billing_draft_approval_state s
      INNER JOIN billing_drafts d
        ON d.tenant_id = s.tenant_id
        AND d.legal_entity_id = s.legal_entity_id
        AND d.draft_id = s.draft_id
        AND d.revision = s.draft_revision
      WHERE s.tenant_id = :tenant AND s.legal_entity_id = :entity
        AND s.status = 'submitted'
        $cursorClause
      ORDER BY s.updated_at_micros DESC, s.draft_id ASC
      LIMIT :limit
      ''',
      parameters: parameters,
    );
    final hasMore = rows.length > query.limit;
    final selected = hasMore ? rows.take(query.limit).toList() : rows;
    final items = selected.map((row) => BillingPendingDraftApproval(
      draftId: row['draft_id'] as String,
      draftRevision: _positiveInt(row['draft_revision'], 'draft_revision'),
      submittedAt: _date(row['updated_at_micros'], 'updated_at_micros'),
    )).toList(growable: false);
    final nextCursor = hasMore && items.isNotEmpty
        ? BillingPendingApprovalCursor(
            submittedAt: items.last.submittedAt,
            draftId: items.last.draftId,
          )
        : null;
    return BillingPendingApprovalPage(items: items, nextCursor: nextCursor);
  }

  BillingDraftApprovalEvent _event(Map<String, Object?> row) =>
      BillingDraftApprovalEvent(
        eventId: row['event_id'] as String,
        draftId: row['draft_id'] as String,
        draftRevision: _positiveInt(row['draft_revision'], 'draft_revision'),
        fromStatus: _parseStatus(row['from_status']),
        toStatus: _parseStatus(row['to_status']),
        actorId: row['actor_id'] as String,
        occurredAt: _date(row['occurred_at_micros'], 'occurred_at_micros'),
        reason: row['reason'] as String?,
      );
}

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

DateTime _date(Object? value, String field) {
  if (value is int) {
    return DateTime.fromMicrosecondsSinceEpoch(value, isUtc: true);
  }
  throw FormatException('Expected integer $field.', value);
}
