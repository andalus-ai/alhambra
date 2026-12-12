/// Persisted POS order payload schema. Do not change without a versioned
/// migration that can read existing offline orders.
const posOrderPayloadSchemaVersion = 'kaysir.pos.order.v1';

/// Serializable, host-neutral representation of a POS order submission.
///
/// [payload] contains the immutable order snapshot prepared by the application
/// mapper. The domain package does not know about Product, Customer, Payment,
/// Terminal or other host-owned models.
class POSOrderPayloadEnvelope {
  final String schemaVersion;
  final String idempotencyKey;
  final String source;
  final DateTime preparedAt;
  final Map<String, Object?> payload;

  const POSOrderPayloadEnvelope({
    required this.schemaVersion,
    required this.idempotencyKey,
    required this.source,
    required this.preparedAt,
    required this.payload,
  });

  factory POSOrderPayloadEnvelope.fromJson(Map<String, Object?> json) {
    return POSOrderPayloadEnvelope(
      schemaVersion: _requiredString(json, 'schemaVersion'),
      idempotencyKey: _requiredString(json, 'idempotencyKey'),
      source: _requiredString(json, 'source'),
      preparedAt: DateTime.parse(_requiredString(json, 'preparedAt')),
      payload: _requiredMap(json, 'payload'),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'idempotencyKey': idempotencyKey,
      'source': source,
      'preparedAt': preparedAt.toIso8601String(),
      'payload': payload,
    };
  }
}

String _requiredString(Map<String, Object?> json, String field) {
  final value = json[field];
  if (value is String && value.trim().isNotEmpty) return value;

  throw FormatException('Missing required string field "$field".');
}

Map<String, Object?> _requiredMap(Map<String, Object?> json, String field) {
  final value = json[field];
  if (value is Map) return _jsonMap(value, field);

  throw FormatException('Missing required map field "$field".');
}

Map<String, Object?> _jsonMap(Map<Object?, Object?> value, String field) {
  return Map<String, Object?>.unmodifiable(
    value.map((key, value) {
      if (key is! String) {
        throw FormatException('Map field "$field" contains a non-string key.');
      }

      return MapEntry(key, _jsonValue(value));
    }),
  );
}

Object? _jsonValue(Object? value) {
  if (value == null || value is String || value is num || value is bool) {
    return value;
  }
  if (value is List) {
    return List<Object?>.unmodifiable(value.map(_jsonValue));
  }
  if (value is Map) {
    return _jsonMap(value, 'payload');
  }

  return value.toString();
}
