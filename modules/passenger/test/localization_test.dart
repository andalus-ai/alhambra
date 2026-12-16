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

        expect(strings.localeName, 'id');
        expect(strings.commonContinue, 'Lanjutkan');
        expect(strings.settingsTitle, 'Pengaturan');
        expect(strings.rideChooseTitle, 'Pilih perjalanan');
        expect(strings.rideAvailable, 'Pilihan perjalanan tersedia');
        expect(strings.ridePickupLabel, 'Jemput');
        expect(strings.rideDropoffLabel, 'Tujuan');
        expect(strings.rideFinalFareNote('Standar'), contains('Standar'));
        expect(strings.rideBookSelected('Standar'), 'Pesan Standar');
        expect(strings.historyTitle, 'Riwayat perjalanan');
        expect(strings.bookingConfirm, 'Konfirmasi pemesanan');
        expect(strings.bookingModeSchedule, 'Jadwalkan nanti');
        expect(strings.bookingConfirmFindDriver, 'Konfirmasi & cari pengemudi');
        expect(strings.fareBreakdownTitle, 'Rincian tarif');
        expect(strings.fareDistance, 'Biaya jarak');
        expect(strings.fareSurgeLabel('1.15'), 'Tarif lonjakan (1.15x)');
        expect(strings.fareTotalEstimated, 'Total estimasi tarif');
        expect(strings.historySearchHint, contains('Cari berdasarkan'));
      },
    );

    test('locale identity uses shared BCP 47 locale contracts', () {
      expect(LocaleTag.fromLocale(const Locale('id')).value, 'id');
      expect(LocaleTag.fromLocale(const Locale('en')).value, 'en');
    });
  });
}
