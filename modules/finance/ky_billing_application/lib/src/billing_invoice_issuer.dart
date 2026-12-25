import 'package:ky_billing_domain/ky_billing_domain.dart';

import 'billing_scope.dart';

/// Stable source identity used to make issue requests safely retryable.
///
/// The tuple is unique within tenant and legal-entity scope. [requestVersion]
/// allows a source system to deliberately issue a revised request as a new
/// operation; it must not be incremented merely to bypass a conflict.
final class BillingInvoiceIssueIdentity {
  BillingInvoiceIssueIdentity({
    required this.sourceSystem,
    required this.sourceType,
    required this.sourceId,
    required this.requestVersion,
    required this.fingerprintAlgorithm,
    required this.contentFingerprint,
  }) {
    _required(sourceSystem, 'sourceSystem');
    _required(sourceType, 'sourceType');
    _required(sourceId, 'sourceId');
    _required(fingerprintAlgorithm, 'fingerprintAlgorithm');
    _required(contentFingerprint, 'contentFingerprint');
    if (requestVersion <= 0) {
      throw ArgumentError.value(requestVersion, 'requestVersion');
    }
  }

  final String sourceSystem;
  final String sourceType;
  final String sourceId;
  final int requestVersion;
  final String fingerprintAlgorithm;
  final String contentFingerprint;
}

/// Builds the final immutable snapshot after the transaction has reserved
/// the authoritative invoice number and issue timestamp.
///
/// Implementations must be deterministic and side-effect free. They must not
/// perform I/O, authorize actors, calculate tax, or call external services.
abstract interface class BillingInvoiceSnapshotFactory {
  BillingInvoiceSnapshot create({
    required String invoiceNumber,
    required DateTime issuedAt,
  });
}

/// Formats a reserved sequence into a legal/business invoice number.
///
/// Formatting policy belongs to the host/legal entity configuration. The
/// persistence adapter never invents prefixes, periods or padding rules.
abstract interface class BillingInvoiceNumberFormatter {
  String format({
    required BillingScope scope,
    required String seriesId,
    required String period,
    required int sequence,
  });
}

/// An authorized issue intent. The invoice ID is allocated by the caller and
/// must remain stable across retries of the same idempotency identity.
final class BillingInvoiceIssueRequest {
  BillingInvoiceIssueRequest({
    required this.invoiceId,
    required this.numberingSeriesId,
    required this.numberingPeriod,
    required this.identity,
    required this.snapshotFactory,
  }) {
    _required(invoiceId, 'invoiceId');
    _required(numberingSeriesId, 'numberingSeriesId');
    _required(numberingPeriod, 'numberingPeriod');
  }

  final String invoiceId;
  final String numberingSeriesId;
  final String numberingPeriod;
  final BillingInvoiceIssueIdentity identity;
  final BillingInvoiceSnapshotFactory snapshotFactory;
}

/// Receipt returned only after the durable issue transaction commits.
///
/// [replayed] is true when an identical prior request was found and its
/// original invoice receipt was returned without allocating another number.
final class BillingInvoiceIssueReceipt {
  const BillingInvoiceIssueReceipt({
    required this.snapshot,
    required this.replayed,
  });

  final BillingInvoiceSnapshot snapshot;
  final bool replayed;
}

/// Host authorization port. Implementations must check the actor's permission
/// to issue invoices for the requested tenant and legal entity. Scope values
/// are trusted identity context, not permission grants.
abstract interface class BillingInvoiceIssueAuthorizer {
  Future<void> authorizeIssue({
    required BillingScope scope,
    required BillingInvoiceIssueRequest request,
  });
}

/// Application boundary for issuing an invoice.
///
/// Implementations must authorize before mutation and atomically coordinate:
/// scoped numbering reservation, idempotency lookup/insert, immutable
/// snapshot persistence, invoice lifecycle state, append-only audit and
/// transactional outbox. A receipt may be returned only after commit.
abstract interface class BillingInvoiceIssuer {
  Future<BillingInvoiceIssueReceipt> issue({
    required BillingScope scope,
    required BillingInvoiceIssueRequest request,
  });
}

/// Raised when a retry reuses an idempotency identity with different content,
/// or when a stable invoice identity conflicts with an existing record.
final class BillingInvoiceIssueConflict implements Exception {
  const BillingInvoiceIssueConflict(this.code);

  final String code;

  @override
  String toString() => 'BillingInvoiceIssueConflict($code)';
}

void _required(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be empty.');
  }
}
