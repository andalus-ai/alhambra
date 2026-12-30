import 'package:ky_money/ky_money.dart';

import 'billing_invoice_snapshot.dart';
import 'billing_invoice_money_totals.dart';

/// Immutable commercial evidence supplied by an authorized billable source.
///
/// This is a source snapshot, not an invoice and not a pricing engine. The
/// producer calculates prices, discounts and tax before publishing it. Billing
/// preserves the exact amounts and evidence; it never recalculates them.
final class BillingBillableSourceSnapshot {
  BillingBillableSourceSnapshot({
    required this.sourceSystem,
    required this.sourceType,
    required this.sourceId,
    required this.sourceRevision,
    required this.tenantId,
    required this.legalEntityId,
    required DateTime pricedAt,
    required this.pricingPolicyVersion,
    required this.fingerprintAlgorithm,
    required this.contentFingerprint,
    required this.seller,
    required this.billTo,
    required List<BillingInvoiceLineSnapshot> lines,
    required this.totals,
    List<BillingInvoiceTaxEvidence> taxEvidence = const [],
  }) : pricedAt = pricedAt.toUtc(),
       lines = List.unmodifiable(lines),
       taxEvidence = List.unmodifiable(taxEvidence) {
    _required(sourceSystem, 'sourceSystem');
    _required(sourceType, 'sourceType');
    _required(sourceId, 'sourceId');
    _required(sourceRevision, 'sourceRevision');
    _required(tenantId, 'tenantId');
    _required(legalEntityId, 'legalEntityId');
    _required(pricingPolicyVersion, 'pricingPolicyVersion');
    _required(fingerprintAlgorithm, 'fingerprintAlgorithm');
    _required(contentFingerprint, 'contentFingerprint');

    if (seller.role != BillingInvoicePartyRole.seller ||
        billTo.role != BillingInvoicePartyRole.billTo) {
      throw ArgumentError('Billable source seller and billTo roles are mandatory.');
    }
    if (lines.isEmpty) {
      throw ArgumentError('A billable source must contain at least one line.');
    }

    final lineIds = <String>{};
    var subtotal = Money.zero(totals.currency);
    var discount = Money.zero(totals.currency);
    var tax = Money.zero(totals.currency);
    var total = Money.zero(totals.currency);
    for (final line in lines) {
      if (!lineIds.add(line.lineId)) {
        throw ArgumentError('Billable source line IDs must be unique.');
      }
      for (final amount in [
        line.unitPrice,
        line.subtotal,
        line.discount,
        line.tax,
        line.total,
      ]) {
        _sameCurrency(amount, totals.currency, 'source line amount');
      }
      subtotal = subtotal.add(line.subtotal);
      discount = discount.add(line.discount);
      tax = tax.add(line.tax);
      total = total.add(line.total);
    }
    if (subtotal.compareTo(totals.subtotal) != 0 ||
        discount.compareTo(totals.discount) != 0 ||
        tax.compareTo(totals.tax) != 0 ||
        total.compareTo(totals.total) != 0) {
      throw ArgumentError('Billable source lines must reconcile to source totals.');
    }

    final evidenceIds = <String>{};
    var evidencedTax = Money.zero(totals.currency);
    for (final evidence in taxEvidence) {
      if (!evidenceIds.add(evidence.evidenceId)) {
        throw ArgumentError('Billable source tax evidence IDs must be unique.');
      }
      _sameCurrency(evidence.taxableBase, totals.currency, 'taxable base');
      _sameCurrency(evidence.taxAmount, totals.currency, 'tax evidence amount');
      evidencedTax = evidencedTax.add(evidence.taxAmount);
    }
    if (evidencedTax.compareTo(totals.tax) != 0) {
      throw ArgumentError('Billable source tax evidence must reconcile to source tax.');
    }
  }

  static const int schemaVersion = 1;

