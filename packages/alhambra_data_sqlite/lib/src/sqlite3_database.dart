import 'dart:async';

import 'package:alhambra_data/alhambra_data.dart' as contracts;
import 'package:sqlite3/sqlite3.dart' as sq;

/// SQLite implementation of [contracts.Database] and
/// [contracts.DatabaseTransaction].
///
/// Wraps the synchronous `sqlite3` package in the async database contract.
/// All operations on this connection are serialized. A transaction callback
/// receives a transaction-scoped handle so unrelated callers cannot execute
/// statements in the middle of that transaction.
///
/// Named parameters (`:name`) are converted to positional `?` placeholders
/// in the order they appear in the SQL statement.
final class Sqlite3Database implements contracts.Database {
  final String _path;
  sq.Database? _db;
  Future<void> _operationTail = Future<void>.value();

  /// Opens (or creates) a SQLite database at [path].
  Sqlite3Database(this._path);

  /// Opens an ephemeral in-memory database — ideal for tests.
  Sqlite3Database.memory() : _path = ':memory:';

  bool get isOpen => _db != null;

  @override
  Future<void> open() => _serialize(() async {
        if (_db != null) return;
        final database = _path == ':memory:'
            ? sq.sqlite3.openInMemory()
            : sq.sqlite3.open(_path);
        try {
          if (_path != ':memory:') {
            database.execute('PRAGMA journal_mode=WAL');
          }
          database.execute('PRAGMA foreign_keys=ON');
          _db = database;
        } catch (_) {
          database.dispose();
          rethrow;
        }
      });

  @override
  Future<void> close() => _serialize(() async {
        _db?.dispose();
        _db = null;
      });

  @override
  Future<List<Map<String, Object?>>> query(
    String query, {
    Map<String, Object?> parameters = const {},
  }) =>
      _serialize(() async => _queryNow(query, parameters));

  @override
  Future<void> execute(
    String query, {
    Map<String, Object?> parameters = const {},
  }) =>
      _serialize(() async => _executeNow(query, parameters));

  @override
  Future<T> transaction<T>(
    Future<T> Function(contracts.DatabaseTransaction tx) action,
  ) =>
      _serialize(() async {
        _assertOpen();
        // Acquire the SQLite write reservation before running an async
        // callback. The per-connection queue also prevents interleaving.
        _db!.execute('BEGIN IMMEDIATE');
        final transaction = _SqliteTransaction(this);
        try {
          final result = await action(transaction);
          _db!.execute('COMMIT');
          transaction._close();
          return result;
        } catch (error, stackTrace) {
          transaction._close();
          try {
            _db!.execute('ROLLBACK');
          } catch (_) {
            // Preserve the original operation error. A rollback failure means
            // the connection may no longer be safe; close it before reuse.
            _db?.dispose();
            _db = null;
          }
          Error.throwWithStackTrace(error, stackTrace);
        }
      });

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

  List<Map<String, Object?>> _queryNow(
    String query,
    Map<String, Object?> parameters,
  ) {
    _assertOpen();
    final (sql, args) = _prepare(query, parameters);
    final result = _db!.select(sql, args);
    return result.map((row) => Map<String, Object?>.from(row)).toList();
  }

  void _executeNow(String query, Map<String, Object?> parameters) {
    _assertOpen();
    final (sql, args) = _prepare(query, parameters);
    if (args.isEmpty) {
      _db!.execute(sql);
    } else {
      final statement = _db!.prepare(sql);
      try {
        statement.execute(args);
      } finally {
        statement.dispose();
      }
    }
  }

  void _assertOpen() {
    if (_db == null) throw StateError('Database is not open');
  }

  /// Replaces named parameter tokens with positional placeholders.
  static (String sql, List<Object?> args) _prepare(
    String query,
    Map<String, Object?> parameters,
  ) {
    if (parameters.isEmpty) return (query, const []);
    final args = <Object?>[];
    final sql = query.replaceAllMapped(
      RegExp(r':(\w+)'),
      (match) {
        final name = match.group(1)!;
        if (!parameters.containsKey(name)) {
          throw ArgumentError.value(
            name,
            'parameters',
            'Missing SQL parameter.',
          );
        }
        args.add(parameters[name]);
        return '?';
      },
    );
    return (sql, args);
  }
}

final class _SqliteTransaction implements contracts.DatabaseTransaction {
  _SqliteTransaction(this._database);

  final Sqlite3Database _database;
  bool _active = true;

  void _close() => _active = false;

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
    return _database._queryNow(query, parameters);
  }

  @override
  Future<void> execute(
    String query, {
    Map<String, Object?> parameters = const {},
  }) async {
    _assertActive();
    _database._executeNow(query, parameters);
  }
}
