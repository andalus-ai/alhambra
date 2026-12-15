import 'package:ky_money/ky_money.dart';

/// Exact, currency-consistent totals for one invoice calculation snapshot.
///
/// This contract stores already-calculated values. It does not decide tax
/// jurisdiction, tax basis, line-versus-invoice rounding, or FX conversion.
final class BillingInvoiceMoneyTotals {
  BillingInvoiceMoneyTotals({
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
  }) {
    _requireSameCurrency(discount, 'discount');
    _requireSameCurrency(tax, 'tax');
    _requireSameCurrency(total, 'total');

    final zero = Money.zero(subtotal.currency);
    if (subtotal.compareTo(zero) < 0 ||
        discount.compareTo(zero) < 0 ||
        tax.compareTo(zero) < 0 ||
        total.compareTo(zero) < 0) {
      throw ArgumentError('Invoice monetary totals cannot be negative.');
    }
    if (discount.compareTo(subtotal) > 0) {
      throw ArgumentError('Invoice discount cannot exceed subtotal.');
    }

    final expectedTotal = subtotal.subtract(discount).add(tax);
    if (expectedTotal.compareTo(total) != 0) {
      throw ArgumentError(
        'Invoice total must equal subtotal minus discount plus tax.',
      );
    }
  }

  /// Version of this serialized Billing totals envelope.
  static const int schemaVersion = 1;

  final Money subtotal;
  final Money discount;
  final Money tax;
  final Money total;

  CurrencyCode get currency => subtotal.currency;

  factory BillingInvoiceMoneyTotals.fromJson(Map<String, Object?> json) {
    const requiredKeys = {
      'schemaVersion',
      'subtotal',
      'discount',
      'tax',
      'total',
    };
    if (json.keys.toSet().difference(requiredKeys).isNotEmpty ||
        !json.keys.toSet().containsAll(requiredKeys)) {
      throw const FormatException(
        'Billing totals JSON must contain exactly schemaVersion, subtotal, '
        'discount, tax and total.',
      );
    }

    final version = json['schemaVersion'];
    if (version is! int || version != schemaVersion) {
      throw FormatException(
        'Unsupported Billing totals schema version.',
        version,
      );
    }

    return BillingInvoiceMoneyTotals(
      subtotal: _readMoney(json['subtotal'], 'subtotal'),
      discount: _readMoney(json['discount'], 'discount'),
      tax: _readMoney(json['tax'], 'tax'),
      total: _readMoney(json['total'], 'total'),
    );
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'subtotal': subtotal.toJson(),
    'discount': discount.toJson(),
    'tax': tax.toJson(),
    'total': total.toJson(),
  };

  void _requireSameCurrency(Money amount, String field) {
    if (amount.currency != subtotal.currency) {
      throw ArgumentError(
        'Invoice $field currency must match ${subtotal.currency.value}.',
      );
    }
  }
}

Money _readMoney(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('Invoice $field must be a Money object.', value);
  }
  try {
    return Money.fromJson(Map<String, Object?>.from(value));
  } on Object catch (error) {
    throw FormatException('Invalid invoice $field Money value.', error);
  }
}
