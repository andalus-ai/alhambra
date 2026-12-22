import 'package:ky_billing_application/ky_billing_application.dart';
import 'package:test/test.dart';

void main() {
  group('BillingInvoiceIssueIdentity', () {
    test('requires complete stable source identity and positive version', () {
      expect(
        () => BillingInvoiceIssueIdentity(
          sourceSystem: '',
          sourceType: 'order',
          sourceId: 'order-1',
          requestVersion: 1,
          fingerprintAlgorithm: 'sha256',
          contentFingerprint: 'abc',
        ),
        throwsArgumentError,
      );
      expect(
        () => BillingInvoiceIssueIdentity(
          sourceSystem: 'commerce',
          sourceType: 'order',
          sourceId: 'order-1',
          requestVersion: 0,
          fingerprintAlgorithm: 'sha256',
          contentFingerprint: 'abc',
        ),
        throwsArgumentError,
      );
    });
  });

  test('issue conflict exposes a stable machine-readable code', () {
    const conflict = BillingInvoiceIssueConflict('fingerprint_mismatch');
    expect(conflict.code, 'fingerprint_mismatch');
    expect(conflict.toString(), contains('fingerprint_mismatch'));
  });
}
