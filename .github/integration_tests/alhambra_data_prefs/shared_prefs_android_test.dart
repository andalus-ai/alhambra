import 'package:alhambra_data_prefs/alhambra_data_prefs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'persists values through the Android SharedPreferences plugin',
    (_) async {
      const key = 'alhambra_data_prefs.integration.native_round_trip';
      final store = await SharedPrefsKeyValueStore.create();

      // Clear only this test's namespaced key before exercising the real plugin.
      await store.remove(key);

      try {
        await store.write(key, 'first-value');
        expect(await store.read(key), 'first-value');

        await store.write(key, 'updated-value');
        expect(await store.read(key), 'updated-value');

        // Recreate the adapter to verify the platform-backed value remains
        // available beyond the original adapter instance.
        final recreatedStore = await SharedPrefsKeyValueStore.create();
        expect(await recreatedStore.read(key), 'updated-value');

        await recreatedStore.remove(key);
        expect(await recreatedStore.read(key), isNull);
      } finally {
        // Keep the emulator application's preference store clean even when
        // an assertion fails.
        await store.remove(key);
      }
    },
  );
}
