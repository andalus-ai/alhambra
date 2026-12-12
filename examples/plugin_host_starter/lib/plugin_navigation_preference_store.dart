/// Host-owned persistence port for a plugin navigation preference.
///
/// Implementations may use shared preferences, a database or another host
/// store. The plugin runtime and UI packages do not depend on this port.
/// Values written by the controller contain only a canonical destination path;
/// query parameters, credentials and business data are never persisted.
abstract interface class PluginNavigationPreferenceStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> remove(String key);
}

/// In-memory reference adapter for tests and examples only.
final class MemoryPluginNavigationPreferenceStore
    implements PluginNavigationPreferenceStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _values.remove(key);
  }
}
