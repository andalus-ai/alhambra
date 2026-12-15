import 'package:ky_billing_domain/ky_billing_domain.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  final idr = CurrencyCode('IDR');
  final usd = CurrencyCode('USD');

  Money money(String value, [CurrencyCode? currency]) {
    return Money.parse(currency: currency ?? idr, value: value);
  }

  BillingInvoiceMoneyTotals validTotals() {
    return BillingInvoiceMoneyTotals(
      subtotal: money('100.00'),
      discount: money('10.00'),
      tax: money('9.00'),
      total: money('99.00'),
    );
  }

  group('BillingInvoiceMoneyTotals', () {
    test('stores exact totals and round-trips a versioned payload', () {
      final totals = validTotals();
      final restored = BillingInvoiceMoneyTotals.fromJson(totals.toJson());

      expect(restored.currency, idr);
      expect(restored.subtotal.compareTo(money('100')), 0);
      expect(restored.discount.compareTo(money('10')), 0);
      expect(restored.tax.compareTo(money('9')), 0);
      expect(restored.total.compareTo(money('99')), 0);
      expect(restored.toJson(), totals.toJson());
    });

    test('rejects mixed currencies', () {
      expect(
        () => BillingInvoiceMoneyTotals(
          subtotal: money('100'),
          discount: money('10', usd),
          tax: money('9'),
          total: money('99'),
        ),
        throwsArgumentError,
      );
    });

    test('rejects negative amounts and discounts above subtotal', () {
      expect(
        () => BillingInvoiceMoneyTotals(
          subtotal: money('100'),
          discount: money('-1'),
          tax: money('9'),
          total: money('108'),
        ),
        throwsArgumentError,
      );
      expect(
        () => BillingInvoiceMoneyTotals(
          subtotal: money('10'),
          discount: money('11'),
          tax: money('0'),
          total: money('-1'),
        ),
        throwsArgumentError,
      );
    });

    test('rejects totals that do not reconcile', () {
      expect(
        () => BillingInvoiceMoneyTotals(
          subtotal: money('100'),
          discount: money('10'),
          tax: money('9'),
          total: money('98.99'),
        ),
        throwsArgumentError,
      );
    });

    test('rejects unsupported versions, unknown fields and numeric amounts', () {
      final payload = validTotals().toJson();

      expect(
        () => BillingInvoiceMoneyTotals.fromJson({
          ...payload,
          'schemaVersion': 2,
        }),
        throwsFormatException,
      );
      expect(
        () => BillingInvoiceMoneyTotals.fromJson({
          ...payload,
          'legacyAmount': 99.0,
        }),
        throwsFormatException,
      );
      expect(
        () => BillingInvoiceMoneyTotals.fromJson({
          ...payload,
          'total': {
            'currency': 'IDR',
            'coefficient': 9900,
            'scale': 2,
          },
        }),
        throwsFormatException,
      );
    });
  });
}
