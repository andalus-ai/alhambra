import 'cache.dart';
import 'cache_entry.dart';
import 'partitioned_cache.dart';

/// In-memory cache implementation honoring TTL expiration and namespaces.
final class MemoryCache implements PartitionedCache {
  // Global string keys and namespaced record keys are disjoint key types.
  final Map<Object, CacheEntry<Object?>> _store = {};

  @override
  Future<T?> get<T>(String key) async => _read<T>(key);

  @override
  Future<T?> getInNamespace<T>(String namespace, String key) async =>
      _read<T>((namespace, key));

  T? _read<T>(Object storageKey) {
    final entry = _store[storageKey];
    if (entry == null) return null;
    if (entry.isExpired) {
      _store.remove(storageKey);
      return null;
    }
    return entry.value as T?;
  }

  @override
  Future<void> put<T>(
    String key,
    T value, {
    Duration? ttl,
  }) async {
    _write(key, value, ttl);
  }

  @override
  Future<void> putInNamespace<T>(
    String namespace,
    String key,
    T value, {
    Duration? ttl,
  }) async {
    _write((namespace, key), value, ttl);
  }

  void _write<T>(Object storageKey, T value, Duration? ttl) {
    final now = DateTime.now();
    _store[storageKey] = CacheEntry<Object?>(
      value: value,
      createdAt: now,
      expiresAt: ttl != null ? now.add(ttl) : null,
    );
  }

  @override
  Future<void> remove(String key) async {
    _store.remove(key);
  }

  @override
  Future<void> removeInNamespace(String namespace, String key) async {
    _store.remove((namespace, key));
  }

  @override
  Future<void> clearNamespace(String namespace) async {
    _store.removeWhere(
      (storageKey, _) =>
          storageKey is (String, String) && storageKey.$1 == namespace,
    );
  }

  @override
  Future<void> clear() async {
    _store.clear();
  }

  /// Returns current count of valid, non-expired entries across all scopes.
  int get count {
    _cleanupExpired();
    return _store.length;
  }

  void _cleanupExpired() {
    _store.removeWhere((_, entry) => entry.isExpired);
  }
}
