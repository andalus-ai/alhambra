import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

/// Thrown when the customer dismisses the Stripe PaymentSheet.
final class PaymentSheetCancelledException implements Exception {
  const PaymentSheetCancelledException();
}

/// Presentation-only port so the gateway can be tested without platform
/// channels and hosts can supply a custom PaymentSheet presentation strategy.
abstract interface class StripePaymentSheetPresenter {
  Future<void> present({
    required String paymentIntentClientSecret,
    required String merchantDisplayName,
  });
}

/// Default presenter backed by the optional `flutter_stripe` plugin.
///
/// Configure Stripe's publishable key once in the host before using this
/// presenter. No secret key belongs in this package or the Flutter app.
final class FlutterStripePaymentSheetPresenter
    implements StripePaymentSheetPresenter {
  const FlutterStripePaymentSheetPresenter();

  @override
  Future<void> present({
    required String paymentIntentClientSecret,
    required String merchantDisplayName,
  }) async {
    try {
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: paymentIntentClientSecret,
          merchantDisplayName: merchantDisplayName,
          style: ThemeMode.system,
        ),
      );
      await Stripe.instance.presentPaymentSheet();
    } on StripeException catch (error) {
      if (error.error.code == FailureCode.Canceled) {
        throw const PaymentSheetCancelledException();
      }
      rethrow;
    }
  }
}
