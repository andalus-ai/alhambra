import 'package:ky_billing_domain/ky_billing_domain.dart';

import 'billing_billable_source_reader.dart';
import 'billing_scope.dart';

/// Request to create a draft from one exact commercial source revision.
///
/// [draftId] is allocated by the host and must be reused for retries. Reusing
/// it with different source or draft terms is a typed conflict.
final class BillingInvoiceDraftRequest {
  BillingInvoiceDraftRequest({
    required this.draftId,
    required this.sourceReference,
    required this.roundingPolicyCode,
    this.localeCode,
    this.paymentTerms,
    this.dueAt,
  }) {
    _required(draftId, 'draftId');
    _required(roundingPolicyCode, 'roundingPolicyCode');
    _optionalRequired(localeCode, 'localeCode');
    _optionalRequired(paymentTerms, 'paymentTerms');
  }

  final String draftId;
  final BillingBillableSourceReference sourceReference;
  final String roundingPolicyCode;
  final String? localeCode;
  final String? paymentTerms;
  final DateTime? dueAt;
}

/// Host permission check for creating an invoice draft from a source.
abstract interface class BillingInvoiceDraftAuthorizer {
  Future<void> authorizeCreateDraft({
    required BillingScope scope,
    required BillingInvoiceDraftRequest request,
  });
}

/// Verifies canonical source content, not merely the presence of a digest.
///
/// Implementations must support only explicitly recognized algorithm/version
/// pairs and fail closed for unsupported algorithms or mismatched content.
abstract interface class BillingBillableSourceFingerprintVerifier {
  Future<void> verify(BillingBillableSourceSnapshot source);
}

final class BillingInvoiceDraftStoreResult {
  const BillingInvoiceDraftStoreResult({
    required this.snapshot,
    required this.revision,
    required this.replayed,
  });

  final BillingInvoiceDraftSnapshot snapshot;
  final int revision;
  final bool replayed;
}

/// Atomic create-or-replay boundary for one scoped draft identity.
abstract interface class BillingInvoiceDraftStore {
  Future<BillingInvoiceDraftStoreResult> createOrReplay({
    required BillingScope scope,
    required BillingInvoiceDraftSnapshot snapshot,
    required DateTime createdAt,
  });
}

final class BillingInvoiceDraftReceipt {
  const BillingInvoiceDraftReceipt({
    required this.snapshot,
    required this.revision,
    required this.replayed,
  });

  final BillingInvoiceDraftSnapshot snapshot;
  final int revision;
  final bool replayed;
}

/// Coordinates authorized source resolution and immutable draft creation.
///
/// This use case does not issue an invoice, reserve a legal number, calculate
/// prices/tax, mutate Commerce, or post AR/GL entries.
final class BillingInvoiceDraftCoordinator {
  BillingInvoiceDraftCoordinator({
    required BillingInvoiceDraftAuthorizer authorizer,
    required BillingBillableSourceReader sourceReader,
    required BillingBillableSourceFingerprintVerifier fingerprintVerifier,
    required BillingInvoiceDraftStore draftStore,
    required DateTime Function() clock,
  }) : _authorizer = authorizer,
       _sourceReader = sourceReader,
       _fingerprintVerifier = fingerprintVerifier,
       _draftStore = draftStore,
       _clock = clock;

  final BillingInvoiceDraftAuthorizer _authorizer;
  final BillingBillableSourceReader _sourceReader;
  final BillingBillableSourceFingerprintVerifier _fingerprintVerifier;
  final BillingInvoiceDraftStore _draftStore;
  final DateTime Function() _clock;

  Future<BillingInvoiceDraftReceipt> createFromSource({
    required BillingScope scope,
    required BillingInvoiceDraftRequest request,
  }) async {
    await _authorizer.authorizeCreateDraft(
      scope: scope,
      request: request,
    );

    final source = await _sourceReader.readSource(
      scope: scope,
      reference: request.sourceReference,
    );
    if (source.tenantId != scope.tenantId ||
        source.legalEntityId != scope.legalEntityId) {
      throw const BillingInvoiceDraftConflict('source_scope_mismatch');
    }
    if (source.sourceSystem != request.sourceReference.sourceSystem ||
        source.sourceType != request.sourceReference.sourceType ||
        source.sourceId != request.sourceReference.sourceId ||
        source.sourceRevision != request.sourceReference.sourceRevision) {
      throw const BillingInvoiceDraftConflict('source_revision_mismatch');
    }

    await _fingerprintVerifier.verify(source);

    final snapshot = BillingInvoiceDraftSnapshot(
      draftId: request.draftId,
      tenantId: scope.tenantId,
      legalEntityId: scope.legalEntityId,
      source: source,
      roundingPolicyCode: request.roundingPolicyCode,
      localeCode: request.localeCode,
      paymentTerms: request.paymentTerms,
      dueAt: request.dueAt,
    );
    final stored = await _draftStore.createOrReplay(
      scope: scope,
      snapshot: snapshot,
      createdAt: _clock().toUtc(),
    );
    if (stored.snapshot.draftId != request.draftId ||
        stored.snapshot.tenantId != scope.tenantId ||
        stored.snapshot.legalEntityId != scope.legalEntityId) {
      throw StateError('Draft store returned a mismatched draft identity or scope.');
    }
    return BillingInvoiceDraftReceipt(
      snapshot: stored.snapshot,
      revision: stored.revision,
      replayed: stored.replayed,
    );
  }
}

/// Reuse of a draft ID with changed source content or draft terms.
final class BillingInvoiceDraftConflict implements Exception {
  const BillingInvoiceDraftConflict(this.code);

  final String code;

  @override
  String toString() => 'BillingInvoiceDraftConflict($code)';
}

void _required(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be empty.');
  }
}

void _optionalRequired(String? value, String field) {
  if (value != null && value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must be null or non-empty.');
  }
}
