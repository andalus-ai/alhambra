import 'package:hive_flutter/hive_flutter.dart';

import 'demo_data_store.dart';

/// Hive adapter for the dedicated demo-only box.
class HiveDemoDataStore implements DemoDataStore {
  const HiveDemoDataStore(this._box);

  final Box<dynamic> _box;

  @override
  Object? read(String key) => _box.get(key);

  @override
  Iterable<String> get keys => _box.keys.whereType<String>();

  @override
  Future<void> write(String key, Object value) => _box.put(key, value);

  @override
  Future<void> delete(String key) async {
    await _box.delete(key);
  }

  @override
  Future<void> clear() async {
    await _box.clear();
  }
}
