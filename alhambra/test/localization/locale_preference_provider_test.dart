import 'package:alhambra/config/translations/app_localizations.dart';
import 'package:alhambra/providers/locale_preference_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Box<dynamic> preferences;

  setUpAll(() async {
    Hive.init('./test/.hive_locale_preferences');
    preferences = await Hive.openBox('alhambra_prefs');
  });

  setUp(() async {
    await preferences.clear();
  });

  tearDownAll(() async {
    await preferences.close();
    await Hive.deleteFromDisk();
  });

  test('defaults to following the system locale', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(localePreferenceProvider).followsSystemLocale,
      isTrue,
    );
  });

  test('persists and restores an explicit supported locale', () async {
    final container = ProviderContainer();
    await container
        .read(localePreferenceProvider.notifier)
        .select(const Locale('id'));
    expect(container.read(localePreferenceProvider).locale, const Locale('id'));
    container.dispose();

    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    expect(restored.read(localePreferenceProvider).locale, const Locale('id'));
  });

  test('unsupported or malformed stored values safely follow system', () async {
    await preferences.put('localization.localePreference.v1', 'zh-Hant');
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      container.read(localePreferenceProvider).followsSystemLocale,
      isTrue,
    );

    await preferences.put('localization.localePreference.v1', 'not_a_locale!');
    container.invalidate(localePreferenceProvider);
    expect(
      container.read(localePreferenceProvider).followsSystemLocale,
      isTrue,
    );
  });

  test('rapid consecutive selections persist the latest choice', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(localePreferenceProvider.notifier);

    final first = controller.select(const Locale('id'));
    final second = controller.select(const Locale('ar'));
    await Future.wait([first, second]);

    expect(container.read(localePreferenceProvider).locale, const Locale('ar'));
    expect(
      preferences.get('localization.localePreference.v1'),
      'ar',
    );
  });

  test('only locales shipped by the host can be selected', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      () => container
          .read(localePreferenceProvider.notifier)
          .select(const Locale('fr')),
      throwsArgumentError,
    );
    expect(AppLocalizations.supportedLocales, contains(const Locale('en')));
  });
}
