import 'package:flutter_stripe/flutter_stripe.dart';

/// Outcome of a real payment attempt — deliberately distinct from a simple
/// bool so the UI can tell "user cancelled" apart from "card was declined".
enum PaymentOutcome { success, cancelled, failed }

class PaymentResult {
  final PaymentOutcome outcome;
  final String? errorMessage;
  const PaymentResult(this.outcome, {this.errorMessage});
}

/// Abstracts "charge a real card for this amount" away from the UI. A real
/// deployment needs a backend endpoint that creates a Stripe PaymentIntent
/// and returns its `client_secret` — Stripe's SDK deliberately never lets a
/// client app create PaymentIntents directly (that requires your secret
/// key, which must never ship in the app).
abstract class PaymentGatewayRepository {
  Future<PaymentResult> payWithCard(double amountInSmallestUnit, {required String currency});
}

/// Real `flutter_stripe` integration — everything here is genuine Stripe
/// SDK usage (`initPaymentSheet` + `presentPaymentSheet`), not simulated.
/// What's missing is only [_fetchClientSecretFromYourBackend], which has to
/// live on a real server since it needs your Stripe *secret* key.
///
/// ## Setup required before this works
/// 1. `Stripe.publishableKey = 'pk_test_...'` once, early in `main()` (see
///    the commented example in this file).
/// 2. A backend endpoint (e.g. `POST /payments/create-intent`) that creates
///    a PaymentIntent server-side with your Stripe *secret* key and returns
///    `{"clientSecret": "..."}`. Point [_backendBaseUrl] at it.
/// 3. Android: `minSdkVersion 21` in `android/app/build.gradle`.
/// 4. iOS: enable the Stripe URL scheme / Apple Pay merchant ID per
///    Stripe's Flutter setup docs if you want Apple Pay in the sheet too.
class StripePaymentGatewayRepository implements PaymentGatewayRepository {
  static const _backendBaseUrl = 'https://your-backend.example.com'; // TODO: point at your real backend

  @override
  Future<PaymentResult> payWithCard(double amountInSmallestUnit, {required String currency = 'idr'}) async {
    try {
      final clientSecret = await _fetchClientSecretFromYourBackend(amountInSmallestUnit, currency);

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Passenger App',
          style: ThemeMode.system,
        ),
      );

      await Stripe.instance.presentPaymentSheet();
      return const PaymentResult(PaymentOutcome.success);
    } on StripeException catch (e) {
      final isCancellation = e.error.code == FailureCode.Canceled;
      return PaymentResult(
        isCancellation ? PaymentOutcome.cancelled : PaymentOutcome.failed,
        errorMessage: e.error.localizedMessage,
      );
    } catch (e) {
      return PaymentResult(PaymentOutcome.failed, errorMessage: e.toString());
    }
  }

  /// Calls your real backend to create a PaymentIntent. This is a stub —
  /// there is no real server behind [_backendBaseUrl] in this project — but
  /// the shape is exactly what a real implementation looks like:
  /// ```dart
  /// final response = await Dio().post('$_backendBaseUrl/payments/create-intent',
  ///   data: {'amount': amountInSmallestUnit, 'currency': currency});
  /// return response.data['clientSecret'] as String;
  /// ```
  Future<String> _fetchClientSecretFromYourBackend(double amount, String currency) async {
    throw UnimplementedError(
      'Point _fetchClientSecretFromYourBackend at a real backend endpoint that creates a '
      'Stripe PaymentIntent server-side. See the class doc comment for the exact shape.',
    );
  }
}
