import 'package:flutter_test/flutter_test.dart';
import 'package:ky_billing/billing/models/billing_invoice_draft.dart';
import 'package:ky_billing/billing/models/billing_invoice_line_item.dart';

void main() {
  group('BillingInvoiceDraft numeric validation', () {
    BillingInvoiceDraft draftWith(double amount) => BillingInvoiceDraft(
      tenantId: 'tenant-1',
      amount: amount,
      issueDate: DateTime.utc(2026, 1, 1),
    );

    test('rejects NaN and infinite draft amounts', () {
      expect(draftWith(double.nan).isValid, isFalse);
      expect(draftWith(double.infinity).isValid, isFalse);
      expect(draftWith(double.negativeInfinity).isValid, isFalse);
    });
  });

  group('BillingInvoiceLineItem numeric validation', () {
    BillingInvoiceLineItem line({
      double quantity = 1,
      double unitPrice = 10,
      double discountAmount = 0,
      double taxRate = 0,
    }) => BillingInvoiceLineItem(
      id: 'line-1',
      description: 'Service',
      quantity: quantity,
      unitPrice: unitPrice,
      discountAmount: discountAmount,
      taxRate: taxRate,
    );

    test('rejects non-finite quantity, price, discount and tax rate', () {
      expect(line(quantity: double.nan).isValid, isFalse);
      expect(line(quantity: double.infinity).isValid, isFalse);
      expect(line(unitPrice: double.nan).isValid, isFalse);
      expect(line(unitPrice: double.infinity).isValid, isFalse);
      expect(line(discountAmount: double.nan).isValid, isFalse);
      expect(line(discountAmount: double.infinity).isValid, isFalse);
      expect(line(taxRate: double.nan).isValid, isFalse);
      expect(line(taxRate: double.infinity).isValid, isFalse);
    });

    test('rejects overflow from finite multiplication operands', () {
      final item = line(
        quantity: double.maxFinite,
        unitPrice: 2,
      );

      expect(item.subtotal.isInfinite, isTrue);
      expect(item.isValid, isFalse);
    });

    test('retains valid finite legacy values', () {
      expect(line(quantity: 2, unitPrice: 12.5, discountAmount: 2).isValid, isTrue);
    });
  });
}
