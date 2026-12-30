import 'package:ky_billing_domain/ky_billing_domain.dart';

import 'billing_scope.dart';

/// A requested replacement of editable draft terms; source evidence is fixed.
final class BillingInvoiceDraftRevisionRequest {
  BillingInvoiceDraftRevisionRequest({
    required this.draftId,
    required this.expectedRevision,
    required this.roundingPolicyCode,
    this.localeCode,
    this.paymentTerms,
    this.dueAt,
  }) {
    _required(draftId, 'draftId');
    _required(roundingPolicyCode, 'roundingPolicyCode');
    if (expectedRevision <= 0) {
      throw ArgumentError.value(expectedRevision, 'expectedRevision');
    }
    _optionalRequired(localeCode, 'localeCode');
    _optionalRequired(paymentTerms, 'paymentTerms');
  }

  final String draftId;
  final int expectedRevision;
  final String roundingPolicyCode;
  final String? localeCode;
  final String? paymentTerms;
  final DateTime? dueAt;
}

abstract interface class BillingInvoiceDraftRevisionAuthorizer {
  Future<void> authorizeRevise({
    required BillingScope scope,
    required BillingInvoiceDraftRevisionRequest request,
  });
}

abstract interface class BillingInvoiceDraftRevisionStore {
  Future<BillingInvoiceDraftStoreResult> revise({
    required BillingScope scope,
    required String draftId,
    required int expectedRevision,
    required BillingInvoiceDraftSnapshot replacement,
    required DateTime revisedAt,
  });
}

/// Coordinates a scoped, authorized compare-and-swap draft revision.
final class BillingInvoiceDraftRevisionCoordinator {
  const BillingInvoiceDraftRevisionCoordinator({
    required BillingInvoiceDraftRevisionAuthorizer authorizer,
    required BillingInvoiceDraftStore draftReader,
    required BillingInvoiceDraftRevisionStore revisionStore,
    required DateTime Function() clock,
  }) : _authorizer = authorizer,
       _draftReader = draftReader,
       _revisionStore = revisionStore,
       _clock = clock;

  final BillingInvoiceDraftRevisionAuthorizer _authorizer;
  final BillingInvoiceDraftStore _draftReader;
  final BillingInvoiceDraftRevisionStore _revisionStore;
  final DateTime Function() _clock;

  Future<BillingInvoiceDraftReceipt> revise({
    required BillingScope scope,
    required BillingInvoiceDraftRevisionRequest request,
  }) async {
    await _authorizer.authorizeRevise(scope: scope, request: request);
    final current = await _draftReader.readCurrent(
      scope: scope,
      draftId: request.draftId,
    );
    if (current.revision != request.expectedRevision) {
      throw BillingInvoiceDraftRevisionConflict(
        expected: request.expectedRevision,
        actual: current.revision,
      );
    }
    final replacement = BillingInvoiceDraftSnapshot(
      draftId: current.snapshot.draftId,
      tenantId: current.snapshot.tenantId,
      legalEntityId: current.snapshot.legalEntityId,
      source: current.snapshot.source,
      roundingPolicyCode: request.roundingPolicyCode,
      localeCode: request.localeCode,
      paymentTerms: request.paymentTerms,
      dueAt: request.dueAt,
    );
    final stored = await _revisionStore.revise(
      scope: scope,
      draftId: request.draftId,
      expectedRevision: request.expectedRevision,
      replacement: replacement,
      revisedAt: _clock().toUtc(),
    );
    if (stored.snapshot.source.toJson().toString() !=
        current.snapshot.source.toJson().toString()) {
      throw StateError('Draft revision store changed immutable source evidence.');
    }
    return BillingInvoiceDraftReceipt(
      snapshot: stored.snapshot,
      revision: stored.revision,
      replayed: stored.replayed,
    );
  }
}

/// Read port required by the revision coordinator.
abstract interface class BillingInvoiceDraftStore {
  Future<BillingInvoiceDraftStoreResult> readCurrent({
    required BillingScope scope,
    required String draftId,
  });
}

/// Result shared with the existing create coordinator/store.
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

final class BillingInvoiceDraftRevisionConflict implements Exception {
  const BillingInvoiceDraftRevisionConflict({
    required this.expected,
    required this.actual,
  });
  final int expected;
  final int actual;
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
