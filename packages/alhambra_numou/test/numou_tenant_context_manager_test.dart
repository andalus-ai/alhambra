import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:test/test.dart';

void main() {
  group('NumouTenantContextManager', () {
    late _MemoryTenantContextStore store;
    late NumouTenantContextManager manager;

    setUp(() {
      store = _MemoryTenantContextStore();
      manager = NumouTenantContextManager(store: store);
    });

    test('activates tenant context and its credential together', () async {
      final revision = await manager.beginSwitch();
      final context = _context('tenant-a');
      final tokens = _tokens('tenant-a-token');

      expect(
        await manager.activate(
          switchRevision: revision,
          context: context,
          tenantBoundTokens: tokens,
        ),
        isTrue,
      );

      expect((await manager.currentContext())?.tenantId, 'tenant-a');
      expect((await store.read())?.accessToken, 'tenant-a-token');
    });

    test('switch replaces both context and credential', () async {
      final firstRevision = await manager.beginSwitch();
      await manager.activate(
        switchRevision: firstRevision,
        context: _context('tenant-a'),
        tenantBoundTokens: _tokens('tenant-a-token'),
      );
      final secondRevision = await manager.beginSwitch();
      await manager.activate(
        switchRevision: secondRevision,
        context: _context('tenant-b'),
        tenantBoundTokens: _tokens('tenant-b-token'),
      );

      expect((await manager.currentContext())?.tenantId, 'tenant-b');
      expect((await store.read())?.accessToken, 'tenant-b-token');
    });

    test('a late exchange response cannot restore an older tenant', () async {
      final olderRevision = await manager.beginSwitch();
      final newerRevision = await manager.beginSwitch();

      expect(
        await manager.activate(
          switchRevision: olderRevision,
          context: _context('tenant-a'),
          tenantBoundTokens: _tokens('tenant-a-token'),
        ),
        isFalse,
      );
      expect(
        await manager.activate(
          switchRevision: newerRevision,
          context: _context('tenant-b'),
          tenantBoundTokens: _tokens('tenant-b-token'),
        ),
        isTrue,
      );
      expect((await manager.currentContext())?.tenantId, 'tenant-b');
    });

    test('clear removes context and credentials and invalidates tickets',
        () async {
      final revision = await manager.beginSwitch();
      await manager.activate(
        switchRevision: revision,
        context: _context('tenant-a'),
        tenantBoundTokens: _tokens('tenant-a-token'),
      );

      await manager.clear();

      expect(await manager.currentContext(), isNull);
      expect(await store.read(), isNull);
      expect(await store.readContext(), isNull);
      expect(
        await manager.activate(
          switchRevision: revision,
          context: _context('tenant-stale'),
          tenantBoundTokens: _tokens('tenant-stale-token'),
        ),
        isFalse,
      );
    });

    test('tenant switch invalidates only the previous tenant cache', () async {
      final cache = MemoryCache();
      final lifecycle = NumouTenantCacheLifecycle(cache: cache);
      final wiredManager = NumouTenantContextManager(
        store: store,
        onTenantInvalidated: lifecycle.invalidateTenant,
      );

      final firstRevision = await wiredManager.beginSwitch();
      await wiredManager.activate(
        switchRevision: firstRevision,
        context: _context('tenant-a'),
        tenantBoundTokens: _tokens('tenant-a-token'),
      );
      await cache.put('global', 'keep');
      await cache.putInNamespace('tenant-a', 'catalog', 'remove-a');
      await cache.putInNamespace('tenant-b', 'catalog', 'keep-b');

      final secondRevision = await wiredManager.beginSwitch();

      expect(secondRevision, greaterThan(firstRevision));
      expect(await cache.get<String>('global'), 'keep');
      expect(await cache.getInNamespace<String>('tenant-a', 'catalog'), isNull);
      expect(await cache.getInNamespace<String>('tenant-b', 'catalog'), 'keep-b');
    });

    test('clear invalidates only the active tenant cache namespace', () async {
      final cache = MemoryCache();
      final lifecycle = NumouTenantCacheLifecycle(cache: cache);
      final wiredManager = NumouTenantContextManager(
        store: store,
        onTenantInvalidated: lifecycle.invalidateTenant,
      );
      final revision = await wiredManager.beginSwitch();
      await wiredManager.activate(
        switchRevision: revision,
        context: _context('tenant-a'),
        tenantBoundTokens: _tokens('tenant-a-token'),
      );
      await cache.put('global', 'keep');
      await cache.putInNamespace('tenant-a', 'private', 'remove');
      await cache.putInNamespace('tenant-b', 'private', 'keep');

      await wiredManager.clear();

      expect(await cache.get<String>('global'), 'keep');
      expect(await cache.getInNamespace<String>('tenant-a', 'private'), isNull);
      expect(await cache.getInNamespace<String>('tenant-b', 'private'), 'keep');
    });

    test('cache invalidation failure does not skip credential clearing', () async {
      final wiredManager = NumouTenantContextManager(
        store: store,
        onTenantInvalidated: (_) async => throw StateError('cache unavailable'),
      );
      final revision = await wiredManager.beginSwitch();
      await wiredManager.activate(
        switchRevision: revision,
        context: _context('tenant-a'),
        tenantBoundTokens: _tokens('tenant-a-token'),
      );

      await expectLater(wiredManager.clear(), throwsStateError);

      expect(await store.readContext(), isNull);
      expect(await store.read(), isNull);
    });

    test('does not expose context without a valid access credential', () async {
      await store.activate(
        context: _context('tenant-a'),
        tokens: NumouTokenSet(
          accessToken: 'expired',
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      );

      expect(await manager.currentContext(), isNull);
    });

    test('rejects empty or expired tenant-bound credentials', () async {
      final revision = await manager.beginSwitch();
      expect(
        () => manager.activate(
          switchRevision: revision,
          context: _context('tenant-a'),
          tenantBoundTokens: NumouTokenSet(
            accessToken: ' ',
            expiresAt: DateTime.now().add(const Duration(hours: 1)),
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => manager.activate(
          switchRevision: revision,
          context: _context('tenant-a'),
          tenantBoundTokens: NumouTokenSet(
            accessToken: 'expired',
            expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
          ),
        ),
        throwsArgumentError,
      );
      expect(await manager.currentContext(), isNull);
    });

    test('serializes overlapping activations in invocation order', () async {
      final revision = await manager.beginSwitch();
      final writes = <String>[];
      store.beforeActivate = (context) async {
        writes.add('start:${context.tenantId}');
        await Future<void>.delayed(const Duration(milliseconds: 5));
        writes.add('end:${context.tenantId}');
      };

      final first = manager.activate(
        switchRevision: revision,
        context: _context('tenant-a'),
        tenantBoundTokens: _tokens('tenant-a-token'),
      );
      final second = manager.activate(
        switchRevision: revision,
        context: _context('tenant-b'),
        tenantBoundTokens: _tokens('tenant-b-token'),
      );
      await Future.wait([first, second]);

      expect(writes, [
        'start:tenant-a',
        'end:tenant-a',
        'start:tenant-b',
        'end:tenant-b',
      ]);
      expect((await manager.currentContext())?.tenantId, 'tenant-b');
    });

    test('compare-and-set rejects stale refresh after tenant switch', () async {
      await store.activate(
        context: _context('tenant-a'),
        tokens: _tokens('tenant-a-token'),
      );
      final switched = _tokens('tenant-b-token');
      await store.activate(
        context: _context('tenant-b'),
        tokens: switched,
      );

      final accepted = await store.writeIfCurrent(
        expectedAccessToken: 'tenant-a-token',
        tokens: _tokens('stale-refreshed-token'),
      );

      expect(accepted, isFalse);
      expect((await store.read())?.accessToken, 'tenant-b-token');
      expect((await manager.currentContext())?.tenantId, 'tenant-b');
    });
  });
}

NumouTenantContext _context(String tenantId) => NumouTenantContext(
      tenantId: tenantId,
      displayName: tenantId,
      activatedAt: DateTime.now(),
    );

NumouTokenSet _tokens(String accessToken) => NumouTokenSet(
      accessToken: accessToken,
      refreshToken: '${accessToken}-refresh',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );

final class _MemoryTenantContextStore implements NumouTenantContextStore {
  NumouTenantContext? context;
  NumouTokenSet? tokens;
  Future<void> Function(NumouTenantContext context)? beforeActivate;

  @override
  Future<NumouTenantContext?> readContext() async => context;

  @override
  Future<NumouTokenSet?> read() async => tokens;

  @override
  Future<void> write(NumouTokenSet value) async {
    tokens = value;
  }

  @override
  Future<bool> writeIfCurrent({
    required String expectedAccessToken,
    required NumouTokenSet tokens,
  }) async {
    if (this.tokens?.accessToken != expectedAccessToken) return false;
    this.tokens = tokens;
    return true;
  }

  @override
  Future<void> activate({
    required NumouTenantContext context,
    required NumouTokenSet tokens,
  }) async {
    await beforeActivate?.call(context);
    this.context = context;
    this.tokens = tokens;
  }

  @override
  Future<void> clear() async {
    context = null;
    tokens = null;
  }
}
