import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart' show deleteDatabase, getDatabasesPath;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native SQLite remains usable after app lifecycle resume',
      (tester) async {
    final directory = await getDatabasesPath();
    final path = '$directory/alhambra_app_lifecycle_resume.sqlite';
    await deleteDatabase(path);

    final observedStates = <AppLifecycleState>[];
    final observer = _LifecycleRecorder(observedStates);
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
        parameters: {'value': 'before-pause'},
      );

      // Dispatch framework lifecycle notifications through the real Flutter
      // binding. This is not an OS-driven background/suspension test.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      expect(observedStates, [
        AppLifecycleState.inactive,
        AppLifecycleState.paused,
        AppLifecycleState.resumed,
      ]);
      expect(database.isOpen, isTrue);

      final rowsAfterResume = await database.query(
        'SELECT value FROM lifecycle_records ORDER BY id',
      );
      expect(rowsAfterResume, [
        {'value': 'before-pause'},
      ]);

      await database.execute(
        'INSERT INTO lifecycle_records (value) VALUES (:value)',
        parameters: {'value': 'after-resume'},
      );
      final finalRows = await database.query(
        'SELECT value FROM lifecycle_records ORDER BY id',
      );
      expect(finalRows, [
        {'value': 'before-pause'},
        {'value': 'after-resume'},
      ]);
    } finally {
      WidgetsBinding.instance.removeObserver(observer);
      await database.close();
      await deleteDatabase(path);
    }
  });
}

class _LifecycleRecorder with WidgetsBindingObserver {
  _LifecycleRecorder(this.states);

  final List<AppLifecycleState> states;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    states.add(state);
  }
}
