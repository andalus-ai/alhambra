import 'package:alhambra_localization/alhambra_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/localization/passenger_localizations.dart';

void main() {
  group('Passenger federated localization catalog', () {
    test('module delegate declares only locales shipped by Passenger', () {
      expect(
        PassengerLocalizations.supportedLocales,
        const [Locale('en'), Locale('id')],
      );
      expect(
        PassengerLocalizations.delegate.isSupported(const Locale('id')),
        isTrue,
      );
      expect(
        PassengerLocalizations.delegate.isSupported(const Locale('fr')),
        isFalse,
      );
    });

    test(
      'generated Indonesian catalog loads through Flutter delegate',
      () async {
        final strings = await PassengerLocalizations.delegate.load(
          const Locale('id'),
        );

        expect(strings, isA<PassengerLocalizationsId>());
        expect(strings.commonContinue, 'Lanjutkan');
        expect(strings.settingsTitle, 'Pengaturan');
      },
    );

    test('locale identity uses shared BCP 47 locale contracts', () {
      expect(LocaleTag.fromLocale(const Locale('id')).value, 'id');
      expect(LocaleTag.fromLocale(const Locale('en')).value, 'en');
    });
  });
}
