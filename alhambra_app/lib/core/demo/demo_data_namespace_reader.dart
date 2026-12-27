import 'demo_data_store.dart';

/// Generic, host-owned reader for one plugin's namespaced synthetic fixtures.
///
/// It exposes immutable records without leaking the backing Hive box or
/// granting plugins access to other contributors' namespaces.
final class DemoDataNamespaceReader {
  DemoDataNamespaceReader(this._store);

  static const maximumPageSize = 100;

  final DemoDataStore _store;

  Future<List<Map<String, Object?>>> readFixtures({
    required String contributorId,
    int limit = 50,
  }) async {
    if (!_isValidContributorId(contributorId)) {
      throw ArgumentError.value(
        contributorId,
        'contributorId',
        'Must be a stable lowercase plugin identifier.',
      );
    }
    if (limit < 1 || limit > maximumPageSize) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Must be between 1 and $maximumPageSize.',
      );
    }

    final prefix = 'plugin/$contributorId/';
    final keys = _store.keys.where((key) => key.startsWith(prefix)).toList()
      ..sort();
    final records = <Map<String, Object?>>[];

    for (final key in keys.take(limit)) {
      final raw = _store.read(key);
      if (raw is! Map) {
        throw StateError('Demo fixture $key is not a record.');
      }
      final record = <String, Object?>{};
      for (final entry in raw.entries) {
        if (entry.key is! String) {
          throw StateError('Demo fixture $key has a non-string key.');
        }
        record[entry.key as String] = entry.value;
      }
      if (record['synthetic'] != true) {
        throw StateError('Demo fixture $key is not marked synthetic.');
      }
      records.add(Map.unmodifiable(record));
    }

    return List.unmodifiable(records);
  }

  bool _isValidContributorId(String value) =>
      RegExp(r'^[a-z][a-z0-9]*(?:[._-][a-z0-9]+)*$').hasMatch(value);
}
