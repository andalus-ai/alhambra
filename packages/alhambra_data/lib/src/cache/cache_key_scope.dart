import 'cache.dart';

/// A non-invalidating key view for one cache owner inside a shared cache scope.
///
/// Use this inside a [CacheNamespace] when several capabilities share one
/// tenant namespace but must not reuse one another's keys. This view deliberately
/// exposes no clear operation: clearing belongs to the enclosing ownership
/// boundary (for example, the whole tenant on tenant switch/sign-out).
///
/// The encoded key is deterministic and delimiter-safe for distinct scope/key
/// pairs. Keys beginning with [reservedPrefix] are reserved for this class;
/// callers must not write raw keys with that prefix into the same backing view.
final class CacheKeyScope {
  CacheKeyScope({
    required Cache cache,
    required String scope,
  })  : _cache = cache,
        scope = scope {
    if (scope.trim().isEmpty) {
      throw ArgumentError.value(scope, 'scope', 'Must not be blank.');
    }
  }

  static const String reservedPrefix = '@alhambra-scope:';

  final Cache _cache;

  /// Stable owner identifier, such as a capability/package identifier.
  final String scope;

  String _key(String key) => '$reservedPrefix${scope.length}:$scope$key';

  /// Reads a value belonging only to this owner.
  Future<T?> get<T>(String key) => _cache.get<T>(_key(key));

  /// Writes a value belonging only to this owner.
  Future<void> put<T>(
    String key,
    T value, {
    Duration? ttl,
  }) =>
      _cache.put<T>(_key(key), value, ttl: ttl);

  /// Removes a value belonging only to this owner.
  Future<void> remove(String key) => _cache.remove(_key(key));
}
