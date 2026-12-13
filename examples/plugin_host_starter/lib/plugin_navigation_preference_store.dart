import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';

/// Host-owned persistence port for a plugin navigation preference.
///
/// Implementations may use shared preferences, a database or another host
/// store. The plugin runtime and UI packages do not depend on this port.
/// Values contain only a canonical destination path; query parameters,
/// credentials and business data are never persisted.
abstract interface class PluginNavigationPreferenceStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> remove(String key);
}

/// Minimal durable key/value boundary supplied by the application host.
///
/// Implement this with the storage technology already used by the product.
/// Implementations must document durability, atomicity and concurrency
/// guarantees; this interface alone does not provide cross-process locking.
abstract interface class PluginNavigationPreferenceBackend {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> remove(String key);
}

/// Callback adapter for composing an existing host storage API without adding
/// a storage-package dependency to Alhambra's plugin host contracts.
final class CallbackPluginNavigationPreferenceBackend
    implements PluginNavigationPreferenceBackend {
  const CallbackPluginNavigationPreferenceBackend({
    required this.readValue,
    required this.writeValue,
    required this.removeValue,
  });

  final Future<String?> Function(String key) readValue;
  final Future<void> Function(String key, String value) writeValue;
  final Future<void> Function(String key) removeValue;

  @override
  Future<String?> read(String key) => readValue(key);

  @override
  Future<void> write(String key, String value) => writeValue(key, value);

  @override
  Future<void> remove(String key) => removeValue(key);
}

/// Adds namespacing, a versioned envelope and safe legacy-value migration to a
/// host-provided string backend.
///
/// Version 1 values were plain canonical route paths. Version 2 stores a JSON
/// envelope. Unknown future versions and malformed values fail closed without
/// deleting the stored bytes, allowing a newer host to recover them.
final class VersionedPluginNavigationPreferenceStore
    implements PluginNavigationPreferenceStore {
  VersionedPluginNavigationPreferenceStore(this.backend);

  static const int schemaVersion = 2;
  static const String _namespace = 'alhambra.plugin-navigation/';
  final PluginNavigationPreferenceBackend backend;

  String _storageKey(String key) => '$_namespace${Uri.encodeComponent(key)}';

  @override
  Future<String?> read(String key) async {
    final storageKey = _storageKey(key);
    final stored = await backend.read(storageKey);
    if (stored == null) return null;

    // Migrate the legacy plain-path representation in place. The controller
    // still validates the route against its live runtime and trusted scope.
    if (stored.startsWith('/')) {
      if (!_isSafeDestinationPath(stored)) return null;
      await backend.write(storageKey, _encode(stored));
      return stored;
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(stored);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    if (decoded['schemaVersion'] != schemaVersion) return null;
    final value = decoded['destination'];
    if (value is! String || !_isSafeDestinationPath(value)) return null;
    return value;
  }

  @override
  Future<void> write(String key, String value) async {
    if (!_isSafeDestinationPath(value)) {
      throw ArgumentError.value(
        value,
        'value',
        'Only a canonical destination path may be persisted.',
      );
    }
    await backend.write(_storageKey(key), _encode(value));
  }

  @override
  Future<void> remove(String key) => backend.remove(_storageKey(key));

  String _encode(String destination) => jsonEncode({
        'schemaVersion': schemaVersion,
        'destination': destination,
      });

  bool _isSafeDestinationPath(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.isAbsolute == false &&
        uri.hasAuthority == false &&
        uri.hasQuery == false &&
        uri.hasFragment == false &&
        uri.path.startsWith('/') &&
        !value.startsWith('//') &&
        !value.contains('\\');
  }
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

/// In-memory backend for deterministic tests only; not crash durable.
final class MemoryPluginNavigationPreferenceBackend
    implements PluginNavigationPreferenceBackend {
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


/// Adapts Alhambra's shared KeyValueStore contract to plugin navigation.
///
/// Keep the concrete storage implementation in the application host. For
/// example, a host may supply SharedPrefsKeyValueStore from
/// alhambra_data_prefs, or its own database-backed KeyValueStore.
final class KeyValueStorePluginNavigationPreferenceBackend
    implements PluginNavigationPreferenceBackend {
  const KeyValueStorePluginNavigationPreferenceBackend(this.store);

  final KeyValueStore store;

  @override
  Future<String?> read(String key) => store.read(key);

  @override
  Future<void> write(String key, String value) => store.write(key, value);

  @override
  Future<void> remove(String key) => store.remove(key);
}
