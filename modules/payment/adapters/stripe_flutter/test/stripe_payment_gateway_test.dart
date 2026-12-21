import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import 'package:alhambra_payment_stripe_flutter/alhambra_payment_stripe_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_money/ky_money.dart';

class _FakeBackend implements StripePaymentBackend {
  _FakeBackend(this.authoritativeAttempt);

  PaymentAttempt authoritativeAttempt;
  PaymentRequest? receivedRequest;
  int fetchCount = 0;
  String? returnedAttemptId;
  String? returnedClientSecret;

  @override
  Future<StripePaymentSession> createSession(PaymentRequest request) async {
    receivedRequest = request;
    return StripePaymentSession(
      attempt: authoritativeAttempt,
      paymentIntentClientSecret:
          returnedClientSecret ?? 'pi_client_secret_ephemeral',
      merchantDisplayName: 'Test Merchant',
    );
  }

  @override
  Future<PaymentAttempt> fetchAttempt(String attemptId) async {
    fetchCount++;
    if (returnedAttemptId != null) {
      return PaymentAttempt(
        id: returnedAttemptId!,
        idempotencyKey: authoritativeAttempt.idempotencyKey,
        amount: authoritativeAttempt.amount,
        instrumentId: authoritativeAttempt.instrumentId,
        status: authoritativeAttempt.status,
        createdAt: authoritativeAttempt.createdAt,
      );
    }
    return authoritativeAttempt;
  }

  @override
  Future<PaymentAttempt> cancelAttempt(String attemptId) async {
    authoritativeAttempt = PaymentLifecycle.transition(
      authoritativeAttempt,
      PaymentStatus.cancelled,
    );
    return authoritativeAttempt;
  }
}

class _FakePresenter implements StripePaymentSheetPresenter {
  _FakePresenter({this.cancel = false});

  final bool cancel;
  String? receivedClientSecret;

  @override
  Future<void> present({
    required String paymentIntentClientSecret,
    required String merchantDisplayName,
  }) async {
    receivedClientSecret = paymentIntentClientSecret;
    if (cancel) throw const PaymentSheetCancelledException();
  }
}

PaymentAttempt _attempt(
  PaymentStatus status, {
  String idempotencyKey = 'checkout_1',
  String instrumentId = 'instrument_1',
}) =>
    PaymentAttempt(
      id: 'attempt_1',
      idempotencyKey: idempotencyKey,
      amount: Money.fromMajorUnits(
        currency: CurrencyCode('IDR'),
        units: BigInt.from(100000),
      ),
      instrumentId: instrumentId,
      status: status,
      createdAt: DateTime.utc(2026, 12, 21),
    );

void main() {
  const instrument = PaymentInstrument(
    id: 'instrument_1',
    type: PaymentInstrumentType.card,
    displayName: 'Visa ending 4821',
    provider: 'stripe',
    providerReference: 'backend-token-ref',
    lastFour: '4821',
  );

  test('refreshes authoritative backend state after PaymentSheet success', () async {
    final backend = _FakeBackend(_attempt(PaymentStatus.captured));
    final presenter = _FakePresenter();
    final gateway = StripePaymentGateway(
      backend: backend,
      presenter: presenter,
    );
    final request = PaymentRequest(
      amount: _attempt(PaymentStatus.created).amount,
      instrument: instrument,
      idempotencyKey: 'checkout_1',
    );

    final result = await gateway.createAttempt(request);

    expect(result.status, PaymentStatus.captured);
    expect(backend.receivedRequest?.idempotencyKey, 'checkout_1');
    expect(presenter.receivedClientSecret, 'pi_client_secret_ephemeral');
    expect(backend.fetchCount, 1);
  });

  test('refreshes backend state when customer dismisses PaymentSheet', () async {
    final backend = _FakeBackend(
      _attempt(
        PaymentStatus.requiresAction,
        idempotencyKey: 'checkout_2',
      ),
    );
    final presenter = _FakePresenter(cancel: true);
    final gateway = StripePaymentGateway(
      backend: backend,
      presenter: presenter,
    );

    final result = await gateway.createAttempt(
      PaymentRequest(
        amount: _attempt(PaymentStatus.created).amount,
        instrument: instrument,
        idempotencyKey: 'checkout_2',
      ),
    );

    expect(result.status, PaymentStatus.requiresAction);
    expect(backend.fetchCount, 1);
  });

  test('delegates explicit cancellation to backend authority', () async {
    final backend = _FakeBackend(_attempt(PaymentStatus.processing));
    final gateway = StripePaymentGateway(
      backend: backend,
      presenter: _FakePresenter(),
    );

    final result = await gateway.cancelAttempt('attempt_1');

    expect(result.status, PaymentStatus.cancelled);
  });

  test('rejects a session whose idempotency key differs from the request', () async {
    final backend = _FakeBackend(_attempt(PaymentStatus.created));
    final gateway = StripePaymentGateway(
      backend: backend,
      presenter: _FakePresenter(),
    );

    await expectLater(
      gateway.createAttempt(
        PaymentRequest(
          amount: _attempt(PaymentStatus.created).amount,
          instrument: instrument,
          idempotencyKey: 'different_checkout',
        ),
      ),
      throwsA(isA<StripePaymentBackendContractException>()),
    );
  });

  test('rejects a session for a different instrument', () async {
    final backend = _FakeBackend(
      _attempt(PaymentStatus.created, instrumentId: 'instrument_other'),
    );
    final gateway = StripePaymentGateway(
      backend: backend,
      presenter: _FakePresenter(),
    );

    await expectLater(
      gateway.createAttempt(
        PaymentRequest(
          amount: _attempt(PaymentStatus.created).amount,
          instrument: instrument,
          idempotencyKey: 'checkout_1',
        ),
      ),
      throwsA(isA<StripePaymentBackendContractException>()),
    );
  });

  test('rejects a backend attempt read with a different identifier', () async {
    final backend = _FakeBackend(_attempt(PaymentStatus.processing))
      ..returnedAttemptId = 'attempt_other';
    final gateway = StripePaymentGateway(
      backend: backend,
      presenter: _FakePresenter(),
    );

    await expectLater(
      gateway.fetchAttempt('attempt_1'),
      throwsA(isA<StripePaymentBackendContractException>()),
    );
  });

  test('rejects blank PaymentSheet client secrets before presentation', () async {
    final backend = _FakeBackend(_attempt(PaymentStatus.created))
      ..returnedClientSecret = '   ';
    final presenter = _FakePresenter();
    final gateway = StripePaymentGateway(
      backend: backend,
      presenter: presenter,
    );

    await expectLater(
      gateway.createAttempt(
        PaymentRequest(
          amount: _attempt(PaymentStatus.created).amount,
          instrument: instrument,
          idempotencyKey: 'checkout_1',
        ),
      ),
      throwsA(isA<StripePaymentBackendContractException>()),
    );
    expect(presenter.receivedClientSecret, isNull);
  });
}
