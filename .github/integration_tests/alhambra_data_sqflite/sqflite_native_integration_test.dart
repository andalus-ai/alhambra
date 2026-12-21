import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart' show deleteDatabase, getDatabasesPath;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native SQLite persists committed data across reopen',
      (tester) async {
    final directory = await getDatabasesPath();
    final path = '$directory/alhambra_native_integration.sqlite';
    await deleteDatabase(path);

    final database = SqfliteDatabase(path: path);
    try {
      await database.open();
      await database.execute(
        'CREATE TABLE records (id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
      );
      await database.transaction((transaction) async {
        await transaction.execute(
          'INSERT INTO records (value) VALUES (:value)',
          parameters: {'value': 'committed'},
        );
      });

      await expectLater(
        database.transaction((transaction) async {
          await transaction.execute(
            'INSERT INTO records (value) VALUES (:value)',
            parameters: {'value': 'rolled-back'},
          );
          throw StateError('force rollback');
        }),
        throwsStateError,
      );
      final afterRollback = await database.query(
        'SELECT value FROM records ORDER BY id',
      );
      expect(afterRollback, [
        {'value': 'committed'},
      ]);
      await database.transaction((transaction) async {
        await transaction.execute(
          'INSERT INTO records (value) VALUES (:value)',
          parameters: {'value': 'recovered'},
        );
      });
      final afterRecoveryWrite = await database.query(
        'SELECT value FROM records ORDER BY id',
      );
      expect(afterRecoveryWrite, [
        {'value': 'committed'},
        {'value': 'recovered'},
      ]);
      await database.close();

      final reopened = SqfliteDatabase(path: path);
      try {
        await reopened.open();
        final rows = await reopened.query(
          'SELECT value FROM records ORDER BY id',
        );
        expect(rows, [
          {'value': 'committed'},
          {'value': 'recovered'},
        ]);
      } finally {
        await reopened.close();
      }
    } finally {
      await database.close();
      await deleteDatabase(path);
    }
  });

  testWidgets('native schema initialization and migration retry safely',
      (tester) async {
    final directory = await getDatabasesPath();
    final path = '$directory/alhambra_schema_recovery.sqlite';
    await deleteDatabase(path);

    var createAttempts = 0;
    final database = SqfliteDatabase(
      path: path,
      version: 1,
      onCreate: (transaction, version) async {
        createAttempts++;
        await transaction.execute(
          'CREATE TABLE records (id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
        );
        if (createAttempts == 1) {
          throw StateError('injected native onCreate failure');
        }
      },
    );

    try {
      await expectLater(database.open(), throwsStateError);
      expect(database.isOpen, isFalse);
      await database.open();
      expect(createAttempts, 2);
      await database.execute(
        'INSERT INTO records (value) VALUES (:value)',
        parameters: {'value': 'native-created'},
      );
      await database.close();

      var upgradeAttempts = 0;
      final upgraded = SqfliteDatabase(
        path: path,
        version: 2,
        onUpgrade: (transaction, oldVersion, newVersion) async {
          upgradeAttempts++;
          expect(oldVersion, 1);
          expect(newVersion, 2);
          await transaction.execute(
            'ALTER TABLE records ADD COLUMN archived INTEGER NOT NULL DEFAULT 0',
          );
          if (upgradeAttempts == 1) {
            throw StateError('injected native onUpgrade failure');
          }
        },
      );
      try {
        await expectLater(upgraded.open(), throwsStateError);
        expect(upgraded.isOpen, isFalse);
        await upgraded.open();
        expect(upgradeAttempts, 2);
        expect(
          await upgraded.query('PRAGMA user_version'),
          [{'user_version': 2}],
        );
        final rows = await upgraded.query(
          'SELECT value, archived FROM records',
        );
        expect(rows, [
          {'value': 'native-created', 'archived': 0},
        ]);
      } finally {
        await upgraded.close();
      }
    } finally {
      await database.close();
      await deleteDatabase(path);
    }
  });
}
