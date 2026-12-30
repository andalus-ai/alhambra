import 'package:ky_billing_domain/ky_billing_domain.dart';

import 'billing_scope.dart';

/// Stable, version-specific locator for a billable source document.
///
/// A revision is mandatory: resolving "latest" would make retries dependent on
/// mutable upstream state and could change invoice content between attempts.
final class BillingBillableSourceReference {
  BillingBillableSourceReference({
    required this.sourceSystem,
    required this.sourceType,
    required this.sourceId,
    required this.sourceRevision,
  }) {
    _required(sourceSystem, 'sourceSystem');
    _required(sourceType, 'sourceType');
    _required(sourceId, 'sourceId');
    _required(sourceRevision, 'sourceRevision');
  }

  final String sourceSystem;
  final String sourceType;
  final String sourceId;
  final String sourceRevision;
}

/// Host-injected port for resolving an authorized, immutable billable source.
///
/// Implementations must authenticate and authorize the actor for the source,
/// constrain the lookup by tenant and legal entity, and return only the exact
/// requested revision. They must not accept scope from an untrusted payload.
/// A missing, inaccessible, stale or cross-scope source must fail closed.
abstract interface class BillingBillableSourceReader {
  Future<BillingBillableSourceSnapshot> readSource({
    required BillingScope scope,
    required BillingBillableSourceReference reference,
  });
}

void _required(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be empty.');
  }
}
