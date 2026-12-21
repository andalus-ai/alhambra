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

  test('round-trips safe method metadata under the versioned key', () async {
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

  test('reads legacy metadata and retains the old key after versioned write', () async {
    final preferences = await SharedPreferences.getInstance();
    const legacy = '{"methods":[{"id":"legacy-card","label":"Visa •• 1111","subtitle":"Expires 01/30","type":"card","isDefault":false}]}';
    await preferences.setString(
      PassengerLocalPaymentMethodRepository.legacyStorageKey,
      legacy,
    );

    final restored = await repository.fetchPaymentMethods();
    expect(restored.single.id, 'legacy-card');

    await repository.savePaymentMethod(const PaymentMethod(
      id: 'new-method',
      label: 'QR payment',
      subtitle: 'Local metadata',
      type: PaymentMethodType.qr,
    ));

    expect(
      preferences.getString(PassengerLocalPaymentMethodRepository.legacyStorageKey),
      legacy,
    );
    expect(
      preferences.getString(PassengerLocalPaymentMethodRepository.versionedStorageKey),
      isNotNull,
    );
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
