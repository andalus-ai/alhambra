import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/providers/wallet_provider.dart';

class _MemoryPaymentMethodRepository implements PaymentMethodRepository {
  final List<PaymentMethod> methods = [];

  @override
  Future<List<PaymentMethod>> fetchPaymentMethods() async =>
      List.unmodifiable(methods);

  @override
  Future<void> savePaymentMethod(PaymentMethod method) async {
    methods.add(method);
  }

  @override
  Future<void> removePaymentMethod(String id) async {
    methods.removeWhere((method) => method.id == id);
  }
}

void main() {
  test('demo enrollment accepts last four only and stores safe metadata', () async {
    final repository = _MemoryPaymentMethodRepository();
    final container = ProviderContainer(
      overrides: [
        paymentMethodRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(paymentMethodsProvider.notifier);
    await notifier.addCard('4821', 'Personal Visa');

    expect(repository.methods.single.label, 'Personal Visa');
    expect(repository.methods.single.subtitle, 'Local demo metadata only');
  });

  test('rejects a full card number at the Passenger boundary', () async {
    final repository = _MemoryPaymentMethodRepository();
    final container = ProviderContainer(
      overrides: [
        paymentMethodRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(paymentMethodsProvider.notifier);
    await expectLater(
      notifier.addCard('4111111111111111', 'Card'),
      throwsFormatException,
    );
    expect(repository.methods, isEmpty);
  });
}
