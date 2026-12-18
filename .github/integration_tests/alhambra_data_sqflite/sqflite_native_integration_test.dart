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
}
