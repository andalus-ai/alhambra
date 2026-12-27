import 'cache.dart';
import 'partitioned_cache.dart';

/// A [Cache] view restricted to one independently invalidatable namespace.
///
/// Constructing a namespace requires [PartitionedCache]; this deliberately
/// refuses to emulate scoped clearing with the global [Cache.clear] method.
/// Use a stable, unique namespace per tenant or other ownership boundary.
///
/// Calling [clear] on this view clears only its namespace. Calling [clear] on
/// the underlying cache remains a global operation.
final class CacheNamespace implements Cache {
  final PartitionedCache _cache;

  /// Stable namespace identifier. Avoid putting secrets in this value.
  final String namespace;

  CacheNamespace({
    required PartitionedCache cache,
    required this.namespace,
  }) : _cache = cache {
    if (namespace.isEmpty) {
      throw ArgumentError.value(namespace, 'namespace', 'Must not be empty');
    }
  }

  @override
  Future<T?> get<T>(String key) => _cache.getInNamespace<T>(namespace, key);

  @override
  Future<void> put<T>(
    String key,
    T value, {
    Duration? ttl,
  }) =>
      _cache.putInNamespace<T>(namespace, key, value, ttl: ttl);

  @override
  Future<void> remove(String key) => _cache.removeInNamespace(namespace, key);

  @override
  Future<void> clear() => _cache.clearNamespace(namespace);
}
