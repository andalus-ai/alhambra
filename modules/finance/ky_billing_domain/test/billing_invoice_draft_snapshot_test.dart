import 'package:ky_billing_domain/ky_billing_domain.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  test('BillingInvoiceDraftSnapshot round-trips strict versioned content', () {
    final source = _source();
    final draft = BillingInvoiceDraftSnapshot(
      draftId: 'draft-1',
      tenantId: 'tenant-a',
      legalEntityId: 'entity-a',
      source: source,
      roundingPolicyCode: 'rounding-v1',
      localeCode: 'id-ID',
      paymentTerms: 'NET-14',
      dueAt: DateTime.utc(2027, 1, 14),
    );

    final restored = BillingInvoiceDraftSnapshot.fromJson(draft.toJson());
    expect(restored.toJson(), draft.toJson());
    expect(restored.source.sourceReference, source.sourceReference);
  });

  test('rejects scope mismatch and unsupported schema', () {
    expect(
      () => BillingInvoiceDraftSnapshot(
        draftId: 'draft-1',
        tenantId: 'tenant-other',
        legalEntityId: 'entity-a',
        source: _source(),
        roundingPolicyCode: 'rounding-v1',
      ),
      throwsArgumentError,
    );
    expect(
      () => BillingInvoiceDraftSnapshot.fromJson({
        ...BillingInvoiceDraftSnapshot(
          draftId: 'draft-1',
          tenantId: 'tenant-a',
          legalEntityId: 'entity-a',
          source: _source(),
          roundingPolicyCode: 'rounding-v1',
        ).toJson(),
        'schemaVersion': 2,
      }),
      throwsFormatException,
    );
  });
}

Money _money(String value) => Money.parse(
  currency: CurrencyCode('IDR'),
  value: value,
);

BillingInvoicePartySnapshot _party(BillingInvoicePartyRole role, String id) =>
    BillingInvoicePartySnapshot(
      role: role,
      partyId: id,
      displayName: id,
      address: BillingInvoiceAddressSnapshot(
        countryCode: 'ID',
        addressLines: const ['Jl. Merdeka 1'],
      ),
    );

BillingBillableSourceSnapshot _source() {
  final line = BillingInvoiceLineSnapshot(
    lineId: 'line-1',
    description: 'Consulting',
    quantity: '1',
    unitPrice: _money('99'),
    subtotal: _money('99'),
    discount: Money.zero(CurrencyCode('IDR')),
    tax: Money.zero(CurrencyCode('IDR')),
    total: _money('99'),
  );
  final zero = Money.zero(CurrencyCode('IDR'));
  return BillingBillableSourceSnapshot(
    sourceSystem: 'commerce',
    sourceType: 'sales-order',
    sourceId: 'order-42',
    sourceRevision: 'rev-7',
    tenantId: 'tenant-a',
    legalEntityId: 'entity-a',
    pricedAt: DateTime.utc(2026, 12, 30),
    pricingPolicyVersion: 'pricing-v1',
    fingerprintAlgorithm: 'sha-256-canonical-json-v1',
    contentFingerprint: 'fingerprint-42',
    seller: _party(BillingInvoicePartyRole.seller, 'seller-1'),
    billTo: _party(BillingInvoicePartyRole.billTo, 'buyer-1'),
    lines: [line],
    totals: BillingInvoiceMoneyTotals(
      subtotal: _money('99'),
      discount: zero,
      tax: zero,
      total: _money('99'),
    ),
  );
}
