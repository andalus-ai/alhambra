import 'package:alhambra_data/alhambra_data.dart';

/// Applies the Billing-owned schema to an already-open host database.
///
/// The host owns opening/closing the Database, encryption, backup and
/// recovery policy. This migrator never creates or closes a connection.
/// Migrations use the supplied transaction boundary and do not touch
/// SQLite's global user_version or another capability's schema marker.
final class BillingSqliteMigrator {
  const BillingSqliteMigrator();

  static const int schemaVersion = 4;

  Future<void> migrate(Database database) async {
    await database.transaction((tx) async {
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS billing_schema (
          singleton INTEGER PRIMARY KEY CHECK (singleton = 1),
          version INTEGER NOT NULL CHECK (version >= 0)
        )
      ''');

      final rows = await tx.query(
        'SELECT version FROM billing_schema WHERE singleton = 1',
      );
      if (rows.length > 1) {
        throw StateError('Billing schema marker is corrupt: multiple rows.');
      }
      final current = rows.isEmpty ? 0 : _readVersion(rows.single['version']);
      if (current > schemaVersion) {
        throw StateError(
          'Billing schema $current is newer than supported $schemaVersion.',
        );
      }
      var version = current;
      if (version == 0) {
        await _createVersionOne(tx);
        await tx.execute(
          'INSERT INTO billing_schema(singleton, version) VALUES (1, 1)',
        );
        version = 1;
      }
      if (version == 1) {
        await _migrateVersionTwo(tx);
        await tx.execute(
          'UPDATE billing_schema SET version = 2 WHERE singleton = 1',
        );
        version = 2;
      }
      if (version == 2) {
        await _migrateVersionThree(tx);
        await tx.execute(
          'UPDATE billing_schema SET version = 3 WHERE singleton = 1',
        );
        version = 3;
      }
      if (version == 3) {\n        await _migrateVersionFour(tx);\n        await tx.execute(\n          'UPDATE billing_schema SET version = 4 WHERE singleton = 1',\n        );\n        version = 4;\n      }\n      if (version != schemaVersion) {
        throw StateError('No Billing migration path from schema $version.');
      }
    });
  }

  int _readVersion(Object? value) {
    if (value is int && value >= 0) return value;
    throw FormatException('Invalid Billing schema version marker.', value);
  }

  Future<void> _migrateVersionTwo(DatabaseTransaction tx) async {
    // Older v1 records have no algorithm metadata. Mark them explicitly as
    // legacy-unknown so an idempotent retry fails closed rather than assuming
    // its fingerprint algorithm.
    await tx.execute('''
      ALTER TABLE billing_issue_idempotency
      ADD COLUMN fingerprint_algorithm TEXT NOT NULL
      DEFAULT 'legacy-unspecified'
    ''');
  }


  Future<void> _migrateVersionThree(DatabaseTransaction tx) async {
    await tx.execute('''
      CREATE TABLE billing_draft_revisions (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        draft_id TEXT NOT NULL,
        revision INTEGER NOT NULL CHECK (revision > 0),
        schema_version INTEGER NOT NULL CHECK (schema_version > 0),
        payload_json TEXT NOT NULL,
        actor_id TEXT NOT NULL CHECK (length(trim(actor_id)) > 0),
        created_at_micros INTEGER NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, draft_id, revision),
        FOREIGN KEY (tenant_id, legal_entity_id, draft_id)
          REFERENCES billing_drafts(tenant_id, legal_entity_id, draft_id)
          ON DELETE RESTRICT
      )
    ''');
    await tx.execute('''
      INSERT INTO billing_draft_revisions(
        tenant_id, legal_entity_id, draft_id, revision, schema_version,
        payload_json, actor_id, created_at_micros
      )
      SELECT tenant_id, legal_entity_id, draft_id, revision, schema_version,
        payload_json, 'system:migration-v3', created_at_micros
      FROM billing_drafts
    ''');
    await tx.execute('''
      CREATE TRIGGER billing_draft_revisions_no_update
      BEFORE UPDATE ON billing_draft_revisions
      BEGIN
        SELECT RAISE(ABORT, 'Billing draft revisions are immutable');
      END
    ''');
    await tx.execute('''
      CREATE TRIGGER billing_draft_revisions_no_delete
      BEFORE DELETE ON billing_draft_revisions
      BEGIN
        SELECT RAISE(ABORT, 'Billing draft revisions are immutable');
      END
    ''');
  }


  Future<void> _migrateVersionFour(DatabaseTransaction tx) async {
    await tx.execute('''
      CREATE TABLE billing_draft_approval_state (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        draft_id TEXT NOT NULL,
        draft_revision INTEGER NOT NULL CHECK (draft_revision > 0),
        status TEXT NOT NULL CHECK (
          status IN ('draft', 'submitted', 'approved', 'rejected', 'withdrawn')
        ),
        updated_at_micros INTEGER NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, draft_id),
        FOREIGN KEY (tenant_id, legal_entity_id, draft_id)
          REFERENCES billing_drafts(tenant_id, legal_entity_id, draft_id)
          ON DELETE RESTRICT
      )
    ''');
    await tx.execute('''
      INSERT INTO billing_draft_approval_state(
        tenant_id, legal_entity_id, draft_id, draft_revision, status,
        updated_at_micros
      )
      SELECT tenant_id, legal_entity_id, draft_id, revision, 'draft',
        updated_at_micros
      FROM billing_drafts
    ''');
    await tx.execute('''
      CREATE TABLE billing_draft_approval_events (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        event_id TEXT NOT NULL CHECK (length(trim(event_id)) > 0),
        draft_id TEXT NOT NULL,
        draft_revision INTEGER NOT NULL CHECK (draft_revision > 0),
        from_status TEXT NOT NULL CHECK (
          from_status IN ('draft', 'submitted', 'approved', 'rejected', 'withdrawn')
        ),
        to_status TEXT NOT NULL CHECK (
          to_status IN ('draft', 'submitted', 'approved', 'rejected', 'withdrawn')
        ),
        actor_id TEXT NOT NULL CHECK (length(trim(actor_id)) > 0),
        occurred_at_micros INTEGER NOT NULL,
        reason TEXT,
        PRIMARY KEY (tenant_id, legal_entity_id, event_id),
        FOREIGN KEY (tenant_id, legal_entity_id, draft_id)
          REFERENCES billing_drafts(tenant_id, legal_entity_id, draft_id)
          ON DELETE RESTRICT
      )
    ''');
    await tx.execute('''
      CREATE INDEX billing_draft_approval_events_order
      ON billing_draft_approval_events(
        tenant_id, legal_entity_id, draft_id, occurred_at_micros, event_id
      )
    ''');
    await tx.execute('''
      CREATE TRIGGER billing_draft_approval_events_no_update
      BEFORE UPDATE ON billing_draft_approval_events
      BEGIN
        SELECT RAISE(ABORT, 'Billing draft approval events are immutable');
      END
    ''');
    await tx.execute('''
      CREATE TRIGGER billing_draft_approval_events_no_delete
      BEFORE DELETE ON billing_draft_approval_events
      BEGIN
        SELECT RAISE(ABORT, 'Billing draft approval events are immutable');
      END
    ''');
  }

  Future<void> _createVersionOne(DatabaseTransaction tx) async {
    await tx.execute('''
      CREATE TABLE billing_drafts (
        tenant_id TEXT NOT NULL CHECK (length(trim(tenant_id)) > 0),
        legal_entity_id TEXT NOT NULL CHECK (length(trim(legal_entity_id)) > 0),
        draft_id TEXT NOT NULL CHECK (length(trim(draft_id)) > 0),
        schema_version INTEGER NOT NULL CHECK (schema_version > 0),
        payload_json TEXT NOT NULL,
        revision INTEGER NOT NULL CHECK (revision > 0),
        created_at_micros INTEGER NOT NULL,
        updated_at_micros INTEGER NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, draft_id)
      )
    ''');

    await tx.execute('''
      CREATE TABLE billing_invoices (
        tenant_id TEXT NOT NULL CHECK (length(trim(tenant_id)) > 0),
        legal_entity_id TEXT NOT NULL CHECK (length(trim(legal_entity_id)) > 0),
        invoice_id TEXT NOT NULL CHECK (length(trim(invoice_id)) > 0),
        lifecycle_code TEXT NOT NULL,
        numbering_series_id TEXT,
        numbering_period TEXT,
        issued_number TEXT,
        issued_at_micros INTEGER,
        created_at_micros INTEGER NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, invoice_id),
        CHECK (
          (issued_number IS NULL AND numbering_series_id IS NULL
            AND numbering_period IS NULL AND issued_at_micros IS NULL)
          OR
          (issued_number IS NOT NULL AND numbering_series_id IS NOT NULL
            AND numbering_period IS NOT NULL AND issued_at_micros IS NOT NULL)
        )
      )
    ''');

    await tx.execute('''
      CREATE UNIQUE INDEX billing_invoice_issued_number_unique
      ON billing_invoices(
        tenant_id, legal_entity_id, numbering_series_id,
        numbering_period, issued_number
      )
      WHERE issued_number IS NOT NULL
    ''');

    await tx.execute('''
      CREATE TABLE billing_invoice_snapshots (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        invoice_id TEXT NOT NULL,
        snapshot_version INTEGER NOT NULL CHECK (snapshot_version > 0),
        payload_schema_version INTEGER NOT NULL CHECK (payload_schema_version > 0),
        snapshot_json TEXT NOT NULL,
        content_fingerprint TEXT NOT NULL CHECK (length(content_fingerprint) > 0),
        created_at_micros INTEGER NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, invoice_id, snapshot_version),
        FOREIGN KEY (tenant_id, legal_entity_id, invoice_id)
          REFERENCES billing_invoices(tenant_id, legal_entity_id, invoice_id)
          ON DELETE RESTRICT
      )
    ''');
    await tx.execute('''
      CREATE TRIGGER billing_invoice_snapshots_no_update
      BEFORE UPDATE ON billing_invoice_snapshots
      BEGIN
        SELECT RAISE(ABORT, 'Billing invoice snapshots are immutable');
      END
    ''');
    await tx.execute('''
      CREATE TRIGGER billing_invoice_snapshots_no_delete
      BEFORE DELETE ON billing_invoice_snapshots
      BEGIN
        SELECT RAISE(ABORT, 'Billing invoice snapshots are immutable');
      END
    ''');

    await tx.execute('''
      CREATE TABLE billing_numbering_counters (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        series_id TEXT NOT NULL,
        period_key TEXT NOT NULL,
        next_value INTEGER NOT NULL CHECK (next_value > 0),
        revision INTEGER NOT NULL CHECK (revision > 0),
        PRIMARY KEY (tenant_id, legal_entity_id, series_id, period_key)
      )
    ''');

    await tx.execute('''
      CREATE TABLE billing_issue_idempotency (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        source_system TEXT NOT NULL,
        source_type TEXT NOT NULL,
        source_id TEXT NOT NULL,
        request_version INTEGER NOT NULL CHECK (request_version > 0),
        content_fingerprint TEXT NOT NULL CHECK (length(content_fingerprint) > 0),
        invoice_id TEXT NOT NULL,
        recorded_at_micros INTEGER NOT NULL,
        PRIMARY KEY (
          tenant_id, legal_entity_id, source_system, source_type,
          source_id, request_version
        ),
        UNIQUE (tenant_id, legal_entity_id, invoice_id),
        FOREIGN KEY (tenant_id, legal_entity_id, invoice_id)
          REFERENCES billing_invoices(tenant_id, legal_entity_id, invoice_id)
          ON DELETE RESTRICT
      )
    ''');

    await tx.execute('''
      CREATE TABLE billing_audit (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        audit_id TEXT NOT NULL,
        invoice_id TEXT NOT NULL,
        actor_id TEXT NOT NULL CHECK (length(trim(actor_id)) > 0),
        action_code TEXT NOT NULL,
        occurred_at_micros INTEGER NOT NULL,
        details_json TEXT NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, audit_id),
        FOREIGN KEY (tenant_id, legal_entity_id, invoice_id)
          REFERENCES billing_invoices(tenant_id, legal_entity_id, invoice_id)
          ON DELETE RESTRICT
      )
    ''');

    await tx.execute('''
      CREATE TRIGGER billing_audit_no_update
      BEFORE UPDATE ON billing_audit
      BEGIN
        SELECT RAISE(ABORT, 'Billing audit records are append-only');
      END
    ''');
    await tx.execute('''
      CREATE TRIGGER billing_audit_no_delete
      BEFORE DELETE ON billing_audit
      BEGIN
        SELECT RAISE(ABORT, 'Billing audit records are append-only');
      END
    ''');

    await tx.execute('''
      CREATE TABLE billing_outbox (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        event_id TEXT NOT NULL,
        aggregate_id TEXT NOT NULL,
        event_type TEXT NOT NULL,
        event_version INTEGER NOT NULL CHECK (event_version > 0),
        occurred_at_micros INTEGER NOT NULL,
        payload_json TEXT NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, event_id),
        FOREIGN KEY (tenant_id, legal_entity_id, aggregate_id)
          REFERENCES billing_invoices(tenant_id, legal_entity_id, invoice_id)
          ON DELETE RESTRICT
      )
    ''');

    await tx.execute('''
      CREATE INDEX billing_invoice_scope_status_date
      ON billing_invoices(
        tenant_id, legal_entity_id, lifecycle_code, issued_at_micros
      )
    ''');
    await tx.execute('''
      CREATE INDEX billing_outbox_scope_order
      ON billing_outbox(
        tenant_id, legal_entity_id, occurred_at_micros, event_id
      )
    ''');
  }
}