  final String sourceSystem;
  final String sourceType;
  final String sourceId;
  final String sourceRevision;
  final String tenantId;
  final String legalEntityId;
  final DateTime pricedAt;
  final String pricingPolicyVersion;
  final String fingerprintAlgorithm;
  final String contentFingerprint;
  final BillingInvoicePartySnapshot seller;
  final BillingInvoicePartySnapshot billTo;
  final List<BillingInvoiceLineSnapshot> lines;
  final BillingInvoiceMoneyTotals totals;
  final List<BillingInvoiceTaxEvidence> taxEvidence;

  /// Stable, human-readable source locator. It is not an authorization token.
  String get sourceReference => '$sourceSystem:$sourceType:$sourceId@$sourceRevision';

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'sourceSystem': sourceSystem,
    'sourceType': sourceType,
    'sourceId': sourceId,
    'sourceRevision': sourceRevision,
    'tenantId': tenantId,
    'legalEntityId': legalEntityId,
    'pricedAt': pricedAt.toIso8601String(),
    'pricingPolicyVersion': pricingPolicyVersion,
    'fingerprintAlgorithm': fingerprintAlgorithm,
    'contentFingerprint': contentFingerprint,
    'seller': seller.toJson(),
    'billTo': billTo.toJson(),
    'lines': lines.map((line) => line.toJson()).toList(),
    'totals': totals.toJson(),
    'taxEvidence': taxEvidence.map((evidence) => evidence.toJson()).toList(),
  };

  factory BillingBillableSourceSnapshot.fromJson(Map<String, Object?> json) {
    _exactKeys(json, {
      'schemaVersion', 'sourceSystem', 'sourceType', 'sourceId',
      'sourceRevision', 'tenantId', 'legalEntityId', 'pricedAt',
      'pricingPolicyVersion', 'fingerprintAlgorithm', 'contentFingerprint',
      'seller', 'billTo', 'lines', 'totals', 'taxEvidence',
    });
    if (json['schemaVersion'] != schemaVersion) {
      throw FormatException(
        'Unsupported billable source schema version.',
        json['schemaVersion'],
      );
    }
    return BillingBillableSourceSnapshot(
      sourceSystem: _string(json['sourceSystem'], 'sourceSystem'),
      sourceType: _string(json['sourceType'], 'sourceType'),
      sourceId: _string(json['sourceId'], 'sourceId'),
      sourceRevision: _string(json['sourceRevision'], 'sourceRevision'),
      tenantId: _string(json['tenantId'], 'tenantId'),
      legalEntityId: _string(json['legalEntityId'], 'legalEntityId'),
      pricedAt: _date(json['pricedAt'], 'pricedAt'),
      pricingPolicyVersion: _string(json['pricingPolicyVersion'], 'pricingPolicyVersion'),
      fingerprintAlgorithm: _string(json['fingerprintAlgorithm'], 'fingerprintAlgorithm'),
      contentFingerprint: _string(json['contentFingerprint'], 'contentFingerprint'),
      seller: BillingInvoicePartySnapshot.fromJson(_object(json['seller'], 'seller')),
      billTo: BillingInvoicePartySnapshot.fromJson(_object(json['billTo'], 'billTo')),
      lines: _objects(json['lines'], 'lines').map(BillingInvoiceLineSnapshot.fromJson).toList(),
      totals: BillingInvoiceMoneyTotals.fromJson(_object(json['totals'], 'totals')),
      taxEvidence: _objects(json['taxEvidence'], 'taxEvidence')
          .map(BillingInvoiceTaxEvidence.fromJson).toList(),
    );
  }
}

void _required(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be empty.');
  }
}

void _sameCurrency(Money amount, CurrencyCode currency, String field) {
  if (amount.currency != currency) {
    throw ArgumentError('$field currency must match source currency.');
  }
}

void _exactKeys(Map<String, Object?> json, Set<String> keys) {
  if (json.keys.toSet().difference(keys).isNotEmpty ||
      !json.keys.toSet().containsAll(keys)) {
    throw const FormatException('Invalid billable source snapshot fields.');
  }
}

String _string(Object? value, String field) {
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$field must be a non-empty string.', value);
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

List<Map<String, Object?>> _objects(Object? value, String field) {
  if (value is! List) throw FormatException('$field must be a list.', value);
  return value.map((item) => _object(item, field)).toList();
}
