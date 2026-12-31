import 'dart:async';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart' show deleteDatabase, getDatabasesPath;

const _phase = String.fromEnvironment('M35_PHASE');
const _databaseName = 'alhambra_android_interrupted_transaction_m35.sqlite';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M35 holds a native transaction open for process termination',
      (tester) async {
    if (_phase != 'write') return;

    final directory = await getDatabasesPath();
    final path = '$directory/$_databaseName';
    await deleteDatabase(path);
    final database = SqfliteDatabase(path: path);

    try {
      await database.open();
      await database.execute(
        'CREATE TABLE transaction_records '
        '(id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
      );
      await database.execute(
        'INSERT INTO transaction_records (value) VALUES (:value)',
        parameters: {'value': 'committed-before-transaction'},
      );

      await database.transaction((tx) async {
        await tx.execute(
          'INSERT INTO transaction_records (value) VALUES (:value)',
          parameters: {'value': 'must-rollback-after-process-kill'},
        );
        // The runner waits for this marker, backgrounds and force-stops the
        // process while the SQLite transaction is still uncommitted.
        await const MethodChannel('alhambra/sqflite_lifecycle_test')
            .invokeMethod<void>('readyForExternalBackground');
        await Completer<void>().future;
      });
      fail('The transaction unexpectedly completed before process kill.');
    } finally {
      await database.close();
    }
  });

  testWidgets('M35 recovers only previously committed rows after relaunch',
      (tester) async {
    if (_phase != 'verify') return;

    final directory = await getDatabasesPath();
    final path = '$directory/$_databaseName';
    final database = SqfliteDatabase(path: path);

    try {
      await database.open();
      final integrityBefore = await database.query('PRAGMA integrity_check');
      expect(integrityBefore, [
        {'integrity_check': 'ok'},
      ]);

      final rows = await database.query(
        'SELECT value FROM transaction_records ORDER BY id',
      );
      expect(rows, [
        {'value': 'committed-before-transaction'},
      ]);

      await database.execute(
        'INSERT INTO transaction_records (value) VALUES (:value)',
        parameters: {'value': 'committed-after-relaunch'},
      );
      final integrityAfter = await database.query('PRAGMA integrity_check');
      expect(integrityAfter, [
        {'integrity_check': 'ok'},
      ]);

      final recoveredRows = await database.query(
        'SELECT value FROM transaction_records ORDER BY id',
      );
      expect(recoveredRows, [
        {'value': 'committed-before-transaction'},
        {'value': 'committed-after-relaunch'},
      ]);
    } finally {
      await database.close();
      await deleteDatabase(path);
    }
  });
}
