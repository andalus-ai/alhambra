import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:ky_billing_application/ky_billing_application.dart';
import 'package:ky_billing_domain/ky_billing_domain.dart';

/// SQLite draft store over the host's already-open Alhambra Database.
///
/// Creation is atomic and scoped by tenant + legal entity + caller-allocated
/// draft ID. Identical retries replay the stored draft; a reused ID with
/// different source evidence or terms conflicts. Revision writes preserve an
/// append-only history and use optimistic concurrency. The adapter does not
/// open or close the host database.
final class BillingSqliteInvoiceDraftStore
    implements
        BillingInvoiceDraftStore,
        BillingInvoiceDraftReader,
        BillingInvoiceDraftRevisionStore {
  const BillingSqliteInvoiceDraftStore({required Database database})
    : _database = database;

  final Database _database;

  @override
  Future<BillingInvoiceDraftStoreResult> createOrReplay({
    required BillingScope scope,
    required BillingInvoiceDraftSnapshot snapshot,
    required DateTime createdAt,
  }) {
    if (snapshot.tenantId != scope.tenantId ||
        snapshot.legalEntityId != scope.legalEntityId) {
      throw const BillingInvoiceDraftConflict('draft_scope_mismatch');
    }
    return _database.transaction((tx) async {
      final existing = await tx.query(
        '''
        SELECT schema_version, payload_json, revision
        FROM billing_drafts
        WHERE tenant_id = :tenant
          AND legal_entity_id = :entity
          AND draft_id = :draftId
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'draftId': snapshot.draftId,
        },
      );
      if (existing.length > 1) {
        throw StateError('Billing draft identity is not unique.');
      }
      if (existing.isNotEmpty) {
        final row = existing.single;
        if (_readPositiveInt(row['schema_version'], 'schema_version') !=
            BillingInvoiceDraftSnapshot.schemaVersion) {
          throw const BillingInvoiceDraftConflict('draft_schema_version_mismatch');
        }
        final stored = _decodeSnapshot(row['payload_json']);
        final revision = _readPositiveInt(row['revision'], 'revision');
        if (jsonEncode(stored.toJson()) != jsonEncode(snapshot.toJson())) {
          throw const BillingInvoiceDraftConflict('draft_content_mismatch');
        }
        return BillingInvoiceDraftStoreResult(
          snapshot: stored,
          revision: revision,
          replayed: true,
        );
      }

      final timestamp = createdAt.toUtc().microsecondsSinceEpoch;
      await tx.execute(
        '''
        INSERT INTO billing_drafts(
          tenant_id, legal_entity_id, draft_id, schema_version,
          payload_json, revision, created_at_micros, updated_at_micros
        ) VALUES (
          :tenant, :entity, :draftId, :schemaVersion,
          :payload, 1, :createdAt, :updatedAt
        )
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'draftId': snapshot.draftId,
          'schemaVersion': BillingInvoiceDraftSnapshot.schemaVersion,
          'payload': jsonEncode(snapshot.toJson()),
          'createdAt': timestamp,
          'updatedAt': timestamp,
        },
      );
      await tx.execute(
        '''
        INSERT INTO billing_draft_revisions(
          tenant_id, legal_entity_id, draft_id, revision, schema_version,
          payload_json, actor_id, created_at_micros
        ) VALUES (
          :tenant, :entity, :draftId, 1, :schemaVersion,
          :payload, :actor, :createdAt
        )
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'draftId': snapshot.draftId,
          'schemaVersion': BillingInvoiceDraftSnapshot.schemaVersion,
          'payload': jsonEncode(snapshot.toJson()),
          'actor': scope.actorId,
          'createdAt': timestamp,
        },
      );
      await tx.execute(
        '''
        INSERT INTO billing_draft_approval_state(
          tenant_id, legal_entity_id, draft_id, draft_revision, status,
          updated_at_micros
        ) VALUES (:tenant, :entity, :draftId, 1, 'draft', :updatedAt)
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'draftId': snapshot.draftId,
          'updatedAt': timestamp,
        },
      );
      return BillingInvoiceDraftStoreResult(
        snapshot: snapshot,
        revision: 1,
        replayed: false,
      );
    });
  }


  @override
  Future<BillingInvoiceDraftStoreResult> readCurrent({
    required BillingScope scope,
    required String draftId,
  }) async {
    final rows = await _database.query(
      '''
      SELECT schema_version, payload_json, revision
      FROM billing_drafts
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
      throw const BillingInvoiceDraftConflict('draft_not_found');
    }
    final row = rows.single;
    if (_readPositiveInt(row['schema_version'], 'schema_version') !=
        BillingInvoiceDraftSnapshot.schemaVersion) {
      throw const BillingInvoiceDraftConflict('draft_schema_version_mismatch');
    }
    return BillingInvoiceDraftStoreResult(
      snapshot: _decodeSnapshot(row['payload_json']),
      revision: _readPositiveInt(row['revision'], 'revision'),
      replayed: false,
    );
  }

  @override
  Future<BillingInvoiceDraftStoreResult> revise({
    required BillingScope scope,
    required String draftId,
    required int expectedRevision,
    required BillingInvoiceDraftSnapshot replacement,
    required DateTime revisedAt,
  }) {
    if (replacement.draftId != draftId ||
        replacement.tenantId != scope.tenantId ||
        replacement.legalEntityId != scope.legalEntityId) {
      throw const BillingInvoiceDraftConflict('draft_scope_mismatch');
    }
    return _database.transaction((tx) async {
      final rows = await tx.query(
        '''
        SELECT schema_version, payload_json, revision
        FROM billing_drafts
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
        throw const BillingInvoiceDraftConflict('draft_not_found');
      }
      final row = rows.single;
      final currentRevision = _readPositiveInt(row['revision'], 'revision');
      if (currentRevision != expectedRevision) {
        throw BillingInvoiceDraftRevisionConflict(
          expected: expectedRevision,
          actual: currentRevision,
        );
      }
      final current = _decodeSnapshot(row['payload_json']);
      if (jsonEncode(current.source.toJson()) !=
          jsonEncode(replacement.source.toJson())) {
        throw const BillingInvoiceDraftConflict('source_evidence_immutable');
      }
      final nextRevision = currentRevision + 1;
      final timestamp = revisedAt.toUtc().microsecondsSinceEpoch;
      await tx.execute(
        '''
        INSERT INTO billing_draft_revisions(
          tenant_id, legal_entity_id, draft_id, revision, schema_version,
          payload_json, actor_id, created_at_micros
        ) VALUES (
          :tenant, :entity, :draftId, :revision, :schemaVersion,
          :payload, :actor, :createdAt
        )
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'draftId': draftId,
          'revision': nextRevision,
          'schemaVersion': BillingInvoiceDraftSnapshot.schemaVersion,
          'payload': jsonEncode(replacement.toJson()),
          'actor': scope.actorId,
          'createdAt': timestamp,
        },
      );
      await tx.execute(
        '''
        UPDATE billing_drafts
        SET payload_json = :payload, revision = :nextRevision,
            updated_at_micros = :updatedAt
        WHERE tenant_id = :tenant AND legal_entity_id = :entity
          AND draft_id = :draftId AND revision = :expectedRevision
        ''',
        parameters: {
          'payload': jsonEncode(replacement.toJson()),
          'nextRevision': nextRevision,
          'updatedAt': timestamp,
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'draftId': draftId,
          'expectedRevision': expectedRevision,
        },
      );
      final updatedHead = await tx.query(
        '''
        SELECT revision FROM billing_drafts
        WHERE tenant_id = :tenant AND legal_entity_id = :entity
          AND draft_id = :draftId
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'draftId': draftId,
        },
      );
      if (updatedHead.length != 1 ||
          _readPositiveInt(updatedHead.single['revision'], 'revision') !=
              nextRevision) {
        throw BillingInvoiceDraftRevisionConflict(
          expected: expectedRevision,
          actual: updatedHead.isEmpty
              ? 0
              : _readPositiveInt(updatedHead.single['revision'], 'revision'),
        );
      }
      await tx.execute(
        '''
        UPDATE billing_draft_approval_state
        SET draft_revision = :nextRevision, status = 'draft',
            updated_at_micros = :updatedAt
        WHERE tenant_id = :tenant AND legal_entity_id = :entity
          AND draft_id = :draftId AND draft_revision = :expectedRevision
        ''',
        parameters: {
          'nextRevision': nextRevision,
          'updatedAt': timestamp,
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'draftId': draftId,
          'expectedRevision': expectedRevision,
        },
      );
      final approvalHead = await tx.query(
        '''
        SELECT draft_revision, status FROM billing_draft_approval_state
        WHERE tenant_id = :tenant AND legal_entity_id = :entity
          AND draft_id = :draftId
        ''',
        parameters: {
          'tenant': scope.tenantId,
          'entity': scope.legalEntityId,
          'draftId': draftId,
        },
      );
      if (approvalHead.length != 1 ||
          approvalHead.single['draft_revision'] != nextRevision ||
          approvalHead.single['status'] != 'draft') {
        throw StateError('Billing approval state did not advance with draft revision.');
      }
      return BillingInvoiceDraftStoreResult(
        snapshot: replacement,
        revision: nextRevision,
        replayed: false,
      );
    });
  }

  BillingInvoiceDraftSnapshot _decodeSnapshot(Object? value) {
    if (value is! String) {
      throw const FormatException('Stored Billing draft payload is not text.');
    }
    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      throw const FormatException('Stored Billing draft payload is not an object.');
    }
    return BillingInvoiceDraftSnapshot.fromJson(
      Map<String, Object?>.from(decoded),
    );
  }
}

int _readPositiveInt(Object? value, String field) {
  if (value is int && value > 0) return value;
  throw FormatException('Expected positive integer $field.', value);
}
