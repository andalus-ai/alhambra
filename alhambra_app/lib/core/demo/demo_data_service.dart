import 'demo_data_store.dart';

/// Synthetic host fixtures; domain plugins retain ownership of domain schemas.
class DemoDataService {
  DemoDataService(this._store);

  static const int schemaVersion = 1;
  static const String seedId = 'alhambra-demo-v1';
  static const String _manifestKey = '__manifest__';

  final DemoDataStore _store;

  static const List<Map<String, Object>> _fixtures = [
    {
      'id': 'org-demo-andalus',
      'kind': 'organization',
      'name': 'Andalus Demo Organization',
      'tenantId': 'tenant-demo',
      'synthetic': true,
    },
    {
      'id': 'user-demo-admin',
      'kind': 'user',
      'displayName': 'Demo Administrator',
      'email': 'admin@example.invalid',
      'role': 'administrator',
      'synthetic': true,
    },
    {
      'id': 'user-demo-operator',
      'kind': 'user',
      'displayName': 'Demo Operator',
      'email': 'operator@example.invalid',
      'role': 'operator',
      'synthetic': true,
    },
    {
      'id': 'product-demo-coffee',
      'kind': 'product',
      'name': 'Demo Coffee',
      'sku': 'DEMO-COFFEE-001',
      'priceMinor': 25000,
      'currency': 'IDR',
      'synthetic': true,
    },
    {
      'id': 'product-demo-tea',
      'kind': 'product',
      'name': 'Demo Tea',
      'sku': 'DEMO-TEA-001',
      'priceMinor': 18000,
      'currency': 'IDR',
      'synthetic': true,
    },
    {
      'id': 'order-demo-001',
      'kind': 'order',
      'reference': 'DEMO-0001',
      'status': 'completed',
      'totalMinor': 43000,
      'currency': 'IDR',
      'synthetic': true,
    },
  ];

  /// Seeds once. The manifest is written last to detect interrupted seeding.
  Future<bool> seedIfEmpty() async {
    final manifest = _store.read(_manifestKey);
    if (manifest is Map) {
      final version = manifest['schemaVersion'];
      if (version is int && version > schemaVersion) {
        throw StateError(
          'Demo data schema $version is newer than supported $schemaVersion.',
        );
      }
      if (version == schemaVersion && manifest['seedId'] == seedId) {
        return false;
      }
    }

    if (_store.keys.isNotEmpty) {
      await _store.clear();
    }

    for (final fixture in _fixtures) {
      await _store.write('fixture/${fixture['id']}', fixture);
    }

    await _store.write(_manifestKey, {
      'schemaVersion': schemaVersion,
      'seedId': seedId,
      'fixtureCount': _fixtures.length,
    });
    return true;
  }

  /// Clears only the dedicated demo-data box and reseeds it.
  Future<void> reset() async {
    await _store.clear();
    await seedIfEmpty();
  }

  int get fixtureCount => _fixtures.length;
}
