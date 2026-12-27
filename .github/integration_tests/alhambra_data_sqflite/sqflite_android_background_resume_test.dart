import 'dart:async';

import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart' show deleteDatabase, getDatabasesPath;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'native SQLite remains usable after Android OS background and foreground',
    (tester) async {
      final directory = await getDatabasesPath();
      final path = '$directory/alhambra_android_background_resume.sqlite';
      await deleteDatabase(path);

      final observedStates = <AppLifecycleState>[];
      final resumed = Completer<void>();
      final observer = _LifecycleRecorder(observedStates, resumed);
      WidgetsBinding.instance.addObserver(observer);
      final database = SqfliteDatabase(path: path);

      try {
        await database.open();
        await database.execute(
          'CREATE TABLE lifecycle_records '
          '(id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
        );
        await database.execute(
          'INSERT INTO lifecycle_records (value) VALUES (:value)',
          parameters: {'value': 'before-background'},
        );

        // The CI runner waits for this native log marker, sends HOME, then
        // foregrounds the same installed app with Android's launcher intent.
        await const MethodChannel('alhambra/sqflite_lifecycle_test')
            .invokeMethod<void>('readyForExternalBackground');
        await resumed.future.timeout(const Duration(seconds: 20));

        final pausedIndex = observedStates.indexOf(AppLifecycleState.paused);
        final resumedIndex = observedStates.indexOf(AppLifecycleState.resumed);
        expect(pausedIndex, greaterThanOrEqualTo(0));
        expect(resumedIndex, greaterThan(pausedIndex));
        expect(database.isOpen, isTrue);

        final rowsAfterResume = await database.query(
          'SELECT value FROM lifecycle_records ORDER BY id',
        );
        expect(rowsAfterResume, [
          {'value': 'before-background'},
        ]);

        await database.execute(
          'INSERT INTO lifecycle_records (value) VALUES (:value)',
          parameters: {'value': 'after-foreground'},
        );
        final finalRows = await database.query(
          'SELECT value FROM lifecycle_records ORDER BY id',
        );
        expect(finalRows, [
          {'value': 'before-background'},
          {'value': 'after-foreground'},
        ]);
      } finally {
        WidgetsBinding.instance.removeObserver(observer);
        await database.close();
        await deleteDatabase(path);
      }
    },
    skip: defaultTargetPlatform != TargetPlatform.android,
  );
}

class _LifecycleRecorder with WidgetsBindingObserver {
  _LifecycleRecorder(this.states, this.resumed);

  final List<AppLifecycleState> states;
  final Completer<void> resumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    states.add(state);
    if (state == AppLifecycleState.resumed && !resumed.isCompleted) {
      resumed.complete();
    }
  }
}
