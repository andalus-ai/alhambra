import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:ky_billing_sqlite/ky_billing_sqlite.dart';
import 'package:test/test.dart';

void main() {
  group('BillingSqliteMigrator', () {
    late Sqlite3Database database;

    setUp(() async {
      database = Sqlite3Database.memory();
      await database.open();
    });

    tearDown(() async {
      await database.close();
    });

    test('creates current schema and is idempotent', () async {
      const migrator = BillingSqliteMigrator();
      await migrator.migrate(database);
      await migrator.migrate(database);

      final marker = await database.query(
        'SELECT version FROM billing_schema WHERE singleton = 1',
      );
      expect(marker.single['version'], BillingSqliteMigrator.schemaVersion);

      final tables = await database.query(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name LIKE 'billing_%'",
      );
      expect(
        tables.map((row) => row['name']).toSet(),
        containsAll({
          'billing_schema',
          'billing_drafts',
          'billing_invoices',
          'billing_invoice_snapshots',
          'billing_numbering_counters',
          'billing_issue_idempotency',
          'billing_audit',
          'billing_outbox',
        }),
      );
    });

    test('rejects a database schema newer than this adapter', () async {
      await database.execute('''
        CREATE TABLE billing_schema (
          singleton INTEGER PRIMARY KEY CHECK (singleton = 1),
          version INTEGER NOT NULL
        )
      ''');
      await database.execute(
        'INSERT INTO billing_schema(singleton, version) VALUES (1, 999)',
      );

      await expectLater(
        const BillingSqliteMigrator().migrate(database),
        throwsA(isA<StateError>()),
      );
      final tables = await database.query(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name LIKE 'billing_%'",
      );
      expect(tables.map((row) => row['name']), ['billing_schema']);
    });

    test('enforces tenant and legal-entity composite foreign keys', () async {
      await const BillingSqliteMigrator().migrate(database);
      await database.execute('''
        INSERT INTO billing_invoices(
          tenant_id, legal_entity_id, invoice_id, lifecycle_code, created_at_micros
        ) VALUES ('tenant-a', 'entity-a', 'invoice-a', 'issued', 1)
      ''');

      await expectLater(
        database.execute('''
          INSERT INTO billing_invoice_snapshots(
            tenant_id, legal_entity_id, invoice_id, snapshot_version,
            payload_schema_version, snapshot_json, content_fingerprint, created_at_micros
          ) VALUES (
            'tenant-a', 'entity-b', 'invoice-a', 1, 1, '{}', 'fingerprint', 1
          )
        '''),
        throwsA(isA<Object>()),
      );
    });

    test('issued snapshot rows cannot be updated or deleted', () async {
      await const BillingSqliteMigrator().migrate(database);
      await database.execute('''
        INSERT INTO billing_invoices(
          tenant_id, legal_entity_id, invoice_id, lifecycle_code, created_at_micros
        ) VALUES ('tenant-a', 'entity-a', 'invoice-a', 'issued', 1)
      ''');
      await database.execute('''
        INSERT INTO billing_invoice_snapshots(
          tenant_id, legal_entity_id, invoice_id, snapshot_version,
          payload_schema_version, snapshot_json, content_fingerprint, created_at_micros
        ) VALUES ('tenant-a', 'entity-a', 'invoice-a', 1, 1, '{}', 'fingerprint', 1)
      ''');

      await expectLater(
        database.execute(
          "UPDATE billing_invoice_snapshots SET snapshot_json = '{}' WHERE invoice_id = 'invoice-a'",
        ),
        throwsA(isA<Object>()),
      );
      await expectLater(
        database.execute(
          "DELETE FROM billing_invoice_snapshots WHERE invoice_id = 'invoice-a'",
        ),
        throwsA(isA<Object>()),
      );
    });
  });
}
