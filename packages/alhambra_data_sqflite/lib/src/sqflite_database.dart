import 'dart:async';

import 'package:alhambra_data/alhambra_data.dart' as contracts;
import 'package:sqflite/sqflite.dart' as sq;

/// Callback used to configure a newly opened connection.
typedef SqfliteOnConfigure = Future<void> Function(
  contracts.DatabaseTransaction database,
);

/// Callback used to create an application-owned schema.
typedef SqfliteOnCreate = Future<void> Function(
  contracts.DatabaseTransaction database,
  int version,
);

/// Callback used to migrate an application-owned schema.
typedef SqfliteOnUpgrade = Future<void> Function(
  contracts.DatabaseTransaction database,
  int oldVersion,
  int newVersion,
);

/// Flutter SQLite implementation of [contracts.Database].
///
/// The host supplies a database [path] and owns schema semantics. Android and
/// iOS use the native SQLite plugin. Tests and desktop hosts may inject another
/// [sq.DatabaseFactory] without changing the shared database contract.
///
/// All calls made through one adapter instance are serialized. Transaction
/// callbacks receive a scoped handle and must use that handle rather than
/// calling methods on this database until the callback completes.
final class SqfliteDatabase implements contracts.Database {
  SqfliteDatabase({
    required this.path,
    sq.DatabaseFactory? factory,
    this.version,
    this.singleInstance = true,
    this.onConfigure,
    this.onCreate,
    this.onUpgrade,
  }) : _factoryOverride = factory;

  /// Host-selected database path or platform-specific database name.
  final String path;

  /// Optional schema version managed by sqflite.
  final int? version;

  /// Whether the factory should share a connection for this path.
  ///
  /// Keep this enabled for normal application composition. Disable it only
  /// when the host deliberately manages independent connections and their
  /// concurrency semantics.
  final bool singleInstance;

  /// Optional host-owned connection configuration callback.
  final SqfliteOnConfigure? onConfigure;

  /// Optional host-owned initial schema callback.
  final SqfliteOnCreate? onCreate;

  /// Optional host-owned schema upgrade callback.
  final SqfliteOnUpgrade? onUpgrade;

  final sq.DatabaseFactory? _factoryOverride;
  sq.Database? _database;
  Future<void> _operationTail = Future<void>.value();

  /// Whether this adapter currently holds an open database handle.
  bool get isOpen => _database?.isOpen ?? false;

  @override
  Future<void> open() => _serialize(() async {
        if (isOpen) return;
        final factory = _factoryOverride ?? sq.databaseFactory;
        final database = await factory.openDatabase(
          path,
          options: sq.OpenDatabaseOptions(
            version: version,
            singleInstance: singleInstance,
            onConfigure: onConfigure == null
                ? null
                : (db) async {
                    final transaction = _SqfliteTransaction(db);
                    try {
                      await onConfigure!(transaction);
                    } finally {
                      transaction.close();
                    }
                  },
            onCreate: onCreate == null
                ? null
                : (db, schemaVersion) async {
                    final transaction = _SqfliteTransaction(db);
                    try {
                      await onCreate!(transaction, schemaVersion);
                    } finally {
                      transaction.close();
                    }
                  },
            onUpgrade: onUpgrade == null
                ? null
                : (db, oldVersion, newVersion) async {
                    final transaction = _SqfliteTransaction(db);
                    try {
                      await onUpgrade!(transaction, oldVersion, newVersion);
                    } finally {
                      transaction.close();
                    }
                  },
          ),
        );
        _database = database;
      });

  @override
  Future<void> close() => _serialize(() async {
        final database = _database;
        if (database == null) return;
        await database.close();
        _database = null;
      });

  @override
  Future<List<Map<String, Object?>>> query(
    String query, {
    Map<String, Object?> parameters = const {},
  }) =>
      _serialize(() async {
        final prepared = _prepare(query, parameters);
        final rows = await _requireDatabase().rawQuery(
          prepared.sql,
          prepared.arguments,
        );
        return rows.map(Map<String, Object?>.from).toList(growable: false);
      });

