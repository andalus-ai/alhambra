import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:ky_money/ky_money.dart';

/// Applies Finance Cash-owned tables to a host-opened database.
///
/// The host owns the connection, encryption, backup, recovery and lifecycle.
/// This migrator uses only the Cash schema marker; it never changes
/// SQLite's global user_version or another capability's schema.
final class CashSqliteMigrator {
  const CashSqliteMigrator();

  static const int schemaVersion = 2;

  Future<void> migrate(Database database) async {
    await database.transaction((tx) async {
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS finance_cash_schema (
          singleton INTEGER PRIMARY KEY CHECK (singleton = 1),
          version INTEGER NOT NULL CHECK (version >= 0)
        )
      ''');
      final rows = await tx.query(
        'SELECT version FROM finance_cash_schema WHERE singleton = 1',
      );
      if (rows.length > 1) {
        throw StateError('Finance Cash schema marker is corrupt.');
      }
      final current = rows.isEmpty ? 0 : _readVersion(rows.single['version']);
      if (current > schemaVersion) {
        throw StateError(
          'Finance Cash schema $current is newer than supported $schemaVersion.',
        );
      }
      var version = current;
      if (version == 0) {
        await _createV1(tx);
        if (rows.isEmpty) {
          await tx.execute(
            'INSERT INTO finance_cash_schema(singleton, version) VALUES (1, 1)',
          );
        } else {
          await tx.execute(
            'UPDATE finance_cash_schema SET version = 1 WHERE singleton = 1 AND version = 0',
          );
        }
        version = 1;
      }
      if (version == 1) {
        await _migrateV2(tx);
        await tx.execute(
          'UPDATE finance_cash_schema SET version = 2 WHERE singleton = 1 AND version = 1',
        );
        version = 2;
      }
      if (version != schemaVersion) {
        throw StateError('No Finance Cash migration path from $version.');
      }
    });
  }


  Future<void> _migrateV2(DatabaseTransaction tx) async {
    await tx.execute('''
      CREATE TABLE finance_cash_count_reviews (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        count_id TEXT NOT NULL,
        revision INTEGER NOT NULL CHECK (revision > 0),
        status_code TEXT NOT NULL CHECK (status_code IN (
          'pending', 'approvedForAdjustment', 'rejected'
        )),
        actor_id TEXT NOT NULL,
        reason TEXT NOT NULL,
        occurred_at_micros INTEGER NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, count_id, revision),
        FOREIGN KEY (tenant_id, legal_entity_id, count_id)
          REFERENCES finance_cash_counts(tenant_id, legal_entity_id, count_id)
          ON DELETE RESTRICT
      )
    ''');
    await tx.execute('''
      CREATE TRIGGER finance_cash_count_reviews_no_update
      BEFORE UPDATE ON finance_cash_count_reviews
      BEGIN
        SELECT RAISE(ABORT, 'finance_cash_count_reviews is append-only');
      END
    ''');
    await tx.execute('''
      CREATE TRIGGER finance_cash_count_reviews_no_delete
      BEFORE DELETE ON finance_cash_count_reviews
      BEGIN
        SELECT RAISE(ABORT, 'finance_cash_count_reviews is append-only');
      END
    ''');

    // Backfill pending review events for non-zero counts recorded under schema v1.
    final existingCounts = await tx.query('SELECT * FROM finance_cash_counts');
    for (final row in existingCounts) {
      final currency = CurrencyCode(row['currency_code'] as String);
      final expected = Money(
        currency: currency,
        coefficient: BigInt.parse(row['expected_coefficient'] as String),
        scale: row['expected_scale'] as int,
      );
      final counted = Money(
        currency: currency,
        coefficient: BigInt.parse(row['counted_coefficient'] as String),
        scale: row['counted_scale'] as int,
      );
      if (counted.subtract(expected).coefficient == BigInt.zero) continue;
      final tenant = row['tenant_id'] as String;
      final entity = row['legal_entity_id'] as String;
      final countId = row['count_id'] as String;
      final actor = row['counted_by'] as String;
      final at = row['counted_at_micros'] as int;
      const reason = 'Awaiting independent variance review (schema migration).';
      await tx.execute(
        '''INSERT INTO finance_cash_count_reviews(
          tenant_id, legal_entity_id, count_id, revision, status_code,
          actor_id, reason, occurred_at_micros
        ) VALUES (:tenant, :entity, :countId, 1, 'pending', :actor, :reason, :at)''',
        parameters: {
          'tenant': tenant,
          'entity': entity,
          'countId': countId,
          'actor': actor,
          'reason': reason,
          'at': at,
        },
      );
      final eventId = 'cash-count-review:$countId:1';
      final payload = jsonEncode({'countId': countId, 'variance': counted.subtract(expected).toJson()});
      await tx.execute(
        '''INSERT INTO finance_cash_audit(
          tenant_id, legal_entity_id, audit_id, aggregate_id, action_code,
          actor_id, occurred_at_micros, details_json
        ) VALUES (:tenant, :entity, :audit, :aggregate, :action, :actor, :at, :details)''',
        parameters: {
          'tenant': tenant, 'entity': entity, 'audit': eventId,
          'aggregate': countId, 'action': 'finance.cash.count.variance.review_requested',
          'actor': actor, 'at': at, 'details': payload,
        },
      );
      await tx.execute(
        '''INSERT INTO finance_cash_outbox(
          tenant_id, legal_entity_id, event_id, aggregate_id, event_type,
          event_version, occurred_at_micros, payload_json
        ) VALUES (:tenant, :entity, :event, :aggregate, :type, 1, :at, :payload)''',
        parameters: {
          'tenant': tenant, 'entity': entity, 'event': eventId,
          'aggregate': countId, 'type': 'finance.cash.count.variance.review_requested',
          'at': at, 'payload': jsonEncode({'eventSchemaVersion': 1, 'countId': countId}),
        },
      );
    }
  }

  int _readVersion(Object? value) {
    if (value is int && value >= 0) return value;
    throw FormatException('Invalid Finance Cash schema version.', value);
  }

  Future<void> _createV1(DatabaseTransaction tx) async {
    await tx.execute('''
      CREATE TABLE finance_cash_accounts (
        tenant_id TEXT NOT NULL CHECK (length(trim(tenant_id)) > 0),
        legal_entity_id TEXT NOT NULL CHECK (length(trim(legal_entity_id)) > 0),
        account_id TEXT NOT NULL,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        currency_code TEXT NOT NULL CHECK (length(currency_code) = 3),
        kind_code TEXT NOT NULL CHECK (kind_code IN (
          'physicalDrawer', 'pettyCashFund', 'bankAccount', 'cashClearing'
        )),
        status_code TEXT NOT NULL CHECK (status_code IN ('active', 'suspended', 'closed')),
        created_at_micros INTEGER NOT NULL,
        closed_at_micros INTEGER,
        revision INTEGER NOT NULL CHECK (revision > 0),
        PRIMARY KEY (tenant_id, legal_entity_id, account_id),
        UNIQUE (tenant_id, legal_entity_id, code),
        CHECK (
          (status_code = 'closed' AND closed_at_micros IS NOT NULL)
          OR (status_code <> 'closed' AND closed_at_micros IS NULL)
        )
      )
    ''');
    await tx.execute('''
      CREATE TABLE finance_cash_movements (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        movement_id TEXT NOT NULL,
        idempotency_key TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        source_system TEXT NOT NULL,
        source_type TEXT NOT NULL,
        source_id TEXT NOT NULL,
        source_version INTEGER NOT NULL CHECK (source_version > 0),
        kind_code TEXT NOT NULL,
        currency_code TEXT NOT NULL,
        amount_coefficient TEXT NOT NULL,
        amount_scale INTEGER NOT NULL CHECK (amount_scale >= 0),
        occurred_at_micros INTEGER NOT NULL,
        recorded_at_micros INTEGER NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, movement_id),
        UNIQUE (tenant_id, legal_entity_id, idempotency_key),
        UNIQUE (
          tenant_id, legal_entity_id, source_system, source_type,
          source_id, source_version
        )
      )
    ''');
    await tx.execute('''
      CREATE TABLE finance_cash_entries (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        movement_id TEXT NOT NULL,
        account_id TEXT NOT NULL,
        signed_coefficient TEXT NOT NULL,
        amount_scale INTEGER NOT NULL CHECK (amount_scale >= 0),
        currency_code TEXT NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, movement_id, account_id),
        FOREIGN KEY (tenant_id, legal_entity_id, movement_id)
          REFERENCES finance_cash_movements(tenant_id, legal_entity_id, movement_id)
          ON DELETE RESTRICT,
        FOREIGN KEY (tenant_id, legal_entity_id, account_id)
          REFERENCES finance_cash_accounts(tenant_id, legal_entity_id, account_id)
          ON DELETE RESTRICT
      )
    ''');
    await tx.execute('''
      CREATE TABLE finance_cash_counts (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        count_id TEXT NOT NULL,
        account_id TEXT NOT NULL,
        expected_coefficient TEXT NOT NULL,
        expected_scale INTEGER NOT NULL,
        counted_coefficient TEXT NOT NULL,
        counted_scale INTEGER NOT NULL,
        currency_code TEXT NOT NULL,
        account_revision INTEGER NOT NULL,
        counted_by TEXT NOT NULL,
        counted_at_micros INTEGER NOT NULL,
        reason TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, count_id),
        FOREIGN KEY (tenant_id, legal_entity_id, account_id)
          REFERENCES finance_cash_accounts(tenant_id, legal_entity_id, account_id)
          ON DELETE RESTRICT
      )
    ''');
    await tx.execute('''
      CREATE TABLE finance_cash_idempotency (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        idempotency_key TEXT NOT NULL,
        movement_id TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        recorded_at_micros INTEGER NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, idempotency_key),
        FOREIGN KEY (tenant_id, legal_entity_id, movement_id)
          REFERENCES finance_cash_movements(tenant_id, legal_entity_id, movement_id)
          ON DELETE RESTRICT
      )
    ''');
    await tx.execute('''
      CREATE TABLE finance_cash_audit (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        audit_id TEXT NOT NULL,
        aggregate_id TEXT NOT NULL,
        action_code TEXT NOT NULL,
        actor_id TEXT NOT NULL,
        occurred_at_micros INTEGER NOT NULL,
        details_json TEXT NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, audit_id)
      )
    ''');
    await tx.execute('''
      CREATE TABLE finance_cash_outbox (
        tenant_id TEXT NOT NULL,
        legal_entity_id TEXT NOT NULL,
        event_id TEXT NOT NULL,
        aggregate_id TEXT NOT NULL,
        event_type TEXT NOT NULL,
        event_version INTEGER NOT NULL CHECK (event_version > 0),
        occurred_at_micros INTEGER NOT NULL,
        payload_json TEXT NOT NULL,
        PRIMARY KEY (tenant_id, legal_entity_id, event_id)
      )
    ''');
    for (final table in [
      'finance_cash_movements',
      'finance_cash_entries',
      'finance_cash_counts',
      'finance_cash_idempotency',
      'finance_cash_audit',
      'finance_cash_outbox',
    ]) {
      await tx.execute('''
        CREATE TRIGGER ${table}_no_update
        BEFORE UPDATE ON $table
        BEGIN
          SELECT RAISE(ABORT, '$table is append-only');
        END
      ''');
      await tx.execute('''
        CREATE TRIGGER ${table}_no_delete
        BEFORE DELETE ON $table
        BEGIN
          SELECT RAISE(ABORT, '$table is append-only');
        END
      ''');
    }
    await tx.execute('''
      CREATE INDEX finance_cash_entries_account
      ON finance_cash_entries(tenant_id, legal_entity_id, account_id)
    ''');
    await tx.execute('''
      CREATE INDEX finance_cash_outbox_order
      ON finance_cash_outbox(tenant_id, legal_entity_id, occurred_at_micros, event_id)
    ''');
  }
}
