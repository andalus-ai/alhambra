import 'dart:async';

import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart' show deleteDatabase, getDatabasesPath;

const _phase = String.fromEnvironment('M34_PHASE');
const _databaseName = 'alhambra_android_background_process_restart_m34.sqlite';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('M34 commits a record before background process termination',
      (tester) async {
    if (_phase != 'write') return;

    final directory = await getDatabasesPath();
    final path = '$directory/$_databaseName';
    await deleteDatabase(path);
    final database = SqfliteDatabase(path: path);
    final paused = Completer<void>();
    final observer = _PauseObserver(paused);
    WidgetsBinding.instance.addObserver(observer);

    try {
      await database.open();
      await database.execute(
        'CREATE TABLE process_records '
        '(id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
      );
      await database.execute(
        'INSERT INTO process_records (value) VALUES (:value)',
        parameters: {'value': 'committed-before-background-kill'},
      );
      await const MethodChannel('alhambra/sqflite_lifecycle_test')
          .invokeMethod<void>('readyForExternalBackground');
      await paused.future.timeout(const Duration(seconds: 90));
      fail('The runner did not terminate the backgrounded process.');
    } finally {
      WidgetsBinding.instance.removeObserver(observer);
      await database.close();
    }
  });

  testWidgets('M34 recovers committed rows in a fresh Android process',
      (tester) async {
    if (_phase != 'verify') return;

    final directory = await getDatabasesPath();
    final path = '$directory/$_databaseName';
    final database = SqfliteDatabase(path: path);
    try {
      await database.open();
      final rows = await database.query(
        'SELECT value FROM process_records ORDER BY id',
      );
      expect(rows, [
        {'value': 'committed-before-background-kill'},
      ]);
      await database.execute(
        'INSERT INTO process_records (value) VALUES (:value)',
        parameters: {'value': 'committed-after-relaunch'},
      );
      final finalRows = await database.query(
        'SELECT value FROM process_records ORDER BY id',
      );
      expect(finalRows, [
        {'value': 'committed-before-background-kill'},
        {'value': 'committed-after-relaunch'},
      ]);
    } finally {
      await database.close();
      await deleteDatabase(path);
    }
  });
}

class _PauseObserver with WidgetsBindingObserver {
  _PauseObserver(this.paused);

  final Completer<void> paused;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !paused.isCompleted) {
      paused.complete();
    }
  }
}
