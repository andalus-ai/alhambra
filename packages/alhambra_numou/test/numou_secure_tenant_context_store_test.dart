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
        tokens: tokens('access-a', refresh: 'refresh-a'),
      );

      await store.write(tokens('access-a2', refresh: 'refresh-a2'));

      expect((await store.readContext())?.tenantId, 'tenant-a');
      expect((await store.read())?.accessToken, 'access-a2');
    });

    test('compare-and-set rejects a refresh from an old credential', () async {
      await store.activate(
        context: context('tenant-a'),
        tokens: tokens('access-a', refresh: 'refresh-a'),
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
        tokens: tokens('access-a', refresh: 'refresh-a'),
      );

      final replaced = await store.writeIfCurrent(
        expectedAccessToken: 'access-a',
        tokens: tokens('access-a2', refresh: 'refresh-a2'),
      );

      expect(replaced, isTrue);
      expect((await store.read())?.accessToken, 'access-a2');
      expect((await store.readContext())?.tenantId, 'tenant-a');
    });

    test('clear removes tenant metadata and credentials together', () async {
      await store.activate(
        context: context('tenant-a'),
        tokens: tokens('access-a', refresh: 'refresh-a'),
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
        tokens: tokens('access-a'),
      );
      await store.activate(
        context: context('tenant-b'),
        tokens: tokens('access-b'),
      );

      expect((await store.readContext())?.tenantId, 'tenant-b');
      expect((await store.read())?.accessToken, 'access-b');
    });

    test('malformed secure record fails closed', () async {
      await secureStore.write('alhambra.numou.active_tenant.v1', '{broken');

      await expectLater(store.read(), throwsFormatException);
      await expectLater(store.readContext(), throwsFormatException);
    });


    test('unsupported envelope version fails closed without deleting data',
        () async {
      const raw = '{"version":2,"context":null,"tokens":{}}';
      await secureStore.write('alhambra.numou.active_tenant.v1', raw);

      await expectLater(store.read(), throwsFormatException);
      expect(
        await secureStore.read('alhambra.numou.active_tenant.v1'),
        raw,
      );
    });

    test('missing token fields fail closed without deleting data', () async {
      const raw = '{"version":1,"context":null,"tokens":{"accessToken":"test"}}';
      await secureStore.write('alhambra.numou.active_tenant.v1', raw);

      await expectLater(store.read(), throwsFormatException);
      expect(
        await secureStore.read('alhambra.numou.active_tenant.v1'),
        raw,
      );
    });

    test('invalid expiry fails closed without deleting data', () async {
      const raw = '{"version":1,"context":null,"tokens":{"accessToken":"test","refreshToken":null,"tokenType":"Bearer","expiresAt":"not-a-date"}}';
      await secureStore.write('alhambra.numou.active_tenant.v1', raw);

      await expectLater(store.read(), throwsFormatException);
      expect(
        await secureStore.read('alhambra.numou.active_tenant.v1'),
        raw,
      );
    });

    test('invalid tenant metadata fails closed without deleting data',
        () async {
      const raw = '{"version":1,"context":{"tenantId":"","activatedAt":"2026-01-01T00:00:00.000Z","displayName":null},"tokens":{"accessToken":"test","refreshToken":null,"tokenType":"Bearer","expiresAt":"2027-01-01T00:00:00.000Z"}}';
      await secureStore.write('alhambra.numou.active_tenant.v1', raw);

      await expectLater(store.readContext(), throwsFormatException);
      expect(
        await secureStore.read('alhambra.numou.active_tenant.v1'),
        raw,
      );
    });

    test('serializes operations in invocation order around activation',
        () async {
      await store.activate(
        context: context('tenant-a'),
        tokens: tokens('access-a'),
      );

      final oldRefresh = store.writeIfCurrent(
        expectedAccessToken: 'access-a',
        tokens: tokens('refreshed-a'),
      );
      final switchActivation = store.activate(
        context: context('tenant-b'),
        tokens: tokens('access-b'),
      );

      expect(await oldRefresh, isTrue);
      await switchActivation;
      expect((await store.readContext())?.tenantId, 'tenant-b');
      expect((await store.read())?.accessToken, 'access-b');
    });

    test('late old-tenant refresh is rejected after new tenant activation',
        () async {
      await store.activate(
        context: context('tenant-a'),
        tokens: tokens('access-a', refresh: 'refresh-a'),
      );

      final activation = store.activate(
        context: context('tenant-b'),
        tokens: tokens('access-b', refresh: 'refresh-b'),
      );
      final staleRefresh = store.writeIfCurrent(
        expectedAccessToken: 'access-a',
        tokens: tokens('stale-access-a'),
      );

      await activation;
      expect(await staleRefresh, isFalse);
      expect((await store.readContext())?.tenantId, 'tenant-b');
      expect((await store.read())?.accessToken, 'access-b');
    });

    test('late refresh is rejected after sign-out clears the record', () async {
      await store.activate(
        context: context('tenant-a'),
        tokens: tokens('access-a', refresh: 'refresh-a'),
      );

      final signOut = store.clear();
      final staleRefresh = store.writeIfCurrent(
        expectedAccessToken: 'access-a',
        tokens: tokens('late-access-a'),
      );

      await signOut;
      expect(await staleRefresh, isFalse);
      expect(await store.readContext(), isNull);
      expect(await store.read(), isNull);
    });
  });
}
