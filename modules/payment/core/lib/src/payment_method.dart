/// Supported payment method categories. This is a display/selection contract,
/// not a statement that a payment provider can execute the method.
enum PaymentMethodType {
  cash,
  card,
  bankTransfer,
  qr,
  wallet,
  corporate,
}

/// Safe saved-method metadata shared by payment-capable hosts.
///
/// This contract deliberately contains no card number, expiry credential,
/// CVV, bank credentials or provider secret. A host may attach a backend-owned
/// opaque reference in a future version; this local metadata is not proof of
/// tokenization or authorization.
final class PaymentMethod {
  const PaymentMethod({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.type,
    this.isDefault = false,
  })  : assert(id != ''),
        assert(label != '');

  final String id;
  final String label;
  final String subtitle;
  final PaymentMethodType type;
  final bool isDefault;

  Map<String, Object?> toJson() => {
        'id': id,
        'label': label,
        'subtitle': subtitle,
        'type': type.name,
        'isDefault': isDefault,
      };

  factory PaymentMethod.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final label = json['label'];
    final subtitle = json['subtitle'];
    final typeName = json['type'];
    final isDefault = json['isDefault'];
    if (id is! String || id.trim().isEmpty ||
        label is! String || subtitle is! String ||
        typeName is! String || (isDefault != null && isDefault is! bool)) {
      throw const FormatException('Invalid payment method payload.');
    }
    final type = PaymentMethodType.values.where((value) => value.name == typeName);
    if (type.isEmpty) {
      throw FormatException('Unsupported payment method type: $typeName.');
    }
    return PaymentMethod(
      id: id,
      label: label,
      subtitle: subtitle,
      type: type.single,
      isDefault: isDefault as bool? ?? false,
    );
  }
}
