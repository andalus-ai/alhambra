import 'package:passenger_app/models/wallet_model.dart';
import 'package:passenger_app/repositories/payment_method_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PassengerLocalPaymentMethodRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repository = PassengerLocalPaymentMethodRepository();
  });

  test('loads seeded metadata when no legacy storage exists', () async {
    final methods = await repository.fetchPaymentMethods();
    expect(methods, isNotEmpty);
    expect(methods.first.type, PaymentMethodType.cash);
  });

  test('round-trips safe method metadata under the legacy key', () async {
    const method = PaymentMethod(
      id: 'card_2',
      label: 'Personal Visa •• 4321',
      subtitle: 'Expires 09/29',
      type: PaymentMethodType.card,
    );

    await repository.savePaymentMethod(method);
    final restored = await repository.fetchPaymentMethods();

    expect(restored.any((value) => value.id == method.id), isTrue);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('passenger_payment_methods_v1'), isNotNull);
    expect(preferences.getString('wallet_payment_methods'), isNull);
  });

  test('removes a method without changing wallet state keys', () async {
    const method = PaymentMethod(
      id: 'remove_me',
      label: 'Temporary method',
      subtitle: '',
      type: PaymentMethodType.qr,
    );
    await repository.savePaymentMethod(method);
    await repository.removePaymentMethod(method.id);

    final restored = await repository.fetchPaymentMethods();
    expect(restored.any((value) => value.id == method.id), isFalse);
  });

  test('rejects unknown legacy type rather than coercing it', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      PassengerLocalPaymentMethodRepository.legacyStorageKey,
      '{"methods":[{"id":"x","label":"Unknown","subtitle":"","type":"futureType"}]}',
    );

    expect(repository.fetchPaymentMethods(), throwsFormatException);
  });
}
