import 'package:ky_billing_domain/ky_billing_domain.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  final idr = CurrencyCode('IDR');
  Money money(String value) => Money.parse(currency: idr, value: value);

  BillingInvoiceAddressSnapshot address() => BillingInvoiceAddressSnapshot(
    countryCode: 'ID',
    addressLines: const ['Jl. Merdeka 1'],
    locality: 'Bandung',
    administrativeArea: 'West Java',
    postalCode: '40111',
  );

  BillingInvoicePartySnapshot party(BillingInvoicePartyRole role, String id) =>
      BillingInvoicePartySnapshot(
        role: role,
        partyId: id,
        displayName: id == 'seller-1' ? 'Seller PT' : 'Buyer PT',
        registrationIdentifiers: const {'taxId': 'ID-TAX-001'},
        address: address(),
      );

  BillingInvoiceSnapshot snapshot({
    Money? tax,
    List<BillingInvoiceTaxEvidence>? evidence,
    String quantity = '2.5',
  }) {
    final taxAmount = tax ?? money('9');
    final line = BillingInvoiceLineSnapshot(
      lineId: 'line-1',
      description: 'Consulting service',
      quantity: quantity,
      unitCode: 'hour',
      unitPrice: money('40'),
      subtotal: money('100'),
      discount: money('10'),
      tax: taxAmount,
      total: money('99'),
    );
    return BillingInvoiceSnapshot(
      invoiceId: 'invoice-1',
      tenantId: 'tenant-1',
      legalEntityId: 'entity-1',
      invoiceNumber: 'INV/2026/0001',
      issuedAt: DateTime.utc(2026, 12, 21, 9),
      dueAt: DateTime.utc(2027, 1, 20),
      seller: party(BillingInvoicePartyRole.seller, 'seller-1'),
      billTo: party(BillingInvoicePartyRole.billTo, 'buyer-1'),
      lines: [line],
      totals: BillingInvoiceMoneyTotals(
        subtotal: money('100'),
        discount: money('10'),
        tax: taxAmount,
        total: money('99'),
      ),
      taxEvidence: evidence ?? [
        BillingInvoiceTaxEvidence(
          evidenceId: 'tax-1',
          jurisdictionCode: 'ID',
          taxTypeCode: 'VAT',
          taxPointDate: DateTime.utc(2026, 12, 21),
          taxableBase: money('90'),
          taxAmount: taxAmount,
          policyVersion: 'id-vat-2026.1',
          rateNumerator: '1',
          rateDenominator: '10',
        ),
      ],
      roundingPolicyCode: 'invoice-half-up-v1',
      localeCode: 'id-ID',
      paymentTerms: 'Net 30',
      sourceReference: 'project:project-1',
    );
  }

  group('BillingInvoiceSnapshot', () {
    test('round-trips immutable versioned snapshot with exact money', () {
      final original = snapshot();
      final restored = BillingInvoiceSnapshot.fromJson(original.toJson());
      expect(restored.toJson(), original.toJson());
      expect(restored.totals.total, money('99'));
      expect(restored.lines.single.quantity, '2.5');
      expect(restored.seller.role, BillingInvoicePartyRole.seller);
      expect(restored.taxEvidence.single.taxAmount, money('9'));
      expect(restored.issuedAt.isUtc, isTrue);
      expect(restored.taxEvidence.single.taxPointDate.isUtc, isTrue);
    });

    test('rejects unsupported schema versions and unknown fields', () {
      final json = snapshot().toJson();
      expect(
        () => BillingInvoiceSnapshot.fromJson({...json, 'schemaVersion': 2}),
        throwsFormatException,
      );
      expect(
        () => BillingInvoiceSnapshot.fromJson({...json, 'legacyAmount': 99.0}),
        throwsFormatException,
      );
      expect(
        () => BillingInvoiceSnapshot.fromJson({...json, 'issuedAt': '2026-12-21T09:00:00'}),
        throwsFormatException,
      );
    });

    test('rejects line totals that do not reconcile to invoice totals', () {
      final line = BillingInvoiceLineSnapshot(
        lineId: 'line-1',
        description: 'Service',
        quantity: '1',
        unitPrice: money('100'),
        subtotal: money('100'),
        discount: money('0'),
        tax: money('9'),
        total: money('109'),
      );
      expect(
        () => BillingInvoiceSnapshot(
          invoiceId: 'invoice-1',
          tenantId: 'tenant-1',
          legalEntityId: 'entity-1',
          invoiceNumber: 'INV-1',
          issuedAt: DateTime.utc(2026),
          seller: party(BillingInvoicePartyRole.seller, 'seller-1'),
          billTo: party(BillingInvoicePartyRole.billTo, 'buyer-1'),
          lines: [line],
          totals: BillingInvoiceMoneyTotals(
            subtotal: money('100'),
            discount: money('0'),
            tax: money('9'),
            total: money('110'),
          ),
          taxEvidence: [
            BillingInvoiceTaxEvidence(
              evidenceId: 'tax-1',
              jurisdictionCode: 'ID',
              taxTypeCode: 'VAT',
              taxPointDate: DateTime.utc(2026),
              taxableBase: money('100'),
              taxAmount: money('9'),
              policyVersion: 'policy-v1',
            ),
          ],
          roundingPolicyCode: 'round-v1',
        ),
        throwsArgumentError,
      );
    });

    test('rejects quantity without exact canonical positive decimal syntax', () {
      expect(() => snapshot(quantity: '1e3'), throwsArgumentError);
      expect(() => snapshot(quantity: '0.000'), throwsArgumentError);
    });

    test('requires tax evidence to reconcile to invoice tax', () {
      expect(
        () => snapshot(evidence: [
          BillingInvoiceTaxEvidence(
            evidenceId: 'tax-1',
            jurisdictionCode: 'ID',
            taxTypeCode: 'VAT',
            taxPointDate: DateTime.utc(2026),
            taxableBase: money('90'),
            taxAmount: money('8'),
            policyVersion: 'policy-v1',
          ),
        ]),
        throwsArgumentError,
      );
    });

    test('keeps seller, bill-to and additional party roles distinct', () {
      expect(
        () => BillingInvoiceSnapshot(
          invoiceId: 'invoice-1',
          tenantId: 'tenant-1',
          legalEntityId: 'entity-1',
          invoiceNumber: 'INV-1',
          issuedAt: DateTime.utc(2026),
          seller: party(BillingInvoicePartyRole.seller, 'seller-1'),
          billTo: party(BillingInvoicePartyRole.billTo, 'buyer-1'),
          additionalParties: [party(BillingInvoicePartyRole.seller, 'seller-2')],
          lines: [
            BillingInvoiceLineSnapshot(
              lineId: 'line-1',
              description: 'Service',
              quantity: '1',
              unitPrice: money('10'),
              subtotal: money('10'),
              discount: money('0'),
              tax: money('0'),
              total: money('10'),
            ),
          ],
          totals: BillingInvoiceMoneyTotals(
            subtotal: money('10'),
            discount: money('0'),
            tax: money('0'),
            total: money('10'),
          ),
          roundingPolicyCode: 'round-v1',
        ),
        throwsArgumentError,
      );
    });
  });
}
