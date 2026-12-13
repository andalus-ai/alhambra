import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:passenger_app/models/driver_model.dart';
import 'package:passenger_app/providers/booking_provider.dart';
import 'package:passenger_app/providers/ride_options_provider.dart';
import 'package:passenger_app/providers/wallet_provider.dart';
import 'package:passenger_app/localization/app_strings.dart';
import 'package:passenger_app/repositories/payment_gateway_repository.dart';

void main() {
  // Several providers under test (WalletNotifier in particular) touch
  // shared_preferences via a repository's persistence layer. Without a
  // Flutter test binding + mock values, those platform channel calls throw.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('BookingNotifier validation', () {
    late ProviderContainer container;

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    test('BookingMode.now is always valid', () {
      final notifier = container.read(bookingProvider.notifier);
      expect(notifier.isValid, isTrue);
    });

    test('scheduled mode requires a future time', () {
      final notifier = container.read(bookingProvider.notifier);
      notifier.setMode(BookingMode.scheduled);
      expect(notifier.isValid, isFalse);

      notifier.setScheduledTime(DateTime.now().add(const Duration(hours: 1)));
      expect(notifier.isValid, isTrue);
    });

    test('forSomeoneElse mode requires name and phone', () {
      final notifier = container.read(bookingProvider.notifier);
      notifier.setMode(BookingMode.forSomeoneElse);
      expect(notifier.isValid, isFalse);

      notifier.setRiderInfo(name: 'Budi', phone: '+62 812');
      expect(notifier.isValid, isTrue);
    });

    test('corporate mode requires a project code', () {
      final notifier = container.read(bookingProvider.notifier);
      expect(notifier.isValid, isTrue); // starts as `now`
      notifier.setCorporateDetails('');
      expect(notifier.isValid, isFalse);
      notifier.setCorporateDetails('PRJ-001');
      expect(notifier.isValid, isTrue);
      expect(container.read(bookingProvider).paymentMethodId, 'corporate');
    });

    test('rental mode requires a positive duration', () {
      final notifier = container.read(bookingProvider.notifier);
      notifier.setRentalDetails(0);
      expect(notifier.isValid, isFalse);
      notifier.setRentalDetails(4);
      expect(notifier.isValid, isTrue);
    });

    test('airport mode requires a flight number', () {
      final notifier = container.read(bookingProvider.notifier);
      notifier.setAirportDetails('');
      expect(notifier.isValid, isFalse);
      notifier.setAirportDetails('GA402');
      expect(notifier.isValid, isTrue);
    });

    test('intercity mode requires a destination city', () {
      final notifier = container.read(bookingProvider.notifier);
      notifier.setIntercityDetails('');
      expect(notifier.isValid, isFalse);
      notifier.setIntercityDetails('Jakarta');
      expect(notifier.isValid, isTrue);
    });
  });

  group('Fare calculation', () {
    test('fare total reflects surge multiplier applied to the selected option', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(surgeMultiplierProvider.notifier).state = 1.0;
      final baseFare = container.read(fareBreakdownProvider).total;

      container.read(surgeMultiplierProvider.notifier).state = 2.0;
      final surgedFare = container.read(fareBreakdownProvider).total;

      expect(surgedFare, greaterThan(baseFare));
    });

    test('selecting a different ride option changes the fare estimate', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(selectedRideOptionIdProvider.notifier).state = 'economy';
      final economyFare = container.read(fareBreakdownProvider).total;

      container.read(selectedRideOptionIdProvider.notifier).state = 'premium';
      final premiumFare = container.read(fareBreakdownProvider).total;

      expect(premiumFare, greaterThan(economyFare));
    });
  });

  group('WalletNotifier', () {
    test('topUp increases balance and records a transaction', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final initialBalance = container.read(walletProvider).balance;
      await container.read(walletProvider.notifier).topUp(100000);

      final updated = container.read(walletProvider);
      expect(updated.balance, initialBalance + 100000);
      expect(updated.transactions.first.amount, 100000);
    });
  });

  group('Localization', () {
    test('translate falls back to English for missing keys', () {
      expect(translate(AppLocale.id, 'nonexistent.key'), 'nonexistent.key');
    });

    test('translate returns the correct language for a known key', () {
      expect(translate(AppLocale.en, 'common.continue'), 'Continue');
      expect(translate(AppLocale.id, 'common.continue'), 'Lanjutkan');
    });
  });

  group('StripePaymentGatewayRepository without a configured backend', () {
    test('payWithCard fails gracefully instead of throwing', () async {
      final repo = StripePaymentGatewayRepository();
      final result = await repo.payWithCard(100000, currency: 'idr');
      expect(result.outcome, PaymentOutcome.failed);
      expect(result.errorMessage, isNotNull);
    });
  });
}
