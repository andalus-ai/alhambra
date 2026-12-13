import 'package:flutter_test/flutter_test.dart';
import 'package:ky_billing/billing/models/billing_invoice_status.dart';

void main() {
  group('tryParseBillingInvoiceStatus', () {
    test('parses enum names and labels case-insensitively', () {
      expect(
        tryParseBillingInvoiceStatus('draft'),
        BillingInvoiceStatus.draft,
      );
      expect(
        tryParseBillingInvoiceStatus('Pending'),
        BillingInvoiceStatus.pending,
      );
      expect(
        tryParseBillingInvoiceStatus('PAID'),
        BillingInvoiceStatus.paid,
      );
      expect(
        tryParseBillingInvoiceStatus('over-due'),
        BillingInvoiceStatus.overdue,
      );
      expect(
        tryParseBillingInvoiceStatus('Voided'),
        BillingInvoiceStatus.voided,
      );
    });

    test('returns null for unknown and blank values', () {
      expect(tryParseBillingInvoiceStatus('future-status'), isNull);
      expect(tryParseBillingInvoiceStatus('  '), isNull);
    });
  });

  group('parseBillingInvoiceStatusStrict', () {
    test('returns a recognized status', () {
      expect(
        parseBillingInvoiceStatusStrict('overdue'),
        BillingInvoiceStatus.overdue,
      );
    });

    test('rejects unknown values rather than defaulting to pending', () {
      expect(
        () => parseBillingInvoiceStatusStrict('future-status'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  test('legacy parser preserves its historical pending fallback', () {
    expect(
      parseBillingInvoiceStatus('future-status'),
      BillingInvoiceStatus.pending,
    );
  });
}
