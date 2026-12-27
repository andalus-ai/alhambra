import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';

import 'demo_data_store.dart';

/// Coordinates host and selected-plugin fixtures in the isolated demo store.
class DemoDataService {
  DemoDataService(
    this._store, {
    Iterable<DemoDataContributor> contributors = const [],
  }) : _contributors = List.unmodifiable(contributors);

  static const int schemaVersion = 2;
  static const String seedId = 'alhambra-demo-v2';
  static const String _manifestKey = '__manifest__';
  static const String _contributorsKey = '__contributors__';

  final DemoDataStore _store;
  final List<DemoDataContributor> _contributors;

  static const List<Map<String, Object>> _hostFixtures = [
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

  Future<bool> seedIfEmpty() async {
    final orderedContributors = _validateContributors(_contributors);
    var changed = false;
    final manifest = _store.read(_manifestKey);

    if (manifest is Map) {
      final version = manifest['schemaVersion'];
      if (version is int && version > schemaVersion) {
        throw StateError(
          'Demo data schema $version is newer than supported $schemaVersion.',
        );
      }
    }

    if (manifest is! Map ||
        manifest['schemaVersion'] != schemaVersion ||
        manifest['seedId'] != seedId) {
      final staleHostKeys =
          _store.keys.where((key) => key.startsWith('fixture/')).toList();
      for (final key in staleHostKeys) {
        await _store.delete(key);
      }
      await _store.delete(_manifestKey);
      for (final fixture in _hostFixtures) {
        await _store.write('fixture/${fixture['id']}', fixture);
      }
      await _store.write(_manifestKey, {
        'schemaVersion': schemaVersion,
        'seedId': seedId,
        'fixtureCount': _hostFixtures.length,
      });
      changed = true;
    }

    final selectedIds = orderedContributors
        .map((contributor) => contributor.demoDataContributorId)
        .toSet();
    final previousIds = _readContributorIds();
    for (final removedId in previousIds.difference(selectedIds)) {
      await _deleteContributorNamespace(removedId);
      changed = true;
    }

    for (final contributor in orderedContributors) {
      changed = await _seedContributor(contributor) || changed;
    }

    await _store.write(_contributorsKey, selectedIds.toList()..sort());
    return changed;
  }

  /// Clears only the dedicated demo-data box and reseeds selected plugins.
  Future<void> reset() async {
    _validateContributors(_contributors);
    await _store.clear();
    await seedIfEmpty();
  }

  int get fixtureCount => _hostFixtures.length;

  Set<String> _readContributorIds() {
    final value = _store.read(_contributorsKey);
    if (value is! List) return {};
    return value.whereType<String>().toSet();
  }

  List<DemoDataContributor> _validateContributors(
    Iterable<DemoDataContributor> contributors,
  ) {
    final result = contributors.toList()
      ..sort(
        (left, right) => left.demoDataContributorId.compareTo(
          right.demoDataContributorId,
        ),
      );
    final ids = <String>{};
    for (final contributor in result) {
      final id = contributor.demoDataContributorId;
      if (!_isValidId(id)) {
        throw ArgumentError.value(
          id,
          'demoDataContributorId',
          'Must be a stable lowercase plugin identifier.',
        );
      }
      if (!ids.add(id)) {
        throw ArgumentError.value(
          id,
          'contributors',
          'Duplicate demo data contributor.',
        );
      }
      if (contributor.demoDataSchemaVersion < 1) {
        throw ArgumentError.value(
          contributor.demoDataSchemaVersion,
          'demoDataSchemaVersion',
          'Must be at least 1.',
        );
      }
      final fixtureIds = <String>{};
      for (final fixture in contributor.demoDataFixtures) {
        if (!_isValidId(fixture.id) || !fixtureIds.add(fixture.id)) {
          throw ArgumentError.value(
            fixture.id,
            'demoDataFixtures',
            'Fixture IDs must be valid and unique within the plugin.',
          );
        }
        if (fixture.data['synthetic'] != true) {
          throw ArgumentError(
            'Demo fixture $id/${fixture.id} must explicitly declare '
            'synthetic: true.',
          );
        }
      }
    }
    return result;
  }

  Future<bool> _seedContributor(DemoDataContributor contributor) async {
    final id = contributor.demoDataContributorId;
    final manifestKey = '__plugin_manifest__/$id';
    final existing = _store.read(manifestKey);
    final version = contributor.demoDataSchemaVersion;

    if (existing is Map) {
      final existingVersion = existing['schemaVersion'];
      if (existingVersion is int && existingVersion > version) {
        throw StateError(
          'Demo contributor $id schema $existingVersion is newer than '
          'supported $version.',
        );
      }
      if (existingVersion == version) return false;
    }

    await _deleteContributorNamespace(id);
    for (final fixture in contributor.demoDataFixtures) {
      await _store.write('plugin/$id/${fixture.id}', fixture.data);
    }
    await _store.write(manifestKey, {
      'schemaVersion': version,
      'fixtureCount': contributor.demoDataFixtures.length,
    });
    return true;
  }

  Future<void> _deleteContributorNamespace(String contributorId) async {
    final prefix = 'plugin/$contributorId/';
    final keys = _store.keys.where((key) => key.startsWith(prefix)).toList();
    for (final key in keys) {
      await _store.delete(key);
    }
    await _store.delete('__plugin_manifest__/$contributorId');
  }

  bool _isValidId(String value) =>
      RegExp(r'^[a-z][a-z0-9]*(?:[._-][a-z0-9]+)*$').hasMatch(value);
}
