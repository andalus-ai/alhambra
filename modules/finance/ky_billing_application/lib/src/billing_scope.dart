/// Trusted identity and tenant boundary resolved by the host.
 ///
 /// Values must come from the authenticated host context, never from route
 /// parameters, invoice payloads, local selection state or navigation metadata.
final class BillingScope {
  BillingScope({
    required this.tenantId,
    required this.legalEntityId,
    required this.actorId,
  }) {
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
    if (actorId.trim().isEmpty) {
      throw ArgumentError.value(actorId, 'actorId', 'Must not be empty.');
    }
  }

  final String tenantId;
  final String legalEntityId;
  final String actorId;
}
