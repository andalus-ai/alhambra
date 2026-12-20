import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:test/test.dart';

void main() {
  group('NumouSecureTenantContextStore', () {
    late InMemorySecureStore secureStore;
    late NumouSecureTenantContextStore store;

    setUp(() {
      secureStore = InMemorySecureStore();
      store = NumouSecureTenantContextStore(secureStore: secureStore);
    });

    NumouTokenSet tokens(
      String access, {
      String? refresh,
      Duration expiresIn = const Duration(hours: 1),
    }) =>
        NumouTokenSet(
          accessToken: access,
          refreshToken: refresh,
          expiresAt: DateTime.now().add(expiresIn),
        );

    NumouTenantContext context(String tenantId) => NumouTenantContext(
          tenantId: tenantId,
          displayName: 'Tenant $tenantId',
          activatedAt: DateTime.now(),
        );

    test('stores tenant metadata and credentials as one secure record',
        () async {
      await store.activate(
        context: context('tenant-a'),
        tokens: tokens('access-a', refresh: 'refresh-a'),
      );

      expect((await store.readContext())?.tenantId, 'tenant-a');
      expect((await store.read())?.accessToken, 'access-a');
      expect((await store.read())?.refreshToken, 'refresh-a');
      expect(secureStore.read('alhambra.numou.active_tenant.v1'),
          completion(isNotNull));
    });

    test('refresh write preserves the active tenant context', () async {
      await store.activate(
        context: context('tenant-a'),
        tokens('access-a', refresh: 'refresh-a'),
      );

      await store.write(tokens('access-a2', refresh: 'refresh-a2'));

      expect((await store.readContext())?.tenantId, 'tenant-a');
      expect((await store.read())?.accessToken, 'access-a2');
    });

    test('compare-and-set rejects a refresh from an old credential', () async {
      await store.activate(
        context: context('tenant-a'),
        tokens('access-a', refresh: 'refresh-a'),
      );

      final replaced = await store.writeIfCurrent(
        expectedAccessToken: 'old-access',
        tokens: tokens('stale-refresh'),
      );

      expect(replaced, isFalse);
      expect((await store.read())?.accessToken, 'access-a');
    });

    test('compare-and-set updates only the matching credential', () async {
      await store.activate(
        context: context('tenant-a'),
        tokens('access-a', refresh: 'refresh-a'),
      );

      final replaced = await store.writeIfCurrent(
        expectedAccessToken: 'access-a',
        tokens('access-a2', refresh: 'refresh-a2'),
      );

      expect(replaced, isTrue);
      expect((await store.read())?.accessToken, 'access-a2');
      expect((await store.readContext())?.tenantId, 'tenant-a');
    });

    test('clear removes tenant metadata and credentials together', () async {
      await store.activate(
        context: context('tenant-a'),
        tokens('access-a', refresh: 'refresh-a'),
      );

      await store.clear();

      expect(await store.readContext(), isNull);
      expect(await store.read(), isNull);
      expect(await secureStore.read('alhambra.numou.active_tenant.v1'), isNull);
    });

    test('tenant activation replaces old metadata and credentials together',
        () async {
      await store.activate(
        context: context('tenant-a'),
        tokens('access-a'),
      );
      await store.activate(
        context: context('tenant-b'),
        tokens('access-b'),
      );

      expect((await store.readContext())?.tenantId, 'tenant-b');
      expect((await store.read())?.accessToken, 'access-b');
    });

    test('malformed secure record fails closed', () async {
      await secureStore.write('alhambra.numou.active_tenant.v1', '{broken');

      await expectLater(store.read(), throwsFormatException);
      await expectLater(store.readContext(), throwsFormatException);
    });

    test('serialized operations prevent a stale CAS from racing activation',
        () async {
      await store.activate(
        context: context('tenant-a'),
        tokens('access-a'),
      );

      final oldRefresh = store.writeIfCurrent(
        expectedAccessToken: 'access-a',
        tokens: tokens('refreshed-a'),
      );
      final switchActivation = store.activate(
        context: context('tenant-b'),
        tokens('access-b'),
      );

      expect(await oldRefresh, isTrue);
      await switchActivation;
      expect((await store.readContext())?.tenantId, 'tenant-b');
      expect((await store.read())?.accessToken, 'access-b');
    });
  });
}
