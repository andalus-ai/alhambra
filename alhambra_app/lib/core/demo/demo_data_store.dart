abstract interface class DemoDataStore {
  Object? read(String key);
  Iterable<String> get keys;
  Future<void> write(String key, Object value);
  Future<void> delete(String key);

  /// Clears only the dedicated demo-data namespace.
  Future<void> clear();
}
