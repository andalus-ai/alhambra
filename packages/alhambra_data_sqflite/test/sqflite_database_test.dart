import 'dart:io';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:sqflite/sqflite.dart' as sq;
import 'package:alhambra_data_sqflite/alhambra_data_sqflite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';


final class _CloseFailurePlan {
  _CloseFailurePlan({
    this.closeBeforeThrow = false,
    List<bool?>? closeOutcomes,
  }) : closeOutcomes = closeOutcomes ?? [closeBeforeThrow];

  final bool closeBeforeThrow;
  final List<bool?> closeOutcomes;
  var _closeAttempt = 0;

  /// null means this close attempt should complete normally.
  bool? nextOutcome() {
    if (_closeAttempt >= closeOutcomes.length) return null;
    return closeOutcomes[_closeAttempt++];
  }
}

final class _FailFirstCloseFactory implements sq.DatabaseFactory {
  _FailFirstCloseFactory(
    this.delegate, {
    this.closeBeforeThrow = false,
    List<bool?>? closeOutcomes,
  }) : _plan = _CloseFailurePlan(
          closeBeforeThrow: closeBeforeThrow,
          closeOutcomes: closeOutcomes,
        );

  final sq.DatabaseFactory delegate;
  final _CloseFailurePlan _plan;

  @override
  Future<sq.Database> openDatabase(
    String path, {
    sq.OpenDatabaseOptions? options,
  }) async {
    final database = await delegate.openDatabase(path, options: options);
    return _FailFirstCloseDatabase(database, _plan);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FailFirstCloseDatabase implements sq.Database {
  _FailFirstCloseDatabase(this.delegate, this.plan);

  final sq.Database delegate;
  final _CloseFailurePlan plan;

  @override
  bool get isOpen => delegate.isOpen;

  @override
  Future<void> close() async {
    final outcome = plan.nextOutcome();
    if (outcome != null) {
      if (outcome) {
        await delegate.close();
      }
      throw StateError('injected close failure');
    }
    await delegate.close();
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) =>
      delegate.rawQuery(sql, arguments);

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) =>
      delegate.execute(sql, arguments);

  @override
  Future<T> transaction<T>(
    Future<T> Function(sq.Transaction txn) action, {
    bool? exclusive,
  }) =>
      delegate.transaction<T>(action, exclusive: exclusive);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory temporaryDirectory;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'alhambra_sqflite_test_',
    );
  });

  tearDown(() async {
    await temporaryDirectory.delete(recursive: true);
  });

  SqfliteDatabase createDatabase(String name) => SqfliteDatabase(
        path: '${temporaryDirectory.path}/$name.sqlite',
        factory: databaseFactoryFfi,
      );

  test('implements shared database contract and persists after reopen',
      () async {
    final database = createDatabase('persist');
    await database.open();
    await database.execute(
      'CREATE TABLE notes (id INTEGER PRIMARY KEY, title TEXT NOT NULL)',
    );
    await database.execute(
      'INSERT INTO notes (title) VALUES (:title)',
      parameters: {'title': "owner's note"},
    );
    await database.close();

    await database.open();
    final rows = await database.query('SELECT title FROM notes');
    expect(rows, [
      {'title': "owner's note"},
    ]);
    await database.close();
  });

  test('named parameter parser ignores strings and SQL comments', () async {
    final database = createDatabase('parameters');
    await database.open();
    await database.execute(
      'CREATE TABLE values_table (value TEXT NOT NULL)',
    );
    await database.execute(
      "INSERT INTO values_table VALUES (:value) -- :ignored\n"
      "/* :also_ignored */",
      parameters: {'value': ':literal'},
    );
    final rows = await database.query(
      "SELECT value, ':not_a_parameter' AS literal FROM values_table "
      'WHERE value = :value',
      parameters: {'value': ':literal'},
    );
    expect(rows.single['value'], ':literal');
    expect(rows.single['literal'], ':not_a_parameter');
    await database.close();
  });

  test('missing named parameter fails before reaching SQLite', () async {
    final database = createDatabase('missing');
    await database.open();
    await expectLater(
      database.query('SELECT :required'),
      throwsArgumentError,
    );
    await database.close();
  });

  test('transaction commits and rolls back as one unit', () async {
    final database = createDatabase('transactions');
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
          parameters: {'value': 'rolled back'},
        );
        throw StateError('abort transaction');
      }),
      throwsStateError,
    );

    final rows = await database.query('SELECT value FROM records');
    expect(rows.map((row) => row['value']), ['committed']);
    await database.close();
  });

  test('transaction handle cannot be used after callback completion',
      () async {
    final database = createDatabase('escaped');
    await database.open();
    await database.execute(
      'CREATE TABLE records (id INTEGER PRIMARY KEY, value TEXT)',
    );
    late DatabaseTransaction escaped;

    await database.transaction((transaction) async {
      escaped = transaction;
      await transaction.execute(
        'INSERT INTO records (value) VALUES (:value)',
        parameters: {'value': 'inside'},
      );
    });

    await expectLater(
      escaped.query('SELECT * FROM records'),
      throwsStateError,
    );
    await database.close();
  });

  test('serializes concurrent calls and close follows queued writes', () async {
    final database = createDatabase('queue');
    await database.open();
    await database.execute(
      'CREATE TABLE records (id INTEGER PRIMARY KEY, value INTEGER NOT NULL)',
    );

    await Future.wait([
      for (var value = 0; value < 30; value++)
        database.execute(
          'INSERT INTO records (value) VALUES (:value)',
          parameters: {'value': value},
        ),
    ]);
    await database.close();

    await database.open();
    final rows = await database.query('SELECT COUNT(*) AS count FROM records');
    expect(rows.single['count'], 30);
    await database.close();
  });

  test('recovers after a close failure without losing a usable handle',
      () async {
    final database = SqfliteDatabase(
      path: '${temporaryDirectory.path}/close_failure.sqlite',
      factory: _FailFirstCloseFactory(databaseFactoryFfi),
    );
    await database.open();
    await database.execute(
      'CREATE TABLE records (value TEXT NOT NULL)',
    );
    await database.execute(
      "INSERT INTO records (value) VALUES ('before-close')",
    );

    final failedClose = database.close();
    final queuedQuery = database.query('SELECT value FROM records');
    await expectLater(failedClose, throwsStateError);
    expect(database.isOpen, isTrue);
    expect(await queuedQuery, [
      {'value': 'before-close'},
    ]);

    await database.close();
    expect(database.isOpen, isFalse);
    await database.open();
    expect(
      await database.query('SELECT value FROM records'),
      [
        {'value': 'before-close'},
      ],
    );
    await database.close();
  });

  test('recovers after close succeeds but reports an error', () async {
    final factory = _FailFirstCloseFactory(
      databaseFactoryFfi,
      closeBeforeThrow: true,
    );
    final database = SqfliteDatabase(
      path: '${temporaryDirectory.path}/ambiguous_close.sqlite',
      factory: factory,
    );
    await database.open();
    await database.execute(
      'CREATE TABLE records (value TEXT NOT NULL)',
    );
    await database.execute(
      "INSERT INTO records (value) VALUES ('committed-before-close')",
    );

    final failedClose = database.close();
    final operationAgainstClosedHandle = database.query(
      'SELECT value FROM records',
    );
    final recoveryOpen = database.open();

    await expectLater(failedClose, throwsStateError);
    expect(database.isOpen, isFalse);
    await expectLater(operationAgainstClosedHandle, throwsStateError);

    await recoveryOpen;
    expect(database.isOpen, isTrue);
    expect(
      await database.query('SELECT value FROM records'),
      [
        {'value': 'committed-before-close'},
      ],
    );
    await database.close();
  });

  test('survives repeated close failure and ambiguous close recovery', () async {
    const cycles = 8;
    final closeOutcomes = <bool?>[
      for (var cycle = 0; cycle < cycles; cycle++) ...[
        false,
        null,
        true,
        null,
      ],
    ];
    final database = SqfliteDatabase(
      path: '${temporaryDirectory.path}/lifecycle_stress.sqlite',
      factory: _FailFirstCloseFactory(
        databaseFactoryFfi,
        closeOutcomes: closeOutcomes,
      ),
    );
    await database.open();
    await database.execute(
      'CREATE TABLE records (cycle INTEGER PRIMARY KEY, value TEXT NOT NULL)',
    );

    for (var cycle = 0; cycle < cycles; cycle++) {
      await database.execute(
        'INSERT INTO records (cycle, value) VALUES (:cycle, :value)',
        parameters: {'cycle': cycle, 'value': 'committed-$cycle'},
      );

      final failedLiveClose = database.close();
      final readAfterLiveCloseFailure = database.query(
        'SELECT COUNT(*) AS count FROM records',
      );
      await expectLater(failedLiveClose, throwsStateError);
      expect(database.isOpen, isTrue);
      expect((await readAfterLiveCloseFailure).single['count'], cycle + 1);

      await database.close();
      expect(database.isOpen, isFalse);
      await database.open();
      expect(database.isOpen, isTrue);

      final ambiguousClose = database.close();
      final readBeforeRecovery = database.query(
        'SELECT value FROM records ORDER BY cycle',
      );
      final recoveryOpen = database.open();
      await expectLater(ambiguousClose, throwsStateError);
      expect(database.isOpen, isFalse);
      await expectLater(readBeforeRecovery, throwsStateError);

      await recoveryOpen;
      expect(database.isOpen, isTrue);
      final rows = await database.query(
        'SELECT cycle, value FROM records ORDER BY cycle',
      );
      expect(rows, [
        for (var index = 0; index <= cycle; index++)
          {'cycle': index, 'value': 'committed-$index'},
      ]);
    }

    await database.close();
    expect(database.isOpen, isFalse);
  });

  test('operations after close fail with a predictable state error',
      () async {
    final database = createDatabase('closed');
    await database.open();
    await database.close();
    await expectLater(
      database.query('SELECT 1'),
      throwsStateError,
    );
  });

  test('failed queued operations do not poison the connection queue', () async {
    final database = createDatabase('queue_recovery');
    await database.open();
    await database.execute(
      'CREATE TABLE records (id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
    );
    await database.execute(
      'INSERT INTO records (value) VALUES (:value)',
      parameters: {'value': 'committed'},
    );

    final failedQuery = database.query(
      'SELECT missing_column FROM records',
    );
    final followingQuery = database.query(
      'SELECT COUNT(*) AS count FROM records',
    );
    await expectLater(failedQuery, throwsA(isA<Exception>()));
    expect((await followingQuery).single['count'], 1);

    final failedTransaction = database.transaction((transaction) async {
      await transaction.execute(
        'INSERT INTO records (value) VALUES (:value)',
        parameters: {'value': 'rolled-back'},
      );
      throw StateError('injected transaction failure');
    });
    final queryAfterRollback = database.query(
      'SELECT value FROM records ORDER BY id',
    );
    await expectLater(failedTransaction, throwsStateError);
    expect(
      (await queryAfterRollback).map((row) => row['value']),
      ['committed'],
    );

    await database.close();
    await database.close();
    await database.open();
    await database.open();
    expect(
      (await database.query('SELECT COUNT(*) AS count FROM records'))
          .single['count'],
      1,
    );
    await database.close();
  });

  test('retries initialization after onCreate failure without partial schema',
      () async {
    var createAttempts = 0;
    final database = SqfliteDatabase(
      path: '${temporaryDirectory.path}/create_recovery.sqlite',
      factory: databaseFactoryFfi,
      version: 1,
      onCreate: (transaction, version) async {
        createAttempts++;
        await transaction.execute(
          'CREATE TABLE records (id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
        );
        if (createAttempts == 1) {
          throw StateError('injected initial schema failure');
        }
      },
    );

    await expectLater(database.open(), throwsStateError);
    expect(database.isOpen, isFalse);
    await database.open();
    expect(createAttempts, 2);
    expect(
      await database.query('PRAGMA user_version'),
      [{'user_version': 1}],
    );
    await database.execute(
      'INSERT INTO records (value) VALUES (:value)',
      parameters: {'value': 'created-after-retry'},
    );
    expect(
      (await database.query('SELECT value FROM records')).single['value'],
      'created-after-retry',
    );
    await database.close();
  });

  test('retries schema upgrade after transactional migration failure', () async {
    final path = '${temporaryDirectory.path}/upgrade_recovery.sqlite';
    final initial = SqfliteDatabase(
      path: path,
      factory: databaseFactoryFfi,
      version: 1,
      onCreate: (transaction, version) async {
        await transaction.execute(
          'CREATE TABLE records (id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
        );
      },
    );
    await initial.open();
    await initial.close();

    var upgradeAttempts = 0;
    final upgraded = SqfliteDatabase(
      path: path,
      factory: databaseFactoryFfi,
      version: 2,
      onUpgrade: (transaction, oldVersion, newVersion) async {
        upgradeAttempts++;
        expect(oldVersion, 1);
        expect(newVersion, 2);
        await transaction.execute(
          'ALTER TABLE records ADD COLUMN archived INTEGER NOT NULL DEFAULT 0',
        );
        if (upgradeAttempts == 1) {
          throw StateError('injected migration failure');
        }
      },
    );

    await expectLater(upgraded.open(), throwsStateError);
    expect(upgraded.isOpen, isFalse);
    await upgraded.open();
    expect(upgradeAttempts, 2);
    expect(
      await upgraded.query('PRAGMA user_version'),
      [{'user_version': 2}],
    );
    final columns = await upgraded.query('PRAGMA table_info(records)');
    expect(
      columns.map((column) => column['name']),
      containsAll(['id', 'value', 'archived']),
    );
    expect(
      columns.where((column) => column['name'] == 'archived'),
      hasLength(1),
    );
    await upgraded.close();
  });

  test('runs host schema upgrades transactionally', () async {
    final path = '${temporaryDirectory.path}/migration.sqlite';
    final initial = SqfliteDatabase(
      path: path,
      factory: databaseFactoryFfi,
      version: 1,
      onCreate: (transaction, version) async {
        await transaction.execute(
          'CREATE TABLE records (id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
        );
      },
    );
    await initial.open();
    await initial.close();

    final upgraded = SqfliteDatabase(
      path: path,
      factory: databaseFactoryFfi,
      version: 2,
      onUpgrade: (transaction, oldVersion, newVersion) async {
        expect(oldVersion, 1);
        expect(newVersion, 2);
        await transaction.execute(
          'ALTER TABLE records ADD COLUMN archived INTEGER NOT NULL DEFAULT 0',
        );
      },
    );
    await upgraded.open();
    final columns = await upgraded.query('PRAGMA table_info(records)');
    expect(
      columns.map((column) => column['name']),
      containsAll(['id', 'value', 'archived']),
    );
    await upgraded.close();
  });

  test('serializes overlapping open close and reopen requests', () async {
    final configureStarted = Completer<void>();
    final releaseConfigure = Completer<void>();
    var configureCalls = 0;
    final database = SqfliteDatabase(
      path: '${temporaryDirectory.path}/lifecycle_race.sqlite',
      factory: databaseFactoryFfi,
      onConfigure: (connection) async {
        configureCalls++;
        if (configureCalls == 1) {
          configureStarted.complete();
          await releaseConfigure.future;
        }
      },
    );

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
      "INSERT INTO lifecycle (value) VALUES ('ready')",
    );
    expect(
      (await database.query('SELECT value FROM lifecycle')).single['value'],
      'ready',
    );

    await Future.wait([database.close(), database.close()]);
    expect(database.isOpen, isFalse);
    await Future.wait([database.open(), database.open(), database.open()]);
    expect(configureCalls, 3);
    expect(database.isOpen, isTrue);
    expect(
      (await database.query('SELECT value FROM lifecycle')).single['value'],
      'ready',
    );
    await database.close();
  });

  test('independent connections serialize competing write transactions',
      () async {
    final path = '${temporaryDirectory.path}/connections.sqlite';
    final first = SqfliteDatabase(
      path: path,
      factory: databaseFactoryFfi,
      singleInstance: false,
      onConfigure: (database) async {
        await database.execute('PRAGMA busy_timeout = 5000');
      },
    );
    final second = SqfliteDatabase(
      path: path,
      factory: databaseFactoryFfi,
      singleInstance: false,
      onConfigure: (database) async {
        await database.execute('PRAGMA busy_timeout = 5000');
      },
    );
    await first.open();
    await first.execute(
      'CREATE TABLE writes (id INTEGER PRIMARY KEY, source TEXT NOT NULL)',
    );
    await second.open();

    await Future.wait([
      first.transaction((transaction) async {
        for (var index = 0; index < 10; index++) {
          await transaction.execute(
            'INSERT INTO writes (source) VALUES (:source)',
            parameters: {'source': 'first'},
          );
        }
      }),
      second.transaction((transaction) async {
        for (var index = 0; index < 10; index++) {
          await transaction.execute(
            'INSERT INTO writes (source) VALUES (:source)',
            parameters: {'source': 'second'},
          );
        }
      }),
    ]);

    final rows = await first.query(
      'SELECT source, COUNT(*) AS count FROM writes GROUP BY source',
    );
    expect(rows, hasLength(2));
    expect(
      rows
          .map((row) => row['count'])
          .reduce((left, right) => (left as int) + (right as int)),
      20,
    );
    await first.close();
    await second.close();
  });
}
