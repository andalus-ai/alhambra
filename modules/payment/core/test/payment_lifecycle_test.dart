import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  PaymentAttempt attempt(PaymentStatus status) => PaymentAttempt(
        id: 'pay_1',
        idempotencyKey: 'checkout_1',
        amount: Money.fromMajorUnits(
          currency: CurrencyCode('IDR'),
          units: BigInt.from(25000),
        ),
        instrumentId: 'instrument_1',
        status: status,
        createdAt: DateTime.utc(2026, 12, 21),
      );

  test('allows an explicit authorization and capture sequence', () {
    final authorized = PaymentLifecycle.transition(
      attempt(PaymentStatus.created),
      PaymentStatus.authorized,
    );
    final captured = PaymentLifecycle.transition(
      authorized,
      PaymentStatus.captured,
    );

    expect(captured.status, PaymentStatus.captured);
    expect(captured.amount, attempt(PaymentStatus.created).amount);
  });

  test('rejects reopening terminal attempts', () {
    for (final terminal in [
      PaymentStatus.refunded,
      PaymentStatus.voided,
      PaymentStatus.failed,
      PaymentStatus.cancelled,
    ]) {
      expect(
        () => PaymentLifecycle.transition(attempt(terminal), PaymentStatus.processing),
        throwsStateError,
      );
    }
  });

  test('does not allow capture before authorization or processing', () {
    expect(
      () => PaymentLifecycle.transition(attempt(PaymentStatus.created), PaymentStatus.captured),
      throwsStateError,
    );
  });

  test('supports partial refund progression', () {
    final partial = PaymentLifecycle.transition(
      attempt(PaymentStatus.captured),
      PaymentStatus.partiallyRefunded,
    );
    final refunded = PaymentLifecycle.transition(partial, PaymentStatus.refunded);
    expect(refunded.status, PaymentStatus.refunded);
  });

  test('terminal status classification is explicit', () {
    expect(PaymentLifecycle.isTerminalStatus(PaymentStatus.cancelled), isTrue);
    expect(PaymentLifecycle.isTerminalStatus(PaymentStatus.processing), isFalse);
  });
}
