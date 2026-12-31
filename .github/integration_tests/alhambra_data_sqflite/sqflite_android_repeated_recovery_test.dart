import 'dart:async';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart' show deleteDatabase, getDatabasesPath;

const _phase = String.fromEnvironment('M37_PHASE');
const _databaseName = 'alhambra_android_repeated_recovery_m37.sqlite';
const _cycles = 3;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M37 interrupts and recovers across repeated process cycles',
      (tester) async {
    final parts = _phase.split('-');
    if (parts.length != 2 ||
        (parts.first != 'write' && parts.first != 'verify')) {
      return;
    }

    final cycle = int.tryParse(parts.last);
    if (cycle == null || cycle < 1 || cycle > _cycles) {
      fail('Unsupported M37 phase: $_phase');
    }

    final directory = await getDatabasesPath();
    final path = '$directory/$_databaseName';
    final database = SqfliteDatabase(path: path);

    try {
      if (parts.first == 'write') {
        if (cycle == 1) {
          await deleteDatabase(path);
        }
        await database.open();
        if (cycle == 1) {
          await database.execute(
            'CREATE TABLE recovery_records '
            '(id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
          );
          await database.execute(
            'INSERT INTO recovery_records (value) VALUES (:value)',
            parameters: {'value': 'committed-baseline'},
          );
        }

        await database.transaction((tx) async {
          await tx.execute(
            'INSERT INTO recovery_records (value) VALUES (:value)',
            parameters: {'value': 'interrupted-cycle-$cycle'},
          );
          // The runner backgrounds and force-stops the app at this point.
          await const MethodChannel('alhambra/sqflite_lifecycle_test')
              .invokeMethod<void>('readyForExternalBackground');
          await Completer<void>().future;
        });
        fail('M37 transaction unexpectedly completed before process kill.');
      }

      await database.open();
      final integrityBefore = await database.query('PRAGMA integrity_check');
      expect(integrityBefore, [
        {'integrity_check': 'ok'},
      ]);

      final expectedBefore = <Map<String, Object?>>[
        {'value': 'committed-baseline'},
        for (var completed = 1; completed < cycle; completed++)
          {'value': 'recovered-cycle-$completed'},
      ];
      final rowsBefore = await database.query(
        'SELECT value FROM recovery_records ORDER BY id',
      );
      expect(rowsBefore, expectedBefore);

      await database.execute(
        'INSERT INTO recovery_records (value) VALUES (:value)',
        parameters: {'value': 'recovered-cycle-$cycle'},
      );

      final integrityAfter = await database.query('PRAGMA integrity_check');
      expect(integrityAfter, [
        {'integrity_check': 'ok'},
      ]);
      final expectedAfter = [
        ...expectedBefore,
        {'value': 'recovered-cycle-$cycle'},
      ];
      final rowsAfter = await database.query(
        'SELECT value FROM recovery_records ORDER BY id',
      );
      expect(rowsAfter, expectedAfter);
    } finally {
      await database.close();
      if (parts.first == 'verify' && cycle == _cycles) {
        await deleteDatabase(path);
      }
    }
  });
}
