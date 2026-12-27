import 'cache.dart';

/// Optional cache capability for independently invalidatable namespaces.
///
/// Implementations must keep namespace entries disjoint from ordinary [Cache]
/// keys and from every other namespace. [clearNamespace] must not affect
/// entries outside the requested namespace.
///
/// This is additive: adapters implementing only [Cache] remain compatible,
/// but cannot be used with [CacheNamespace].
abstract interface class PartitionedCache implements Cache {
  /// Retrieves an entry from [namespace], if present and unexpired.
  Future<T?> getInNamespace<T>(String namespace, String key);

  /// Writes an entry into [namespace] with optional [ttl].
  Future<void> putInNamespace<T>(
    String namespace,
    String key,
    T value, {
    Duration? ttl,
  });

  /// Removes one entry from [namespace].
  Future<void> removeInNamespace(String namespace, String key);

  /// Removes all entries belonging to [namespace], and no others.
  Future<void> clearNamespace(String namespace);
}
