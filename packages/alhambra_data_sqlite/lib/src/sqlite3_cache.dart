import 'dart:convert' show jsonDecode, jsonEncode, utf8;
import 'package:alhambra_data/alhambra_data.dart';
import 'sqlite3_database.dart';
const _kTable = 'alhambra_cache_entries';

/// Codec contract defining durable cache value representation and compatibility.
abstract interface class CacheValueCodec {
  String encode(Object? value);
  Object? decode(String encoded);
}

/// JSON codec for null, booleans, numbers, strings, lists and string-keyed maps.
/// Custom objects such as DateTime require an application-defined codec.
final class JsonCacheValueCodec implements CacheValueCodec {
  const JsonCacheValueCodec();
  @override
  String encode(Object? value) => jsonEncode(value);
  @override
  Object? decode(String encoded) => jsonDecode(encoded);
}

/// SQLite-backed durable implementation of PartitionedCache. Global entries
/// and namespaces use distinct tagged scope keys; scoped clear is a SQL DELETE.
final class Sqlite3Cache implements PartitionedCache {
  final Sqlite3Database _db;
  final CacheValueCodec codec;
  Sqlite3Cache(this._db, {required this.codec});

  Future<void> init() async {
    await _db.execute('''
      CREATE TABLE IF NOT EXISTS $_kTable (
        scope TEXT NOT NULL,
        cache_key TEXT NOT NULL,
        value TEXT NOT NULL,
        created_at_us INTEGER NOT NULL,
        expires_at_us INTEGER,
        PRIMARY KEY (scope, cache_key)
      )
    ''');
    await _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_alhambra_cache_expiry '
      'ON $_kTable (expires_at_us)',
    );
  }

  @override
  Future<T?> get<T>(String key) => _get<T>('g:', key);
  @override
  Future<T?> getInNamespace<T>(String namespace, String key) =>
      _get<T>(_namespaceScope(namespace), key);

  Future<T?> _get<T>(String scope, String key) async {
    return _db.transaction((tx) async {
      final rows = await tx.query(
        'SELECT value, expires_at_us FROM $_kTable '
        'WHERE scope = :scope AND cache_key = :key',
        parameters: {'scope': scope, 'key': key},
      );
      if (rows.isEmpty) return null;
      final expiresAt = rows.first['expires_at_us'] as int?;
      if (expiresAt != null &&
          expiresAt <= DateTime.now().toUtc().microsecondsSinceEpoch) {
        await tx.execute(
          'DELETE FROM $_kTable WHERE scope = :scope AND cache_key = :key',
          parameters: {'scope': scope, 'key': key},
        );
        return null;
      }
      return codec.decode(rows.first['value'] as String) as T?;
    });
  }

  @override
  Future<void> put<T>(String key, T value, {Duration? ttl}) =>
      _put('g:', key, value, ttl);
  @override
  Future<void> putInNamespace<T>(
    String namespace, String key, T value, {Duration? ttl}) =>
      _put(_namespaceScope(namespace), key, value, ttl);

  Future<void> _put<T>(String scope, String key, T value, Duration? ttl) async {
    final encoded = codec.encode(value);
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    final expiresAt = ttl == null ? null : now + ttl.inMicroseconds;
    await _db.execute(
      'INSERT OR REPLACE INTO $_kTable '
      '(scope, cache_key, value, created_at_us, expires_at_us) '
      'VALUES (:scope, :key, :value, :created, :expires)',
      parameters: {
        'scope': scope, 'key': key, 'value': encoded,
        'created': now, 'expires': expiresAt,
      },
    );
  }

  @override
  Future<void> remove(String key) => _remove('g:', key);
  @override
  Future<void> removeInNamespace(String namespace, String key) =>
      _remove(_namespaceScope(namespace), key);
  Future<void> _remove(String scope, String key) async {
    await _db.execute(
      'DELETE FROM $_kTable WHERE scope = :scope AND cache_key = :key',
      parameters: {'scope': scope, 'key': key},
    );
  }

  @override
  Future<void> clearNamespace(String namespace) async {
    await _db.execute(
      'DELETE FROM $_kTable WHERE scope = :scope',
      parameters: {'scope': _namespaceScope(namespace)},
    );
  }
  @override
  Future<void> clear() async => _db.execute('DELETE FROM $_kTable');

  static String _namespaceScope(String namespace) {
    if (namespace.isEmpty) {
      throw ArgumentError.value(namespace, 'namespace', 'Must not be empty');
    }
    final encoded = utf8.encode(namespace)
        .map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return 't:$encoded';
  }
}
