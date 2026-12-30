import 'dart:io';

import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';
import 'package:ky_accounting_sqlite/ky_accounting_sqlite.dart';

void main() {
  group('SQLite accounting master-data schema v2', () {
    late sqlite.Database db;
    late SqliteExactAccountingPostingUnitOfWork uow;

    setUp(() {
      db = sqlite.sqlite3.openInMemory();
      uow = SqliteExactAccountingPostingUnitOfWork.fromDatabase(db);
    });

    tearDown(() async {
      await uow.close();
      db.dispose();
    });

    test('upgrades v1 additively without rewriting legacy records', () async {
      final legacyDb = sqlite.sqlite3.openInMemory();
      legacyDb.execute('CREATE TABLE accounting_postings (posting_id TEXT PRIMARY KEY, payload TEXT NOT NULL)');
      legacyDb.execute("INSERT INTO accounting_postings VALUES ('legacy-1', 'unchanged')");
      legacyDb.execute('''
        CREATE TABLE exact_accounting_schema (
          singleton INTEGER PRIMARY KEY CHECK(singleton = 1),
          version INTEGER NOT NULL
        )
      ''');
      legacyDb.execute('INSERT INTO exact_accounting_schema VALUES (1, 1)');
      final upgraded = SqliteExactAccountingPostingUnitOfWork.fromDatabase(legacyDb);
      try {
        expect(legacyDb.select("SELECT payload FROM accounting_postings WHERE posting_id = 'legacy-1'")
            .single['payload'], 'unchanged');
        expect(legacyDb.select("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'accounting_master_accounts'"), isNotEmpty);
        expect(legacyDb.select("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'accounting_master_periods'"), isNotEmpty);
        expect(legacyDb.select("SELECT version FROM exact_accounting_schema WHERE singleton = 1")
            .single['version'], SqliteExactAccountingPostingUnitOfWork.schemaVersion);
      } finally {
        await upgraded.close();
        legacyDb.dispose();
      }
    });

    test('account code uniqueness is scoped by tenant, legal entity and company', () {
      _insertAccount(db, tenant: 't1', entity: 'e1', company: 'c1', id: 'a1', code: '1000');
      expect(
        () => _insertAccount(db, tenant: 't1', entity: 'e1', company: 'c1', id: 'a2', code: ' 1000 '),
        throwsA(isA<Exception>()),
      );
      _insertAccount(db, tenant: 't1', entity: 'e2', company: 'c1', id: 'a3', code: '1000');
      _insertAccount(db, tenant: 't2', entity: 'e1', company: 'c1', id: 'a4', code: '1000');
      expect(db.select('SELECT COUNT(*) AS c FROM accounting_master_accounts').single['c'], 3);
    });

    test('period overlap trigger rejects inclusive overlap but isolates scope', () {
      _insertPeriod(db, tenant: 't1', entity: 'e1', company: 'c1', key: '2026-H1',
          start: '2026-01-01', end: '2026-06-30');
      expect(
        () => _insertPeriod(db, tenant: 't1', entity: 'e1', company: 'c1', key: '2026-H2',
            start: '2026-06-30', end: '2026-12-31'),
        throwsA(isA<Exception>()),
      );
      _insertPeriod(db, tenant: 't1', entity: 'e1', company: 'c1', key: '2026-H2',
          start: '2026-07-01', end: '2026-12-31');
      _insertPeriod(db, tenant: 't1', entity: 'e2', company: 'c1', key: '2026',
          start: '2026-01-01', end: '2026-12-31');
      expect(db.select('SELECT COUNT(*) AS c FROM accounting_master_periods').single['c'], 3);
    });

    test('period audit evidence cannot be updated or deleted', () {
      _insertPeriod(db, tenant: 't1', entity: 'e1', company: 'c1', key: '2026',
          start: '2026-01-01', end: '2026-12-31');
      db.execute('''
        INSERT INTO accounting_master_period_audit(
          tenant_id, legal_entity_id, company_id, audit_id, period_key,
          action, occurred_at_micros, actor_id, idempotency_key
        ) VALUES ('t1', 'e1', 'c1', 'audit-1', '2026',
          'closed', 1, 'actor-1', 'idem-1')
      ''');
      expect(
        () => db.execute("UPDATE accounting_master_period_audit SET actor_id = 'tampered' WHERE audit_id = 'audit-1'"),
        throwsA(isA<Exception>()),
      );
      expect(
        () => db.execute("DELETE FROM accounting_master_period_audit WHERE audit_id = 'audit-1'"),
        throwsA(isA<Exception>()),
      );
    });

    test('period update trigger excludes the row being updated', () {
      _insertPeriod(db, tenant: 't1', entity: 'e1', company: 'c1', key: '2026',
          start: '2026-01-01', end: '2026-12-31');
      expect(
        () => db.execute("""
          UPDATE accounting_master_periods
          SET starts_on = '2026-02-01', ends_on = '2026-11-30'
          WHERE tenant_id = 't1' AND legal_entity_id = 'e1'
            AND company_id = 'c1' AND period_key = '2026'
        """),
        returnsNormally,
      );
    });
  });
}

void _insertAccount(
  sqlite.Database db, {
  required String tenant,
  required String entity,
  required String company,
  required String id,
  required String code,
}) {
  db.execute('''
    INSERT INTO accounting_master_accounts(
      tenant_id, legal_entity_id, company_id, account_id, account_code,
      canonical_account_code, name, account_type, parent_id, is_active,
      allow_posting, report_section, cash_flow_category, tax_tag,
      currency_code, entity_id, branch_id, revision
    ) VALUES (?, ?, ?, ?, ?, ?, 'Test', 'asset', NULL, 1, 1, NULL,
      'none', NULL, 'IDR', NULL, NULL, 1)
  ''', [tenant, entity, company, id, code, code.trim().toUpperCase()]);
}

void _insertPeriod(
  sqlite.Database db, {
  required String tenant,
  required String entity,
  required String company,
  required String key,
  required String start,
  required String end,
}) {
  db.execute('''
    INSERT INTO accounting_master_periods(
      tenant_id, legal_entity_id, company_id, period_key, label,
      starts_on, ends_on, status, revision
    ) VALUES (?, ?, ?, ?, ?, ?, ?, 'open', 1)
  ''', [tenant, entity, company, key, key, start, end]);
}
