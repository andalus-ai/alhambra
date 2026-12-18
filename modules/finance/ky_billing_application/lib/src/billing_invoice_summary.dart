import 'package:ky_billing_domain/ky_billing_domain.dart';

import 'billing_scope.dart';

/// Read-only invoice projection for host workspaces.
///
/// [statusCode] is intentionally opaque: this package does not redefine the
/// legacy lifecycle enum or silently map unknown persisted statuses.
final class BillingInvoiceSummary {
  BillingInvoiceSummary({
    required this.invoiceId,
    required this.tenantId,
    required this.legalEntityId,
    required this.issuedAt,
    required this.statusCode,
    required this.totals,
  }) {
    if (invoiceId.trim().isEmpty) {
      throw ArgumentError.value(invoiceId, 'invoiceId', 'Must not be empty.');
    }
    if (tenantId.trim().isEmpty) {
      throw ArgumentError.value(tenantId, 'tenantId', 'Must not be empty.');
    }
    if (legalEntityId.trim().isEmpty) {
      throw ArgumentError.value(
        legalEntityId,
        'legalEntityId',
        'Must not be empty.',
      );
    }
    if (statusCode.trim().isEmpty) {
      throw ArgumentError.value(
        statusCode,
        'statusCode',
        'Must not be empty.',
      );
    }
  }

  final String invoiceId;
  final String tenantId;
  final String legalEntityId;
  final DateTime issuedAt;
  final String statusCode;
  final BillingInvoiceMoneyTotals totals;

  /// Whether this record belongs to the exact scope requested by the host.
  bool belongsTo(BillingScope scope) =>
      tenantId == scope.tenantId && legalEntityId == scope.legalEntityId;
}
