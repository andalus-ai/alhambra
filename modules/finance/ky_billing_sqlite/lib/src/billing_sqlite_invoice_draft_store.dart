import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:ky_billing_application/ky_billing_application.dart';
import 'package:ky_billing_domain/ky_billing_domain.dart';

/// SQLite draft store over the host's already-open Alhambra Database.
///
/// Creation is atomic and scoped by tenant + legal entity + caller-allocated
/// draft ID. Identical retries replay the stored draft; a reused ID with
/// different source evidence or terms conflicts. This adapter does not open or
/// close the host database and does not implement draft editing.
final class BillingSqliteInvoiceDraftStore implements BillingInvoiceDraftStore {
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
      return BillingInvoiceDraftStoreResult(
        snapshot: snapshot,
        revision: 1,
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
