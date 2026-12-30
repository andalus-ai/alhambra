import 'billing_billable_source_snapshot.dart';

/// Immutable, editable-until-issued invoice draft content.
///
/// The source snapshot is frozen when the draft is created. Editing a draft
/// must create a new revision through the application/persistence boundary;
/// it must never mutate the original billable source evidence.
final class BillingInvoiceDraftSnapshot {
  BillingInvoiceDraftSnapshot({
    required this.draftId,
    required this.tenantId,
    required this.legalEntityId,
    required this.source,
    required this.roundingPolicyCode,
    this.localeCode,
    this.paymentTerms,
    DateTime? dueAt,
  }) : dueAt = dueAt?.toUtc() {
    _required(draftId, 'draftId');
    _required(tenantId, 'tenantId');
    _required(legalEntityId, 'legalEntityId');
    _required(roundingPolicyCode, 'roundingPolicyCode');
    _optionalRequired(localeCode, 'localeCode');
    _optionalRequired(paymentTerms, 'paymentTerms');
    if (source.tenantId != tenantId ||
        source.legalEntityId != legalEntityId) {
      throw ArgumentError('Draft scope must match billable source scope.');
    }
  }

  static const int schemaVersion = 1;

  final String draftId;
  final String tenantId;
  final String legalEntityId;
  final BillingBillableSourceSnapshot source;
  final String roundingPolicyCode;
  final String? localeCode;
  final String? paymentTerms;
  final DateTime? dueAt;

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'draftId': draftId,
    'tenantId': tenantId,
    'legalEntityId': legalEntityId,
    'source': source.toJson(),
    'roundingPolicyCode': roundingPolicyCode,
    'localeCode': localeCode,
    'paymentTerms': paymentTerms,
    'dueAt': dueAt?.toIso8601String(),
  };

  factory BillingInvoiceDraftSnapshot.fromJson(Map<String, Object?> json) {
    const keys = {
      'schemaVersion',
      'draftId',
      'tenantId',
      'legalEntityId',
      'source',
      'roundingPolicyCode',
      'localeCode',
      'paymentTerms',
      'dueAt',
    };
    if (json.keys.toSet().difference(keys).isNotEmpty ||
        !json.keys.toSet().containsAll(keys)) {
      throw const FormatException('Invalid Billing draft snapshot fields.');
    }
    if (json['schemaVersion'] != schemaVersion) {
      throw FormatException(
        'Unsupported Billing draft schema version.',
        json['schemaVersion'],
      );
    }
    return BillingInvoiceDraftSnapshot(
      draftId: _string(json['draftId'], 'draftId'),
      tenantId: _string(json['tenantId'], 'tenantId'),
      legalEntityId: _string(json['legalEntityId'], 'legalEntityId'),
      source: BillingBillableSourceSnapshot.fromJson(
        _object(json['source'], 'source'),
      ),
      roundingPolicyCode: _string(
        json['roundingPolicyCode'],
        'roundingPolicyCode',
      ),
      localeCode: _optionalString(json['localeCode'], 'localeCode'),
      paymentTerms: _optionalString(json['paymentTerms'], 'paymentTerms'),
      dueAt: json['dueAt'] == null
          ? null
          : _date(json['dueAt'], 'dueAt'),
    );
  }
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

String _string(Object? value, String field) {
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$field must be a non-empty string.', value);
  }
  return value;
}

String? _optionalString(Object? value, String field) {
  if (value == null) return null;
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$field must be null or a non-empty string.', value);
  }
  return value;
}

DateTime _date(Object? value, String field) {
  if (value is! String) {
    throw FormatException('$field must be a timezone-qualified ISO-8601 string.', value);
  }
  final parsed = DateTime.tryParse(value);
  if (!RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(value) || parsed == null) {
    throw FormatException('$field must be a timezone-qualified ISO-8601 string.', value);
  }
  return parsed.toUtc();
}

Map<String, Object?> _object(Object? value, String field) {
  if (value is! Map) throw FormatException('$field must be an object.', value);
  try {
    return Map<String, Object?>.from(value);
  } on Object catch (error) {
    throw FormatException('$field must have string keys.', error);
  }
}
