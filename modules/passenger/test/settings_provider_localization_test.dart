import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/providers/settings_provider.dart';

void main() {
  group('SettingsNotifier locale persistence', () {
    test('normalizes legacy display names to locale codes', () async {
      final restore = Completer<Map<String, dynamic>?>();
      final notifier = SettingsNotifier(
        loadSettings: () => restore.future,
        saveSettings: (_) async {},
      );
      addTearDown(notifier.dispose);

      restore.complete({'language': 'Bahasa Indonesia'});
      await Future<void>.delayed(Duration.zero);

      expect(notifier.state.language, 'id');
    });

    test(
      'early user edits win over asynchronous restore without losing other settings',
      () async {
          final restore = Completer<Map<String, dynamic>?>();
        final notifier = SettingsNotifier(
          loadSettings: () => restore.future,
          saveSettings: (_) async {},
        );
        addTearDown(notifier.dispose);

        notifier.setLanguage('id');
        notifier.toggleDarkMode(true);

        restore.complete({
          'language': 'English',
          'darkMode': false,
          'notificationsEnabled': false,
          'preferredVehicleType': 'Premium',
        });
        await Future<void>.delayed(Duration.zero);

        expect(notifier.state.language, 'id');
        expect(notifier.state.darkMode, isTrue);
        expect(notifier.state.notificationsEnabled, isFalse);
        expect(notifier.state.preferredVehicleType, 'Premium');
      },
    );

    test('writes normalized language codes', () async {
      final restore = Completer<Map<String, dynamic>?>();
      Map<String, dynamic>? persisted;
      final notifier = SettingsNotifier(
        loadSettings: () => restore.future,
        saveSettings: (value) async {
          persisted = value;
        },
      );
      addTearDown(notifier.dispose);

      notifier.setLanguage('Bahasa Indonesia');

      expect(notifier.state.language, 'id');
      expect(persisted?['language'], 'id');
      restore.complete(null);
    });
  });
}