  @override
  Future<void> execute(
    String query, {
    Map<String, Object?> parameters = const {},
  }) =>
      _serialize(() async {
        final prepared = _prepare(query, parameters);
        await _requireDatabase().execute(prepared.sql, prepared.arguments);
      });

  @override
  Future<T> transaction<T>(
    Future<T> Function(contracts.DatabaseTransaction tx) action,
  ) =>
      _serialize(() async {
        final database = _requireDatabase();
        return database.transaction<T>((transaction) async {
          final scoped = _SqfliteTransaction(transaction);
          try {
            return await action(scoped);
          } finally {
            scoped.close();
          }
        });
      });

  sq.Database _requireDatabase() {
    final database = _database;
    if (database == null || !database.isOpen) {
      throw StateError('Database is not open.');
    }
    return database;
  }

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _operationTail = _operationTail.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  static _PreparedSql _prepare(
    String source,
    Map<String, Object?> parameters,
  ) {
    final sql = StringBuffer();
    final arguments = <Object?>[];
    var index = 0;
    var quote = '';
    var lineComment = false;
    var blockComment = false;

    bool isNameStart(int code) =>
        (code >= 65 && code <= 90) ||
        (code >= 97 && code <= 122) ||
        code == 95;

    bool isNamePart(int code) =>
        isNameStart(code) || (code >= 48 && code <= 57);

    while (index < source.length) {
      final char = source[index];
      final next = index + 1 < source.length ? source[index + 1] : '';

      if (lineComment) {
        sql.write(char);
        if (char == '\n') lineComment = false;
        index++;
        continue;
      }
      if (blockComment) {
        sql.write(char);
        if (char == '*' && next == '/') {
          sql.write(next);
          index += 2;
          blockComment = false;
        } else {
          index++;
        }
        continue;
      }
      if (quote.isNotEmpty) {
        sql.write(char);
        if (char == quote) {
          if (next == quote && quote != ']') {
            sql.write(next);
            index += 2;
            continue;
          }
          quote = '';
        }
        index++;
        continue;
      }
      if (char == '-' && next == '-') {
        sql.write('--');
        index += 2;
        lineComment = true;
        continue;
      }
      if (char == '/' && next == '*') {
        sql.write('/*');
        index += 2;
        blockComment = true;
        continue;
      }
      if (char == "'" || char == '"' || char == '`') {
        quote = char;
        sql.write(char);
        index++;
        continue;
      }
      if (char == '[') {
        quote = ']';
        sql.write(char);
        index++;
        continue;
      }
      if (char == ':' &&
          next.isNotEmpty &&
          isNameStart(next.codeUnitAt(0)) &&
          (index == 0 || source[index - 1] != ':')) {
        var end = index + 2;
        while (end < source.length &&
            isNamePart(source.codeUnitAt(end))) {
          end++;
        }
        final name = source.substring(index + 1, end);
        if (!parameters.containsKey(name)) {
          throw ArgumentError.value(
            name,
            'parameters',
            'Missing SQL parameter.',
          );
        }
        arguments.add(parameters[name]);
        sql.write('?');
        index = end;
        continue;
      }
      sql.write(char);
      index++;
    }

    return _PreparedSql(sql.toString(), arguments);
  }
}

final class _SqfliteTransaction implements contracts.DatabaseTransaction {
  _SqfliteTransaction(this._executor);

  final sq.DatabaseExecutor _executor;
  bool _active = true;

  void close() => _active = false;

  void _assertActive() {
    if (!_active) {
      throw StateError('The SQLite transaction is no longer active.');
    }
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String query, {
    Map<String, Object?> parameters = const {},
  }) async {
    _assertActive();
    final prepared = SqfliteDatabase._prepare(query, parameters);
    final rows = await _executor.rawQuery(prepared.sql, prepared.arguments);
    return rows.map(Map<String, Object?>.from).toList(growable: false);
  }

  @override
  Future<void> execute(
    String query, {
    Map<String, Object?> parameters = const {},
  }) async {
    _assertActive();
    final prepared = SqfliteDatabase._prepare(query, parameters);
    await _executor.execute(prepared.sql, prepared.arguments);
  }
}

final class _PreparedSql {
  const _PreparedSql(this.sql, this.arguments);

  final String sql;
  final List<Object?> arguments;
}
