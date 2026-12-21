import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import 'package:test/test.dart';

void main() {
  const method = PaymentMethod(
    id: 'card_1',
    label: 'Visa •• 4821',
    subtitle: 'Expires 08/28',
    type: PaymentMethodType.card,
    isDefault: true,
  );

  test('preserves the legacy Passenger JSON shape', () {
    expect(method.toJson(), {
      'id': 'card_1',
      'label': 'Visa •• 4821',
      'subtitle': 'Expires 08/28',
      'type': 'card',
      'isDefault': true,
    });
  });

  test('round-trips known payment method types', () {
    final decoded = PaymentMethod.fromJson(method.toJson());
    expect(decoded.id, method.id);
    expect(decoded.type, PaymentMethodType.card);
    expect(decoded.isDefault, isTrue);
  });

  test('rejects unknown type rather than silently converting it to card', () {
    expect(
      () => PaymentMethod.fromJson({
        ...method.toJson(),
        'type': 'unknownProviderMethod',
      }),
      throwsFormatException,
    );
  });

  test('rejects malformed persisted metadata', () {
    expect(
      () => PaymentMethod.fromJson({'id': 'x', 'type': 'cash'}),
      throwsFormatException,
    );
  });
}
