import 'payment_attempt.dart';

/// Pure transition policy for a payment attempt.
///
/// This validates client-side workflow consistency only. A backend must
/// independently enforce the transition against durable, authorized state.
final class PaymentLifecycle {
  const PaymentLifecycle._();

  static const Map<PaymentStatus, Set<PaymentStatus>> _allowed = {
    PaymentStatus.created: {
      PaymentStatus.requiresAction,
      PaymentStatus.processing,
      PaymentStatus.authorized,
      PaymentStatus.failed,
      PaymentStatus.cancelled,
    },
    PaymentStatus.requiresAction: {
      PaymentStatus.processing,
      PaymentStatus.failed,
      PaymentStatus.cancelled,
    },
    PaymentStatus.processing: {
      PaymentStatus.requiresAction,
      PaymentStatus.authorized,
      PaymentStatus.captured,
      PaymentStatus.failed,
      PaymentStatus.cancelled,
    },
    PaymentStatus.authorized: {
      PaymentStatus.captured,
      PaymentStatus.voided,
      PaymentStatus.failed,
    },
    PaymentStatus.captured: {
      PaymentStatus.partiallyRefunded,
      PaymentStatus.refunded,
    },
    PaymentStatus.partiallyRefunded: {
      PaymentStatus.partiallyRefunded,
      PaymentStatus.refunded,
    },
    PaymentStatus.refunded: {},
    PaymentStatus.voided: {},
    PaymentStatus.failed: {},
    PaymentStatus.cancelled: {},
  };

  static bool canTransition(PaymentStatus from, PaymentStatus to) =>
      _allowed[from]!.contains(to);

  static PaymentAttempt transition(
    PaymentAttempt attempt,
    PaymentStatus next,
  ) {
    if (!canTransition(attempt.status, next)) {
      throw StateError(
        'Invalid payment transition: ${attempt.status.name} -> ${next.name}.',
      );
    }
    return attempt.copyWith(status: next);
  }

  static bool get isTerminal =>
      false; // Use isTerminalStatus(status) for an explicit status check.

  static bool isTerminalStatus(PaymentStatus status) => switch (status) {
        PaymentStatus.refunded ||
        PaymentStatus.voided ||
        PaymentStatus.failed ||
        PaymentStatus.cancelled => true,
        _ => false,
      };
}
