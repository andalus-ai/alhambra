import 'package:ky_billing_domain/ky_billing_domain.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  final idr = CurrencyCode('IDR');
  Money money(String value) => Money.parse(currency: idr, value: value);

  BillingInvoicePartySnapshot party(BillingInvoicePartyRole role, String id) =>
      BillingInvoicePartySnapshot(
        role: role,
        partyId: id,
        displayName: id,
        address: BillingInvoiceAddressSnapshot(
          countryCode: 'ID',
          addressLines: const ['Jl. Merdeka 1'],
        ),
      );

  BillingBillableSourceSnapshot snapshot({
    String revision = 'rev-7',
    String tenantId = 'tenant-1',
    String legalEntityId = 'entity-1',
  }) {
    final line = BillingInvoiceLineSnapshot(
      lineId: 'line-1',
      description: 'Consulting service',
      quantity: '2',
      unitCode: 'hour',
      unitPrice: money('50'),
      subtotal: money('100'),
      discount: money('10'),
      tax: money('9'),
      total: money('99'),
    );
    return BillingBillableSourceSnapshot(
      sourceSystem: 'commerce',
      sourceType: 'sales-order',
      sourceId: 'order-42',
      sourceRevision: revision,
      tenantId: tenantId,
      legalEntityId: legalEntityId,
      pricedAt: DateTime.utc(2026, 12, 30, 3),
      pricingPolicyVersion: 'commerce-pricing-v3',
      fingerprintAlgorithm: 'sha-256',
      contentFingerprint: 'abc123',
      seller: party(BillingInvoicePartyRole.seller, 'seller-1'),
      billTo: party(BillingInvoicePartyRole.billTo, 'buyer-1'),
      lines: [line],
      totals: BillingInvoiceMoneyTotals(
        subtotal: money('100'),
        discount: money('10'),
        tax: money('9'),
        total: money('99'),
      ),
      taxEvidence: [
        BillingInvoiceTaxEvidence(
          evidenceId: 'tax-1',
          jurisdictionCode: 'ID',
          taxTypeCode: 'VAT',
          taxPointDate: DateTime.utc(2026, 12, 30),
          taxableBase: money('90'),
          taxAmount: money('9'),
          policyVersion: 'id-tax-v3',
          rateNumerator: '1',
          rateDenominator: '10',
        ),
      ],
    );
  }

  group('BillingBillableSourceSnapshot', () {
    test('round-trips immutable, versioned source evidence', () {
      final original = snapshot();
      final restored = BillingBillableSourceSnapshot.fromJson(original.toJson());

      expect(restored.toJson(), original.toJson());
      expect(restored.sourceReference, 'commerce:sales-order:order-42@rev-7');
      expect(restored.totals.total, money('99'));
      expect(restored.pricedAt.isUtc, isTrue);
      expect(restored.lines.single.quantity, '2');
    });

    test('rejects unsupported versions and unknown fields', () {
      final json = snapshot().toJson();
      expect(
        () => BillingBillableSourceSnapshot.fromJson({
          ...json,
          'schemaVersion': 2,
        }),
        throwsFormatException,
      );
      expect(
        () => BillingBillableSourceSnapshot.fromJson({
          ...json,
          'untrustedTotal': 99.0,
        }),
        throwsFormatException,
      );
    });

    test('rejects source line totals that do not reconcile', () {
      final json = snapshot().toJson();
      final line = Map<String, Object?>.from(
        (json['lines'] as List).single as Map,
      )..['total'] = money('98').toJson();
      expect(
        () => BillingBillableSourceSnapshot.fromJson({
          ...json,
          'lines': [line],
        }),
        throwsArgumentError,
      );
    });

    test('rejects tax evidence that does not reconcile', () {
      final json = snapshot().toJson();
      final evidence = Map<String, Object?>.from(
        (json['taxEvidence'] as List).single as Map,
      )..['taxAmount'] = money('8').toJson();
      expect(
        () => BillingBillableSourceSnapshot.fromJson({
          ...json,
          'taxEvidence': [evidence],
        }),
        throwsArgumentError,
      );
    });

    test('requires non-empty source identity and explicit revision', () {
      expect(
        () => snapshot(revision: ' '),
        throwsArgumentError,
      );
      expect(
        () => snapshot(tenantId: ''),
        throwsArgumentError,
      );
      expect(
        () => snapshot(legalEntityId: ''),
        throwsArgumentError,
      );
    });
  });
}
