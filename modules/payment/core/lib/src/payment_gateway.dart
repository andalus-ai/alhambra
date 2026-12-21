import 'package:ky_money/ky_money.dart';

import 'payment_attempt.dart';
import 'payment_instrument.dart';

/// Command to begin a payment. The idempotency key must be stable across
/// retries of the same logical command and scoped by the trusted host.
final class PaymentRequest {
  const PaymentRequest({
    required this.amount,
    required this.instrument,
    required this.idempotencyKey,
    this.reference,
  })  : assert(idempotencyKey != ''),
        assert(reference == null || reference != '');

  final Money amount;
  final PaymentInstrument instrument;
  final String idempotencyKey;
  final String? reference;
}

/// Port implemented by an optional host adapter (for example, a backend
/// client). The core package intentionally ships no provider SDK or network
/// implementation.
abstract interface class PaymentGateway {
  Future<PaymentAttempt> createAttempt(PaymentRequest request);

  Future<PaymentAttempt> fetchAttempt(String attemptId);

  Future<PaymentAttempt> cancelAttempt(String attemptId);
}
