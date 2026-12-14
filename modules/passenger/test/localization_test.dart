import 'package:alhambra_localization/alhambra_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/localization/app_strings.dart';
import 'package:passenger_app/localization/passenger_localizations.dart';

void main() {
  group('Passenger federated localization catalog', () {
    test('module delegate declares only locales shipped by Passenger', () {
      expect(
        PassengerLocalizations.supportedLocales,
        const [Locale('en'), Locale('id')],
      );
      expect(PassengerLocalizations.delegate.isSupported(const Locale('id')), isTrue);
      expect(PassengerLocalizations.delegate.isSupported(const Locale('fr')), isFalse);
    });

    test('generated Indonesian catalog loads through Flutter delegate', () async {
      final strings = await PassengerLocalizations.delegate.load(const Locale('id'));

      expect(strings, isA<PassengerLocalizationsId>());
      expect(strings.commonContinue, 'Lanjutkan');
      expect(strings.settingsTitle, 'Pengaturan');
    });

    test('legacy keys resolve through generated catalog without copied strings', () {
      expect(translate(AppLocale.en, 'common.continue'), 'Continue');
      expect(translate(AppLocale.id, 'common.continue'), 'Lanjutkan');
      expect(translate(AppLocale.id, 'missing.key'), 'missing.key');
    });

    test('legacy persisted display names migrate to locale codes', () {
      expect(AppLocaleX.fromStoredValue('English'), AppLocale.en);
      expect(AppLocaleX.fromStoredValue('Bahasa Indonesia'), AppLocale.id);
      expect(AppLocaleX.fromStoredValue('id'), AppLocale.id);
      expect(AppLocaleX.fromStoredValue('unknown'), AppLocale.en);
    });

    test('locale identity uses shared BCP 47 locale contracts', () {
      expect(AppLocale.id.locale, const Locale('id'));
      expect(LocaleTag.fromLocale(AppLocale.en.locale).value, 'en');
    });
  });
}
