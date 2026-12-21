import 'package:alhambra_payment_core/alhambra_payment_core.dart';

import 'stripe_payment_backend.dart';
import 'stripe_payment_sheet_presenter.dart';

/// The injected backend returned a session or attempt that does not match the
/// command/query requested by this adapter.
final class StripePaymentBackendContractException implements Exception {
  const StripePaymentBackendContractException(this.message);

  final String message;

  @override
  String toString() => 'StripePaymentBackendContractException: $message';
}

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
    _validateSession(session, request);

    try {
      await _presenter.present(
        paymentIntentClientSecret: session.paymentIntentClientSecret,
        merchantDisplayName: session.merchantDisplayName,
      );
    } on PaymentSheetCancelledException {
      // Dismissing the sheet is not proof that the PaymentIntent was cancelled.
      // Return the backend's authoritative state instead.
    }
    return _fetchExpectedAttempt(session.attempt.id);
  }

  @override
  Future<PaymentAttempt> fetchAttempt(String attemptId) =>
      _fetchExpectedAttempt(attemptId);

  @override
  Future<PaymentAttempt> cancelAttempt(String attemptId) async {
    _requireIdentifier(attemptId, 'attemptId');
    final attempt = await _backend.cancelAttempt(attemptId);
    _validateAttemptIdentity(attempt, attemptId);
    return attempt;
  }

  Future<PaymentAttempt> _fetchExpectedAttempt(String attemptId) async {
    _requireIdentifier(attemptId, 'attemptId');
    final attempt = await _backend.fetchAttempt(attemptId);
    _validateAttemptIdentity(attempt, attemptId);
    return attempt;
  }

  void _validateSession(StripePaymentSession session, PaymentRequest request) {
    _requireIdentifier(session.attempt.id, 'session.attempt.id');
    if (session.attempt.idempotencyKey != request.idempotencyKey) {
      throw const StripePaymentBackendContractException(
        'The created attempt must retain the request idempotency key.',
      );
    }
    if (session.attempt.instrumentId != request.instrument.id) {
      throw const StripePaymentBackendContractException(
        'The created attempt must reference the requested payment instrument.',
      );
    }
    if (session.paymentIntentClientSecret.trim().isEmpty) {
      throw const StripePaymentBackendContractException(
        'The PaymentSheet client secret must be non-empty.',
      );
    }
    if (session.merchantDisplayName.trim().isEmpty) {
      throw const StripePaymentBackendContractException(
        'The merchant display name must be non-empty.',
      );
    }
  }

  void _validateAttemptIdentity(PaymentAttempt attempt, String expectedId) {
    if (attempt.id != expectedId) {
      throw StripePaymentBackendContractException(
        'Backend returned attempt ${attempt.id} for requested attempt $expectedId.',
      );
    }
  }

  void _requireIdentifier(String value, String field) {
    if (value.trim().isEmpty) {
      throw StripePaymentBackendContractException('$field must be non-empty.');
    }
  }
}
