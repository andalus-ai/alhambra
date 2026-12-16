import 'billing_invoice_summary.dart';
import 'billing_scope.dart';

/// Host-injected read port for the Billing invoice workspace.
///
/// Implementations must authorize [scope.actorId] for invoice-read access and
/// constrain every query to both [scope.tenantId] and [scope.legalEntityId].
/// They must not trust scope values supplied by a UI, route or invoice record.
/// Return only records that belong to the requested scope; callers should
/// still verify [BillingInvoiceSummary.belongsTo] at the composition boundary.
///
/// This interface does not promise persistence, pagination, freshness,
/// authorization implementation or a particular transport.
abstract interface class BillingInvoiceReader {
  Future<List<BillingInvoiceSummary>> listInvoices({
    required BillingScope scope,
  });
}
