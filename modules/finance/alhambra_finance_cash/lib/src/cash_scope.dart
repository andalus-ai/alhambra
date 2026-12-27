/// Trusted tenant and legal-entity scope for every authoritative cash record.
///
/// Values must be resolved by the host from authenticated context. They are
/// never authorization claims when supplied by an untrusted client.
final class CashScope {
  CashScope({required this.tenantId, required this.legalEntityId}) {
    _required(tenantId, 'tenantId');
    _required(legalEntityId, 'legalEntityId');
  }

  final String tenantId;
  final String legalEntityId;

  @override
  bool operator ==(Object other) =>
      other is CashScope &&
      other.tenantId == tenantId &&
      other.legalEntityId == legalEntityId;

  @override
  int get hashCode => Object.hash(tenantId, legalEntityId);
}

void _required(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
