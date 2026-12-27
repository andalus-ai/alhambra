import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:alhambra_finance_cash_sqlite/alhambra_finance_cash_sqlite.dart';
import 'package:test/test.dart';

void main() {
  late Sqlite3Database database;

  setUp(() async {
    database = Sqlite3Database.memory();
    await database.open();
  });

  tearDown(() async => database.close());

  test('creates isolated Cash schema and migration is idempotent', () async {
    const migrator = CashSqliteMigrator();
    await migrator.migrate(database);
    await migrator.migrate(database);

    final marker = await database.query(
      'SELECT version FROM finance_cash_schema WHERE singleton = 1',
    );
    expect(marker.single['version'], CashSqliteMigrator.schemaVersion);

    final tables = await database.query(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name LIKE 'finance_cash_%'",
    );
    expect(
      tables.map((row) => row['name']),
      containsAll({
        'finance_cash_schema',
        'finance_cash_accounts',
        'finance_cash_movements',
        'finance_cash_entries',
        'finance_cash_counts',
        'finance_cash_idempotency',
        'finance_cash_audit',
        'finance_cash_outbox',
      }),
    );
  });

  test('rejects a schema marker newer than this adapter', () async {
    await database.execute('''
      CREATE TABLE finance_cash_schema (
        singleton INTEGER PRIMARY KEY CHECK (singleton = 1),
        version INTEGER NOT NULL
      )
    ''');
    await database.execute(
      'INSERT INTO finance_cash_schema(singleton, version) VALUES (1, 999)',
    );
    await expectLater(
      const CashSqliteMigrator().migrate(database),
      throwsA(isA<StateError>()),
    );
    final tables = await database.query(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name LIKE 'finance_cash_%'",
    );
    expect(tables.map((row) => row['name']), ['finance_cash_schema']);
  });

  test('immutable evidence tables reject update and delete', () async {
    await const CashSqliteMigrator().migrate(database);
    await expectLater(
      database.execute(
        "UPDATE finance_cash_audit SET action_code = 'tampered'",
      ),
      throwsA(isA<Object>()),
    );
    await expectLater(
      database.execute('DELETE FROM finance_cash_outbox'),
      throwsA(isA<Object>()),
    );
  });
}
