import 'package:ky_billing_application/ky_billing_application.dart';
import 'package:ky_billing_domain/ky_billing_domain.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  final totals = BillingInvoiceMoneyTotals(
    subtotal: Money.parse(currency: CurrencyCode('IDR'), value: '100.00'),
    discount: Money.parse(currency: CurrencyCode('IDR'), value: '0.00'),
    tax: Money.parse(currency: CurrencyCode('IDR'), value: '0.00'),
    total: Money.parse(currency: CurrencyCode('IDR'), value: '100.00'),
  );

  BillingScope scope() => BillingScope(
    tenantId: 'tenant-a',
    legalEntityId: 'company-a',
    actorId: 'user-a',
  );

  BillingInvoiceSummary summary({
    String tenantId = 'tenant-a',
    String legalEntityId = 'company-a',
  }) => BillingInvoiceSummary(
    invoiceId: 'invoice-1',
    tenantId: tenantId,
    legalEntityId: legalEntityId,
    issuedAt: DateTime.utc(2026, 12, 1),
    statusCode: 'issued',
    totals: totals,
  );

  test('scope requires tenant, legal entity and actor identity', () {
    expect(
      () => BillingScope(
        tenantId: '',
        legalEntityId: 'company-a',
        actorId: 'user-a',
      ),
      throwsArgumentError,
    );
    expect(
      () => BillingScope(
        tenantId: 'tenant-a',
        legalEntityId: ' ',
        actorId: 'user-a',
      ),
      throwsArgumentError,
    );
    expect(
      () => BillingScope(
        tenantId: 'tenant-a',
        legalEntityId: 'company-a',
        actorId: '',
      ),
      throwsArgumentError,
    );
  });

  test('summary requires stable identity and a status code', () {
    expect(
      () => summary(tenantId: ''),
      throwsArgumentError,
    );
    expect(
      () => BillingInvoiceSummary(
        invoiceId: '',
        tenantId: 'tenant-a',
        legalEntityId: 'company-a',
        issuedAt: DateTime.utc(2026, 12, 1),
        statusCode: 'issued',
        totals: totals,
      ),
      throwsArgumentError,
    );
    expect(
      () => BillingInvoiceSummary(
        invoiceId: 'invoice-1',
        tenantId: 'tenant-a',
        legalEntityId: 'company-a',
        issuedAt: DateTime.utc(2026, 12, 1),
        statusCode: ' ',
        totals: totals,
      ),
      throwsArgumentError,
    );
  });

  test('summary matches both tenant and legal entity', () {
    expect(summary().belongsTo(scope()), isTrue);
    expect(summary(tenantId: 'tenant-b').belongsTo(scope()), isFalse);
    expect(summary(legalEntityId: 'company-b').belongsTo(scope()), isFalse);
  });

  test('summary retains exact Money totals without double conversion', () {
    expect(
      summary().totals.total,
      Money.parse(currency: CurrencyCode('IDR'), value: '100.00'),
    );
    expect(summary().totals.currency, CurrencyCode('IDR'));
  });
}
