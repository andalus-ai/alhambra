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
        expect(strings.bookingScheduledBanner('test'), 'Dijadwalkan pukul test');
        expect(strings.bookingRiderBanner('Ayu', '081234567890'), 'Perjalanan untuk Ayu · 081234567890');
        expect(strings.bookingCorporateBanner('test'), 'Dibebankan ke proyek test');
        expect(strings.bookingRentalBanner(3), 'Sewa dipesan selama 3 jam');
        expect(strings.bookingAirportBanner('test'), 'Memantau penerbangan test untuk waktu penjemputan');
        expect(strings.bookingIntercityBanner('test'), 'Perjalanan antarkota ke test');
        expect(strings.bookingRiderSheetTitle, 'Untuk siapa perjalanan ini?');
        expect(strings.bookingRiderNameHint, 'Nama lengkap');
        expect(strings.bookingRiderPhoneHint, 'Nomor telepon');
        expect(strings.bookingSaveRider, 'Simpan penumpang');
        expect(strings.bookingCorporateSheetTitle, 'Pemesanan korporat');
        expect(strings.bookingProjectCodeHint, 'Kode proyek atau pusat biaya');
        expect(strings.bookingSaveCorporate, 'Simpan & tagihkan ke akun perusahaan');
        expect(strings.bookingAirportSheetTitle, 'Penjemputan bandara');
        expect(strings.bookingFlightNumberHint, 'Nomor penerbangan (mis. GA402)');
        expect(strings.bookingSaveFlight, 'Simpan detail penerbangan');
        expect(strings.bookingIntercitySheetTitle, 'Perjalanan antarkota');
        expect(strings.bookingDestinationCityHint, 'Kota tujuan');
        expect(strings.bookingSaveDestination, 'Simpan kota tujuan');
        expect(strings.bookingRentalSheetTitle, 'Pemesanan sewa');
        expect(strings.bookingRentalDescription, 'Gunakan pengemudi dan kendaraan selama beberapa jam');
        expect(strings.bookingDuration, 'Durasi');
        expect(strings.bookingRentalDuration(3), '3 jam');
        expect(strings.bookingConfirmRental, 'Konfirmasi durasi sewa');
        expect(strings.bookingPromoHint, 'Masukkan kode promo');
        expect(strings.bookingPromoApply, 'Terapkan');
        expect(strings.bookingPaymentCash, 'Tunai');
        expect(strings.bookingPaymentCard, 'Kartu kredit / debit');
        expect(strings.bookingPaymentWallet, 'Dompet');
        expect(strings.bookingPaymentCorporate, 'Akun perusahaan');
        expect(strings.bookingValidationPickup, 'Lokasi penjemputan dalam area layanan');
        expect(strings.bookingValidationDestination, 'Tujuan dalam area layanan');
        expect(strings.bookingValidationDrivers, 'Pengemudi tersedia di sekitar');
        expect(strings.bookingValidationPayment, 'Metode pembayaran terverifikasi');
        expect(strings.rideStatusSearching, 'Mencari pengemudi…');
        expect(strings.rideStatusDriverAssigned, 'Pengemudi ditetapkan');
        expect(strings.rideStatusDriverArriving, 'Pengemudi sedang menuju lokasi');
        expect(strings.rideStatusDriverWaiting, 'Pengemudi telah tiba');
        expect(strings.rideStatusPickedUp, 'Anda telah dijemput');
        expect(strings.rideStatusEnRoute, 'Menuju tujuan');
        expect(strings.rideStatusArrived, 'Anda telah tiba');
        expect(strings.rideStatusCancelled, 'Perjalanan dibatalkan');
        expect(strings.cancellationTitle, 'Batalkan perjalanan ini?');
        expect(strings.cancellationDescription, 'Pilih alasan pembatalan perjalanan Anda.');
        expect(strings.cancellationReasonChangedPlans, 'Rencana saya berubah');
        expect(strings.cancellationReasonDriverDelayed, 'Pengemudi terlalu lama datang');
        expect(strings.cancellationReasonPickupIncorrect, 'Lokasi penjemputan tidak tepat');
        expect(strings.cancellationReasonFareHigh, 'Tarif terlalu mahal');
        expect(strings.cancellationReasonBookedByMistake, 'Saya tidak sengaja memesan');
        expect(strings.cancellationReasonOther, 'Alasan lainnya');
        expect(strings.cancellationConfirm, 'Konfirmasi pembatalan');
        expect(strings.commonKeepRide, 'Lanjutkan perjalanan');
        expect(strings.cancellationCancelRide, 'Batalkan perjalanan');
        expect(strings.cancellationSubmitted, 'Permintaan pembatalan tercatat dalam demo ini.');
        expect(strings.cancellationStatus, 'Dibatalkan');
        expect(strings.cancellationStatusBody, 'Perjalanan ini telah dibatalkan. Anda dapat kembali ke peta untuk memesan perjalanan lain.');
        expect(strings.rideDriverArrivedPickup, 'Pengemudi telah tiba di titik penjemputan');
        expect(strings.rideMapPickup, 'Penjemputan');
        expect(strings.rideMapDriver, 'Pengemudi');
        expect(strings.rideMapDestination, 'Tujuan');
        expect(strings.rideMatchingDescription, 'Mencocokkan Anda dengan pengemudi terdekat berdasarkan rute');
        expect(strings.rideSearchAgain, 'Cari lagi');
        expect(strings.rideExit, 'Keluar');
        expect(strings.rideCancel, 'Batal');
        expect(strings.rideCancelRide, 'Batalkan perjalanan');
        expect(strings.rideStartTrip, 'Mulai perjalanan');
        expect(strings.rideWaitingPickup, 'Menunggu penjemputan');
        expect(strings.rideDriverTrips(3421), '3.421 perjalanan');
        expect(strings.rideEtaMinutes(4), '4 mnt');
        expect(strings.rideEtaAway, 'lagi');
        expect(strings.rideDriverChat, 'Chat');
        expect(strings.rideDriverCall, 'Telepon');
        expect(strings.rideDriverShare, 'Bagikan');
        expect(strings.rideMonitoringLive, 'Langsung');
        expect(strings.rideMonitoringComplete, 'Selesai');
        expect(strings.rideMonitoringInProgress, 'Sedang berlangsung');
        expect(strings.rideMonitoringTripActions, 'Aksi perjalanan');
        expect(strings.rideMonitoringActionSelected('Bagikan'), 'Bagikan dipilih');
        expect(strings.rideMonitoringArrivedMessage, 'Anda telah tiba di tujuan');
        expect(strings.rideMonitoringTrafficMessage, 'Lalu lintas cukup padat · ETA diperbarui otomatis');
        expect(strings.rideMonitoringViewSummary, 'Lihat ringkasan perjalanan');
        expect(strings.rideMonitoringStepPickedUp, 'Dijemput');
        expect(strings.rideMonitoringStepEnRoute, 'Dalam perjalanan');
        expect(strings.rideMonitoringStepArrived, 'Tiba');
        expect(strings.completionReceiptTitle, "Struk perjalanan");
        expect(strings.completionTitle, "Perjalanan selesai");
        expect(strings.completionPastTitle, "Perjalanan telah selesai");
        expect(strings.completionArrivedTitle, "Anda telah tiba!");
        expect(strings.completionThanks('Economy'), 'Terima kasih telah menggunakan Economy');
        expect(strings.completionPickup, "Penjemputan");
        expect(strings.completionDropoff, "Tujuan");
        expect(strings.completionDistance, "Jarak perjalanan");
        expect(strings.completionDuration, "Durasi perjalanan");
        expect(strings.completionPaidWith, "Dibayar dengan");
        expect(strings.completionTotalFare, "Total tarif");
        expect(strings.completionReceipt, "Struk");
        expect(strings.completionInvoice, "Faktur");
        expect(strings.completionReceiptDownloaded, "Struk diunduh ke perangkat Anda");
        expect(strings.completionRateTrip, "Beri rating perjalanan");
        expect(strings.completionDistanceValue('8.4'), '8.4 km');
        expect(strings.completionDurationValue(18), '18 mnt');
        expect(strings.ratingTitle, "Beri rating perjalanan");
        expect(strings.ratingPrompt('Ayu'), 'Bagaimana perjalanan Anda bersama Ayu?');
        expect(strings.ratingCommentHint, "Ceritakan pengalaman Anda lebih lanjut (opsional)");
        expect(strings.ratingAttachPhoto, "Lampirkan foto");
        expect(strings.ratingSubmit, "Kirim rating");
        expect(strings.ratingThanksTitle, "Terima kasih atas masukan Anda!");
        expect(strings.ratingThanksBody, "Rating Anda membantu kami menjaga setiap perjalanan tetap aman dan nyaman.");
        expect(strings.ratingBackHome, "Kembali ke beranda");
        expect(strings.ratingTagGreatDriving, "Mengemudi dengan baik");
        expect(strings.ratingTagCleanVehicle, "Kendaraan bersih");
        expect(strings.ratingTagFriendly, "Ramah");
        expect(strings.ratingTagOnTime, "Tepat waktu");
        expect(strings.ratingTagSafeRide, "Perjalanan aman");
        expect(strings.ratingTagLatePickup, "Penjemputan terlambat");
        expect(strings.ratingTagUnsafeDriving, "Mengemudi tidak aman");
        expect(strings.ratingTagVehicleCleanliness, "Kebersihan kendaraan");
        expect(strings.ratingTagRudeBehavior, "Perilaku tidak sopan");
        expect(strings.ratingTagWrongRoute, "Rute salah");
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
