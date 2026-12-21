import 'package:alhambra_payment_core/alhambra_payment_core.dart';

/// Server-created Stripe PaymentIntent session.
///
/// The client secret is short-lived presentation material. Never persist it,
/// log it, expose it in analytics or substitute a Stripe secret key here.
final class StripePaymentSession {
  const StripePaymentSession({
    required this.attempt,
    required this.paymentIntentClientSecret,
    required this.merchantDisplayName,
  })  : assert(paymentIntentClientSecret != ''),
        assert(merchantDisplayName != '');

  final PaymentAttempt attempt;
  final String paymentIntentClientSecret;
  final String merchantDisplayName;
}

/// Host/backend port for Stripe operations.
///
/// Implementations must authenticate the caller, derive tenant/actor scope
/// from trusted server context, enforce idempotency, create PaymentIntents
/// using server-held credentials, verify webhooks and return authoritative
/// attempt snapshots. Never implement this port with a Stripe secret in Flutter.
abstract interface class StripePaymentBackend {
  Future<StripePaymentSession> createSession(PaymentRequest request);

  Future<PaymentAttempt> fetchAttempt(String attemptId);

  Future<PaymentAttempt> cancelAttempt(String attemptId);
}
