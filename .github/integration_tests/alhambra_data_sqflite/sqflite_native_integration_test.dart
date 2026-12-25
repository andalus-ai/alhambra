import 'dart:async';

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
  testWidgets('native connection serializes overlapping lifecycle requests',
      (tester) async {
    final directory = await getDatabasesPath();
    final path = '$directory/alhambra_native_lifecycle_race.sqlite';
    await deleteDatabase(path);

    final configureStarted = Completer<void>();
    final releaseConfigure = Completer<void>();
    var configureCalls = 0;
    final database = SqfliteDatabase(
      path: path,
      onConfigure: (connection) async {
        configureCalls++;
        if (configureCalls == 1) {
          configureStarted.complete();
          await releaseConfigure.future;
        }
      },
    );

    try {
      final firstOpen = database.open();
      await configureStarted.future;
      final duplicateOpen = database.open();
      final closeAfterOpen = database.close();
      final reopenAfterClose = database.open();
      releaseConfigure.complete();

      await Future.wait([
        firstOpen,
        duplicateOpen,
        closeAfterOpen,
        reopenAfterClose,
      ]);
      expect(configureCalls, 2);
      expect(database.isOpen, isTrue);

      await database.execute(
        'CREATE TABLE lifecycle (value TEXT NOT NULL)',
      );
      await database.execute(
        "INSERT INTO lifecycle (value) VALUES ('native-ready')",
      );
      expect(
        (await database.query('SELECT value FROM lifecycle')).single['value'],
        'native-ready',
      );

      await Future.wait([database.close(), database.close()]);
      expect(database.isOpen, isFalse);
      await Future.wait([database.open(), database.open(), database.open()]);
      expect(configureCalls, 3);
      expect(database.isOpen, isTrue);
      expect(
        (await database.query('SELECT value FROM lifecycle')).single['value'],
        'native-ready',
      );
    } finally {
      await database.close();
      await deleteDatabase(path);
    }
  });

  testWidgets('native SQLite survives repeated queued close and reopen cycles',
      (tester) async {
    final directory = await getDatabasesPath();
    final path = '$directory/alhambra_native_lifecycle_stress.sqlite';
    await deleteDatabase(path);

    const cycles = 12;
    const writesPerCycle = 4;
    final database = SqfliteDatabase(path: path);

    try {
      await database.open();
      await database.execute(
        'CREATE TABLE lifecycle_records ('
        'id INTEGER PRIMARY KEY, cycle INTEGER NOT NULL, value TEXT NOT NULL)',
      );

      for (var cycle = 0; cycle < cycles; cycle++) {
        final queuedWrites = [
          for (var write = 0; write < writesPerCycle; write++)
            database.execute(
              'INSERT INTO lifecycle_records (cycle, value) '
              'VALUES (:cycle, :value)',
              parameters: {
                'cycle': cycle,
                'value': 'cycle-$cycle-write-$write',
              },
            ),
        ];

        // Queue lifecycle requests immediately after the writes. The adapter's
        // FIFO contract requires close, reopen and the following read to run
        // after every write in this batch.
        final queuedClose = database.close();
        final queuedOpen = database.open();
        final queuedRead = database.query(
          'SELECT COUNT(*) AS count FROM lifecycle_records',
        );

        await Future.wait([...queuedWrites, queuedClose, queuedOpen]);
        expect(database.isOpen, isTrue);
        expect((await queuedRead).single['count'], (cycle + 1) * writesPerCycle);

        final cycleRows = await database.query(
          'SELECT value FROM lifecycle_records WHERE cycle = :cycle '
          'ORDER BY id',
          parameters: {'cycle': cycle},
        );
        expect(cycleRows, [
          for (var write = 0; write < writesPerCycle; write++)
            {'value': 'cycle-$cycle-write-$write'},
        ]);
      }

      // Duplicate lifecycle calls must remain safe after the stress sequence.
      await Future.wait([database.close(), database.close(), database.close()]);
      expect(database.isOpen, isFalse);
      await Future.wait([database.open(), database.open(), database.open()]);
      expect(database.isOpen, isTrue);

      final allRows = await database.query(
        'SELECT COUNT(*) AS count FROM lifecycle_records',
      );
      expect(allRows.single['count'], cycles * writesPerCycle);
    } finally {
      await database.close();
      await deleteDatabase(path);
    }
  });

}
