import 'package:alhambra_data_secure/alhambra_data_secure.dart';
import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _storageKey = 'alhambra_numou.native_integration.tenant_envelope';
const _tenantId = 'native-integration-tenant';
const _accessToken = 'alhambra-native-test-access-v2';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('persists the Numou secure tenant envelope', (_) async {
    const secureStore = FlutterSecureStoreAdapter();
    final store = NumouSecureTenantContextStore(
      secureStore: secureStore,
      storageKey: _storageKey,
    );
    const phase = String.fromEnvironment('M9_PHASE', defaultValue: 'write');

    if (phase == 'write') {
      await store.clear();
      await store.activate(
        context: NumouTenantContext(
          tenantId: _tenantId,
          displayName: 'Native integration tenant',
          activatedAt: DateTime.now(),
        ),
        tokens: NumouTokenSet(
          accessToken: 'alhambra-native-test-access-v1',
          refreshToken: 'alhambra-native-test-refresh-v1',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        ),
      );
      await store.write(
        NumouTokenSet(
          accessToken: _accessToken,
          refreshToken: 'alhambra-native-test-refresh-v2',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        ),
      );

      // Recreate the adapter/store in the same process before the process
      // restart phase, proving the data is owned by the native store.
      final reopened = NumouSecureTenantContextStore(
        secureStore: secureStore,
        storageKey: _storageKey,
      );
      expect((await reopened.read())?.accessToken == _accessToken, isTrue);
      expect((await reopened.readContext())?.tenantId == _tenantId, isTrue);
      return;
    }

    if (phase == 'verify') {
      try {
        final reopened = NumouSecureTenantContextStore(
          secureStore: secureStore,
          storageKey: _storageKey,
        );
        expect((await reopened.read())?.accessToken == _accessToken, isTrue);
        expect((await reopened.readContext())?.tenantId == _tenantId, isTrue);
      } finally {
        await store.clear();
      }
      expect(await store.read(), isNull);
      expect(await store.readContext(), isNull);
      return;
    }

    throw StateError('Unsupported M9_PHASE value.');
  });
}
