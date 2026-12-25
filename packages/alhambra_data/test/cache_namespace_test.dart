import 'package:alhambra_data/alhambra_data.dart';
import 'package:test/test.dart';

void main() {
  group('CacheNamespace', () {
    late MemoryCache backing;

    setUp(() => backing = MemoryCache());

    test('reads and writes are isolated by namespace', () async {
      final tenantA = CacheNamespace(cache: backing, namespace: 'tenant-A');
      final tenantB = CacheNamespace(cache: backing, namespace: 'tenant-B');

      await tenantA.put<String>('profile', 'A');
      await tenantB.put<String>('profile', 'B');

      expect(await tenantA.get<String>('profile'), 'A');
      expect(await tenantB.get<String>('profile'), 'B');
      expect(await backing.get<String>('profile'), isNull);
    });

    test('global keys and namespaced keys cannot collide', () async {
      final scoped = CacheNamespace(cache: backing, namespace: 'tenant-A');

      await backing.put<String>('profile', 'global');
      await scoped.put<String>('profile', 'tenant');

      expect(await backing.get<String>('profile'), 'global');
      expect(await scoped.get<String>('profile'), 'tenant');
    });

    test('clear removes only entries in the selected namespace', () async {
      final tenantA = CacheNamespace(cache: backing, namespace: 'tenant-A');
      final tenantB = CacheNamespace(cache: backing, namespace: 'tenant-B');

      await tenantA.put<String>('profile', 'A');
      await tenantA.put<String>('settings', 'A settings');
      await tenantB.put<String>('profile', 'B');
      await backing.put<String>('global', 'global');

      await tenantA.clear();

      expect(await tenantA.get<String>('profile'), isNull);
      expect(await tenantA.get<String>('settings'), isNull);
      expect(await tenantB.get<String>('profile'), 'B');
      expect(await backing.get<String>('global'), 'global');
    });

    test('remove affects only one key in its namespace', () async {
      final tenantA = CacheNamespace(cache: backing, namespace: 'tenant-A');
      final tenantB = CacheNamespace(cache: backing, namespace: 'tenant-B');

      await tenantA.put<String>('profile', 'A');
      await tenantB.put<String>('profile', 'B');
      await tenantA.remove('profile');

      expect(await tenantA.get<String>('profile'), isNull);
      expect(await tenantB.get<String>('profile'), 'B');
    });

    test('TTL is honored inside a namespace', () async {
      final tenantA = CacheNamespace(cache: backing, namespace: 'tenant-A');
      await tenantA.put<String>(
        'short-lived',
        'value',
        ttl: const Duration(milliseconds: 1),
      );

      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(await tenantA.get<String>('short-lived'), isNull);
    });

    test('rejects empty namespace', () {
      expect(
        () => CacheNamespace(cache: backing, namespace: ''),
        throwsArgumentError,
      );
    });
  });
}
