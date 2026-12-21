import 'package:alhambra_payment_core/alhambra_payment_core.dart';

import 'stripe_payment_backend.dart';
import 'stripe_payment_sheet_presenter.dart';

/// Implements Payment Core's gateway port using a trusted backend and the
/// optional Stripe PaymentSheet presenter.
///
/// The UI result is never treated as settlement authority. Every return path
/// refreshes the attempt from the backend so only server-reported state is
/// surfaced to the application.
final class StripePaymentGateway implements PaymentGateway {
  const StripePaymentGateway({
    required StripePaymentBackend backend,
    required StripePaymentSheetPresenter presenter,
  })  : _backend = backend,
        _presenter = presenter;

  final StripePaymentBackend _backend;
  final StripePaymentSheetPresenter _presenter;

  @override
  Future<PaymentAttempt> createAttempt(PaymentRequest request) async {
    final session = await _backend.createSession(request);
    try {
      await _presenter.present(
        paymentIntentClientSecret: session.paymentIntentClientSecret,
        merchantDisplayName: session.merchantDisplayName,
      );
    } on PaymentSheetCancelledException {
      // Dismissing the sheet is not proof that the PaymentIntent was cancelled.
      // Return the backend's authoritative state instead.
    }
    return _backend.fetchAttempt(session.attempt.id);
  }

  @override
  Future<PaymentAttempt> fetchAttempt(String attemptId) =>
      _backend.fetchAttempt(attemptId);

  @override
  Future<PaymentAttempt> cancelAttempt(String attemptId) =>
      _backend.cancelAttempt(attemptId);
}
