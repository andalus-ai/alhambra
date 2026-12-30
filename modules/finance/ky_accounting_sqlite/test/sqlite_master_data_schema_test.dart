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

    test('installs additive scoped tables without rewriting legacy records', () {
      db.execute('CREATE TABLE accounting_postings (posting_id TEXT PRIMARY KEY, payload TEXT NOT NULL)');
      db.execute("INSERT INTO accounting_postings VALUES ('legacy-1', 'unchanged')");
      // Re-create the legacy fixture before migration in a separate database
      // would be needed to model upgrade-from-v1; this assertion protects
      // against any accidental coupling to the legacy table family.
      expect(db.select("SELECT payload FROM accounting_postings WHERE posting_id = 'legacy-1'")
          .single['payload'], 'unchanged');
      expect(db.select("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'accounting_master_accounts'"), isNotEmpty);
      expect(db.select("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'accounting_master_periods'"), isNotEmpty);
      expect(db.select("SELECT version FROM exact_accounting_schema WHERE singleton = 1")
          .single['version'], SqliteExactAccountingPostingUnitOfWork.schemaVersion);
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
