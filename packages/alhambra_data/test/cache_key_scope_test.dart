import 'package:alhambra_data/alhambra_data.dart';
import 'package:test/test.dart';

void main() {
  group('CacheKeyScope', () {
    late MemoryCache backing;
    late CacheNamespace tenant;

    setUp(() {
      backing = MemoryCache();
      tenant = CacheNamespace(cache: backing, namespace: 'tenant-a');
    });

    test('isolates owners inside one tenant namespace', () async {
      final catalog = CacheKeyScope(cache: tenant, scope: 'commerce.catalog');
      final crm = CacheKeyScope(cache: tenant, scope: 'crm.contacts');
      await catalog.put<String>('42', 'catalog-item');
      await crm.put<String>('42', 'crm-contact');
      expect(await catalog.get<String>('42'), 'catalog-item');
      expect(await crm.get<String>('42'), 'crm-contact');
    });

    test('scope and key delimiters cannot alias another pair', () async {
      final first = CacheKeyScope(cache: tenant, scope: 'a:b');
      final second = CacheKeyScope(cache: tenant, scope: 'a');
      await first.put<String>('c', 'first');
      await second.put<String>('b:c', 'second');
      expect(await first.get<String>('c'), 'first');
      expect(await second.get<String>('b:c'), 'second');
    });

    test('remove affects only the selected owner key', () async {
      final first = CacheKeyScope(cache: tenant, scope: 'module-a');
      final second = CacheKeyScope(cache: tenant, scope: 'module-b');
      await first.put<String>('shared', 'a');
      await second.put<String>('shared', 'b');
      await first.remove('shared');
      expect(await first.get<String>('shared'), isNull);
      expect(await second.get<String>('shared'), 'b');
    });

    test('tenant namespace clear invalidates every owner', () async {
      final first = CacheKeyScope(cache: tenant, scope: 'module-a');
      final second = CacheKeyScope(cache: tenant, scope: 'module-b');
      await first.put<String>('value', 'a');
      await second.put<String>('value', 'b');
      await tenant.clear();
      expect(await first.get<String>('value'), isNull);
      expect(await second.get<String>('value'), isNull);
    });

    test('supports nested owner scopes without key aliasing', () async {
      final parent = CacheKeyScope(cache: tenant, scope: 'module');
      final childA = CacheKeyScope(cache: parent, scope: 'feature-a');
      final childB = CacheKeyScope(cache: parent, scope: 'feature-b');
      await childA.put<String>('state', 'a');
      await childB.put<String>('state', 'b');
      expect(await childA.get<String>('state'), 'a');
      expect(await childB.get<String>('state'), 'b');
    });

    test('TTL is forwarded to the backing cache', () async {
      final scoped = CacheKeyScope(cache: tenant, scope: 'module');
      await scoped.put<String>(
        'ephemeral',
        'value',
        ttl: const Duration(milliseconds: 1),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(await scoped.get<String>('ephemeral'), isNull);
    });

    test('rejects a blank owner scope', () {
      expect(
        () => CacheKeyScope(cache: tenant, scope: '  '),
        throwsArgumentError,
      );
    });
  });
}
