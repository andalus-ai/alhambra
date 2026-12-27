import 'dart:io';
import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:test/test.dart';

Future<Sqlite3Database> _openMemoryDb() async {
  final db = Sqlite3Database.memory();
  await db.open();
  return db;
}

void main() {
  group('Sqlite3Cache', () {
    late Sqlite3Database db;
    late Sqlite3Cache cache;
    setUp(() async {
      db = await _openMemoryDb();
      cache = Sqlite3Cache(db, codec: const JsonCacheValueCodec());
      await cache.init();
    });
    tearDown(() => db.close());

    test('round-trips supported JSON values', () async {
      await cache.put('string', 'hello');
      await cache.put('number', 42);
      await cache.put('map', {'enabled': true, 'items': [1, 'two']});
      expect(await cache.get<String>('string'), 'hello');
      expect(await cache.get<int>('number'), 42);
      expect(await cache.get<Map>('map'), {
        'enabled': true, 'items': [1, 'two'],
      });
    });

    test('isolates namespaces and global entries', () async {
      await cache.put('same', 'global');
      await cache.putInNamespace('org-A', 'same', 'A');
      await cache.putInNamespace('org-B', 'same', 'B');
      expect(await cache.get<String>('same'), 'global');
      expect(await cache.getInNamespace<String>('org-A', 'same'), 'A');
      expect(await cache.getInNamespace<String>('org-B', 'same'), 'B');
    });

    test('namespace clear leaves other scopes intact', () async {
      await cache.put('key', 'global');
      await cache.putInNamespace('org-A', 'key', 'A');
      await cache.putInNamespace('org-B', 'key', 'B');
      await cache.clearNamespace('org-A');
      expect(await cache.get<String>('key'), 'global');
      expect(await cache.getInNamespace<String>('org-A', 'key'), isNull);
      expect(await cache.getInNamespace<String>('org-B', 'key'), 'B');
    });

    test('tenant IDs with delimiters do not collide', () async {
      await cache.putInNamespace('a/b:%', 'key', 'first');
      await cache.putInNamespace('a', 'key', 'second');
      expect(await cache.getInNamespace<String>('a/b:%', 'key'), 'first');
      expect(await cache.getInNamespace<String>('a', 'key'), 'second');
    });

    test('remove affects only the requested scope', () async {
      await cache.put('key', 'global');
      await cache.putInNamespace('org-A', 'key', 'tenant');
      await cache.removeInNamespace('org-A', 'key');
      expect(await cache.get<String>('key'), 'global');
      expect(await cache.getInNamespace<String>('org-A', 'key'), isNull);
    });

    test('expired entries are removed on read', () async {
      await cache.put('expired', 'value', ttl: const Duration(milliseconds: 1));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(await cache.get<String>('expired'), isNull);
      final rows = await db.query(
        "SELECT COUNT(*) AS count FROM alhambra_cache_entries "
        "WHERE cache_key = 'expired'",
      );
      expect(rows.single['count'], 0);
    });

    test('zero and negative TTL expire immediately', () async {
      await cache.put('zero', 'value', ttl: Duration.zero);
      await cache.put('negative', 'value', ttl: const Duration(seconds: -1));
      expect(await cache.get<String>('zero'), isNull);
      expect(await cache.get<String>('negative'), isNull);
    });

    test('codec failure does not overwrite existing entry', () async {
      await cache.put('key', 'original');
      await expectLater(cache.put('key', Object()),
          throwsA(anything));
      expect(await cache.get<String>('key'), 'original');
    });

    test('CacheNamespace clear is scoped on the SQLite adapter', () async {
      final tenantCache = CacheNamespace(cache: cache, namespace: 'org-A');
      await tenantCache.put('catalog', {'item': 1});
      await cache.put('global', 'keep');
      await cache.putInNamespace('org-B', 'catalog', {'item': 2});

      await tenantCache.clear();

      expect(await tenantCache.get<Map>('catalog'), isNull);
      expect(await cache.get<String>('global'), 'keep');
      expect(await cache.getInNamespace<Map>('org-B', 'catalog'),
          {'item': 2});
    });

    test('empty namespace is rejected', () async {
      await expectLater(cache.putInNamespace('', 'key', 'value'),
          throwsArgumentError);
    });

    test('global clear removes all namespaces', () async {
      await cache.put('global', 'value');
      await cache.putInNamespace('org-A', 'tenant', 'value');
      await cache.clear();
      expect(await cache.get<String>('global'), isNull);
      expect(await cache.getInNamespace<String>('org-A', 'tenant'), isNull);
    });
  });

  test('persists entries across database reopen', () async {
    final directory = await Directory.systemTemp.createTemp('alhambra-cache-');
    final path = directory.path + '/cache.db';
    try {
      final firstDb = Sqlite3Database(path);
      await firstDb.open();
      final firstCache = Sqlite3Cache(firstDb,
          codec: const JsonCacheValueCodec());
      await firstCache.init();
      await firstCache.putInNamespace('org-A', 'session-data',
          {'version': 3, 'active': true});
      await firstDb.close();

      final reopenedDb = Sqlite3Database(path);
      await reopenedDb.open();
      try {
        final reopenedCache = Sqlite3Cache(reopenedDb,
            codec: const JsonCacheValueCodec());
        await reopenedCache.init();
        expect(await reopenedCache.getInNamespace<Map>(
            'org-A', 'session-data'), {'version': 3, 'active': true});
      } finally {
        await reopenedDb.close();
      }
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
