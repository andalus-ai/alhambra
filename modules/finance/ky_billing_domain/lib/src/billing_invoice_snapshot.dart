import 'package:ky_money/ky_money.dart';

/// Immutable, versioned legal/business evidence captured when an invoice is
/// issued. It stores calculated amounts and tax evidence; it does not calculate
/// pricing, quantity, discount, tax, FX or accounting entries.
final class BillingInvoiceSnapshot {
  BillingInvoiceSnapshot({
    required this.invoiceId,
    required this.tenantId,
    required this.legalEntityId,
    required this.invoiceNumber,
    required DateTime issuedAt,
    DateTime? dueAt,
    required this.seller,
    required this.billTo,
    this.additionalParties = const [],
    required List<BillingInvoiceLineSnapshot> lines,
    required this.totals,
    this.taxEvidence = const [],
    required this.roundingPolicyCode,
    this.localeCode,
    this.paymentTerms,
    this.sourceReference,
  }) : issuedAt = issuedAt.toUtc(),
       dueAt = dueAt?.toUtc(),
       lines = List.unmodifiable(lines),
       additionalParties = List.unmodifiable(additionalParties),
       taxEvidence = List.unmodifiable(taxEvidence) {
    _required(invoiceId, 'invoiceId');
    _required(tenantId, 'tenantId');
    _required(legalEntityId, 'legalEntityId');
    _required(invoiceNumber, 'invoiceNumber');
    _required(roundingPolicyCode, 'roundingPolicyCode');
    _optionalRequired(localeCode, 'localeCode');
    _optionalRequired(paymentTerms, 'paymentTerms');
    _optionalRequired(sourceReference, 'sourceReference');
    if (lines.isEmpty) throw ArgumentError('An invoice needs at least one line.');
    if (seller.role != BillingInvoicePartyRole.seller ||
        billTo.role != BillingInvoicePartyRole.billTo) {
      throw ArgumentError('Seller and billTo party roles are mandatory.');
    }
    final roles = <BillingInvoicePartyRole>{seller.role, billTo.role};
    for (final party in additionalParties) {
      if (party.role == BillingInvoicePartyRole.seller ||
          party.role == BillingInvoicePartyRole.billTo ||
          !roles.add(party.role)) {
        throw ArgumentError('Invoice party roles must be unique.');
      }
    }

    final lineIds = <String>{};
    var subtotal = Money.zero(totals.currency);
    var discount = Money.zero(totals.currency);
    var tax = Money.zero(totals.currency);
    var total = Money.zero(totals.currency);
    for (final line in lines) {
      if (!lineIds.add(line.lineId)) throw ArgumentError('Invoice line IDs must be unique.');
      for (final amount in [line.unitPrice, line.subtotal, line.discount, line.tax, line.total]) {
        _sameCurrency(amount, totals.currency, 'line amount');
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
      throw ArgumentError('Invoice line amounts must reconcile exactly to invoice totals.');
    }

    final evidenceIds = <String>{};
    var evidencedTax = Money.zero(totals.currency);
    for (final evidence in taxEvidence) {
      if (!evidenceIds.add(evidence.evidenceId)) {
        throw ArgumentError('Tax evidence IDs must be unique.');
      }
      _sameCurrency(evidence.taxableBase, totals.currency, 'taxable base');
      _sameCurrency(evidence.taxAmount, totals.currency, 'tax evidence amount');
      evidencedTax = evidencedTax.add(evidence.taxAmount);
    }
    if (evidencedTax.compareTo(totals.tax) != 0) {
      throw ArgumentError('Tax evidence amounts must reconcile exactly to invoice tax.');
    }
  }

  static const int schemaVersion = 1;
  final String invoiceId;
  final String tenantId;
  final String legalEntityId;
  final String invoiceNumber;
  final DateTime issuedAt;
  final DateTime? dueAt;
  final BillingInvoicePartySnapshot seller;
  final BillingInvoicePartySnapshot billTo;
  final List<BillingInvoicePartySnapshot> additionalParties;
  final List<BillingInvoiceLineSnapshot> lines;
  final BillingInvoiceMoneyTotals totals;
  final List<BillingInvoiceTaxEvidence> taxEvidence;
  final String roundingPolicyCode;
  final String? localeCode;
  final String? paymentTerms;
  final String? sourceReference;

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'invoiceId': invoiceId,
    'tenantId': tenantId,
    'legalEntityId': legalEntityId,
    'invoiceNumber': invoiceNumber,
    'issuedAt': issuedAt.toIso8601String(),
    'dueAt': dueAt?.toUtc().toIso8601String(),
    'seller': seller.toJson(),
    'billTo': billTo.toJson(),
    'additionalParties': additionalParties.map((p) => p.toJson()).toList(),
    'lines': lines.map((line) => line.toJson()).toList(),
    'totals': totals.toJson(),
    'taxEvidence': taxEvidence.map((e) => e.toJson()).toList(),
    'roundingPolicyCode': roundingPolicyCode,
    'localeCode': localeCode,
    'paymentTerms': paymentTerms,
    'sourceReference': sourceReference,
  };

  factory BillingInvoiceSnapshot.fromJson(Map<String, Object?> json) {
    _exactKeys(json, {
      'schemaVersion', 'invoiceId', 'tenantId', 'legalEntityId',
      'invoiceNumber', 'issuedAt', 'dueAt', 'seller', 'billTo',
      'additionalParties', 'lines', 'totals', 'taxEvidence',
      'roundingPolicyCode', 'localeCode', 'paymentTerms', 'sourceReference',
    }, 'invoice snapshot');
    if (json['schemaVersion'] != schemaVersion) {
      throw FormatException('Unsupported invoice snapshot schema version.', json['schemaVersion']);
    }
    return BillingInvoiceSnapshot(
      invoiceId: _string(json['invoiceId'], 'invoiceId'),
      tenantId: _string(json['tenantId'], 'tenantId'),
      legalEntityId: _string(json['legalEntityId'], 'legalEntityId'),
      invoiceNumber: _string(json['invoiceNumber'], 'invoiceNumber'),
      issuedAt: _date(json['issuedAt'], 'issuedAt'),
      dueAt: json['dueAt'] == null ? null : _date(json['dueAt'], 'dueAt'),
      seller: BillingInvoicePartySnapshot.fromJson(_object(json['seller'], 'seller')),
      billTo: BillingInvoicePartySnapshot.fromJson(_object(json['billTo'], 'billTo')),
      additionalParties: _objects(json['additionalParties'], 'additionalParties')
          .map(BillingInvoicePartySnapshot.fromJson).toList(),
      lines: _objects(json['lines'], 'lines')
          .map(BillingInvoiceLineSnapshot.fromJson).toList(),
      totals: BillingInvoiceMoneyTotals.fromJson(_object(json['totals'], 'totals')),
      taxEvidence: _objects(json['taxEvidence'], 'taxEvidence')
          .map(BillingInvoiceTaxEvidence.fromJson).toList(),
      roundingPolicyCode: _string(json['roundingPolicyCode'], 'roundingPolicyCode'),
      localeCode: _optionalString(json['localeCode'], 'localeCode'),
      paymentTerms: _optionalString(json['paymentTerms'], 'paymentTerms'),
      sourceReference: _optionalString(json['sourceReference'], 'sourceReference'),
    );
  }
}

/// Party identity and postal address frozen at issue time.
final class BillingInvoicePartySnapshot {
  BillingInvoicePartySnapshot({
    required this.role,
    required this.partyId,
    required this.displayName,
    this.registrationIdentifiers = const {},
    required this.address,
  }) : registrationIdentifiers = Map.unmodifiable(registrationIdentifiers) {
    _required(partyId, 'partyId');
    _required(displayName, 'displayName');
    for (final entry in registrationIdentifiers.entries) {
      _required(entry.key, 'registration identifier type');
      _required(entry.value, 'registration identifier value');
    }
  }

  final BillingInvoicePartyRole role;
  final String partyId;
  final String displayName;
  final Map<String, String> registrationIdentifiers;
  final BillingInvoiceAddressSnapshot address;

  Map<String, Object?> toJson() => {
    'role': role.name,
    'partyId': partyId,
    'displayName': displayName,
    'registrationIdentifiers': registrationIdentifiers,
    'address': address.toJson(),
  };

  factory BillingInvoicePartySnapshot.fromJson(Map<String, Object?> json) {
    _exactKeys(json, {'role', 'partyId', 'displayName', 'registrationIdentifiers', 'address'}, 'party');
    final roleCode = _string(json['role'], 'party.role');
    final role = BillingInvoicePartyRole.values.where((v) => v.name == roleCode);
    if (role.length != 1) throw FormatException('Unknown invoice party role.', roleCode);
    final raw = _object(json['registrationIdentifiers'], 'registrationIdentifiers');
    final identifiers = <String, String>{};
    for (final entry in raw.entries) {
      identifiers[entry.key] = _string(entry.value, 'registration identifier');
    }
    return BillingInvoicePartySnapshot(
      role: role.single,
      partyId: _string(json['partyId'], 'partyId'),
      displayName: _string(json['displayName'], 'displayName'),
      registrationIdentifiers: identifiers,
      address: BillingInvoiceAddressSnapshot.fromJson(_object(json['address'], 'address')),
    );
  }
}

enum BillingInvoicePartyRole {
  seller, billTo, payer, recipient, beneficiary, provider, sponsor,
}

/// Postal address as it appeared on the issued document.
final class BillingInvoiceAddressSnapshot {
  BillingInvoiceAddressSnapshot({
    required this.countryCode,
    required List<String> addressLines,
    this.locality,
    this.administrativeArea,
    this.postalCode,
  }) : addressLines = List.unmodifiable(addressLines) {
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(countryCode)) {
      throw ArgumentError.value(countryCode, 'countryCode', 'Expected uppercase two-letter country code.');
    }
    if (addressLines.isEmpty || addressLines.any((line) => line.trim().isEmpty)) {
      throw ArgumentError('Address needs non-empty address lines.');
    }
  }

  final String countryCode;
  final List<String> addressLines;
  final String? locality;
  final String? administrativeArea;
  final String? postalCode;

  Map<String, Object?> toJson() => {
    'countryCode': countryCode,
    'addressLines': addressLines,
    'locality': locality,
    'administrativeArea': administrativeArea,
    'postalCode': postalCode,
  };

  factory BillingInvoiceAddressSnapshot.fromJson(Map<String, Object?> json) {
    _exactKeys(json, {'countryCode', 'addressLines', 'locality', 'administrativeArea', 'postalCode'}, 'address');
    return BillingInvoiceAddressSnapshot(
      countryCode: _string(json['countryCode'], 'countryCode'),
      addressLines: _stringList(json['addressLines'], 'addressLines'),
      locality: _optionalString(json['locality'], 'locality'),
      administrativeArea: _optionalString(json['administrativeArea'], 'administrativeArea'),
      postalCode: _optionalString(json['postalCode'], 'postalCode'),
    );
  }
}

/// Pre-calculated line amounts. Quantity is retained as a canonical decimal
/// string; this contract deliberately does not recompute unitPrice × quantity.
final class BillingInvoiceLineSnapshot {
  BillingInvoiceLineSnapshot({
    required this.lineId,
    required this.description,
    required this.quantity,
    this.unitCode,
    required this.unitPrice,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
  }) {
    _required(lineId, 'lineId');
    _required(description, 'description');
    if (!RegExp(r'^(0|[1-9]\d*)(\.\d+)?$').hasMatch(quantity) ||
        BigInt.parse(quantity.replaceAll('.', '')).compareTo(BigInt.zero) <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Expected a positive canonical decimal string.');
    }
    if (unitCode != null) _required(unitCode, 'unitCode');
    final zero = Money.zero(unitPrice.currency);
    if ([unitPrice, subtotal, discount, tax, total].any((v) => v.compareTo(zero) < 0) ||
        discount.compareTo(subtotal) > 0) {
      throw ArgumentError('Invoice line amounts must be non-negative and discount cannot exceed subtotal.');
    }
    if ([subtotal, discount, tax, total].any((v) => v.currency != unitPrice.currency)) {
      throw ArgumentError('Invoice line currencies must match.');
    }
    if (subtotal.subtract(discount).add(tax).compareTo(total) != 0) {
      throw ArgumentError('Invoice line total must equal subtotal minus discount plus tax.');
    }
  }

  final String lineId;
  final String description;
  final String quantity;
  final String? unitCode;
  final Money unitPrice;
  final Money subtotal;
  final Money discount;
  final Money tax;
  final Money total;

  Map<String, Object?> toJson() => {
    'lineId': lineId, 'description': description, 'quantity': quantity,
    'unitCode': unitCode, 'unitPrice': unitPrice.toJson(),
    'subtotal': subtotal.toJson(), 'discount': discount.toJson(),
    'tax': tax.toJson(), 'total': total.toJson(),
  };

  factory BillingInvoiceLineSnapshot.fromJson(Map<String, Object?> json) {
    _exactKeys(json, {'lineId', 'description', 'quantity', 'unitCode', 'unitPrice', 'subtotal', 'discount', 'tax', 'total'}, 'line');
    return BillingInvoiceLineSnapshot(
      lineId: _string(json['lineId'], 'lineId'),
      description: _string(json['description'], 'description'),
      quantity: _string(json['quantity'], 'quantity'),
      unitCode: _optionalString(json['unitCode'], 'unitCode'),
      unitPrice: _money(json['unitPrice'], 'unitPrice'),
      subtotal: _money(json['subtotal'], 'subtotal'),
      discount: _money(json['discount'], 'discount'),
      tax: _money(json['tax'], 'tax'),
      total: _money(json['total'], 'total'),
    );
  }
}

/// Tax evidence supplied by Tax or another authorized source. Billing preserves
/// it without deciding jurisdiction, rate, exemption or tax calculation.
final class BillingInvoiceTaxEvidence {
  BillingInvoiceTaxEvidence({
    required this.evidenceId,
    required this.jurisdictionCode,
    required this.taxTypeCode,
    required DateTime taxPointDate,
    required this.taxableBase,
    required this.taxAmount,
    required this.policyVersion,
    this.rateNumerator,
    this.rateDenominator,
    this.exemptionReason,
    this.sourceReference,
  }) : taxPointDate = taxPointDate.toUtc() {
    _required(evidenceId, 'evidenceId');
    _required(jurisdictionCode, 'jurisdictionCode');
    _required(taxTypeCode, 'taxTypeCode');
    _required(policyVersion, 'policyVersion');
    if ((rateNumerator == null) != (rateDenominator == null)) {
      throw ArgumentError('Tax rate numerator and denominator must be supplied together.');
    }
    if (rateNumerator != null &&
        (!RegExp(r'^-?(0|[1-9]\d*)$').hasMatch(rateNumerator!) ||
         !RegExp(r'^[1-9]\d*$').hasMatch(rateDenominator!))) {
      throw ArgumentError('Tax rate must use canonical integer numerator/denominator strings.');
    }
    if (taxableBase.currency != taxAmount.currency ||
        taxableBase.compareTo(Money.zero(taxableBase.currency)) < 0 ||
        taxAmount.compareTo(Money.zero(taxAmount.currency)) < 0) {
      throw ArgumentError('Tax evidence amounts must be non-negative and use one currency.');
    }
  }

  final String evidenceId;
  final String jurisdictionCode;
  final String taxTypeCode;
  final DateTime taxPointDate;
  final Money taxableBase;
  final Money taxAmount;
  final String policyVersion;
  final String? rateNumerator;
  final String? rateDenominator;
  final String? exemptionReason;
  final String? sourceReference;

  Map<String, Object?> toJson() => {
    'evidenceId': evidenceId, 'jurisdictionCode': jurisdictionCode,
    'taxTypeCode': taxTypeCode, 'taxPointDate': taxPointDate.toUtc().toIso8601String(),
    'taxableBase': taxableBase.toJson(), 'taxAmount': taxAmount.toJson(),
    'policyVersion': policyVersion, 'rateNumerator': rateNumerator,
    'rateDenominator': rateDenominator, 'exemptionReason': exemptionReason,
    'sourceReference': sourceReference,
  };

  factory BillingInvoiceTaxEvidence.fromJson(Map<String, Object?> json) {
    _exactKeys(json, {'evidenceId', 'jurisdictionCode', 'taxTypeCode', 'taxPointDate', 'taxableBase', 'taxAmount', 'policyVersion', 'rateNumerator', 'rateDenominator', 'exemptionReason', 'sourceReference'}, 'tax evidence');
    return BillingInvoiceTaxEvidence(
      evidenceId: _string(json['evidenceId'], 'evidenceId'),
      jurisdictionCode: _string(json['jurisdictionCode'], 'jurisdictionCode'),
      taxTypeCode: _string(json['taxTypeCode'], 'taxTypeCode'),
      taxPointDate: _date(json['taxPointDate'], 'taxPointDate'),
      taxableBase: _money(json['taxableBase'], 'taxableBase'),
      taxAmount: _money(json['taxAmount'], 'taxAmount'),
      policyVersion: _string(json['policyVersion'], 'policyVersion'),
      rateNumerator: _optionalString(json['rateNumerator'], 'rateNumerator'),
      rateDenominator: _optionalString(json['rateDenominator'], 'rateDenominator'),
      exemptionReason: _optionalString(json['exemptionReason'], 'exemptionReason'),
      sourceReference: _optionalString(json['sourceReference'], 'sourceReference'),
    );
  }
}

void _required(String? value, String field) {
  if (value == null || value.trim().isEmpty) throw ArgumentError.value(value, field, 'Must not be empty.');
}

void _optionalRequired(String? value, String field) {
  if (value != null && value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must be null or non-empty.');
  }
}

void _sameCurrency(Money value, CurrencyCode currency, String field) {
  if (value.currency != currency) throw ArgumentError(field + ' currency must match invoice currency.');
}

void _exactKeys(Map<String, Object?> json, Set<String> keys, String field) {
  if (json.keys.toSet().difference(keys).isNotEmpty ||
      !json.keys.toSet().containsAll(keys)) {
    throw FormatException('Invalid ' + field + ' fields; expected exactly ' + keys.join(', ') + '.');
  }
}

String _string(Object? value, String field) {
  if (value is! String || value.trim().isEmpty) throw FormatException(field + ' must be a non-empty string.', value);
  return value;
}

String? _optionalString(Object? value, String field) {
  if (value == null) return null;
  if (value is! String || value.trim().isEmpty) throw FormatException(field + ' must be null or a non-empty string.', value);
  return value;
}

DateTime _date(Object? value, String field) {
  if (value is! String) {
    throw FormatException(field + ' must be an ISO-8601 string.', value);
  }
  final parsed = DateTime.tryParse(value);
  if (!RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(value) || parsed == null) {
    throw FormatException(
      field + ' must be a valid timezone-qualified ISO-8601 date.',
      value,
    );
  }
  return parsed.toUtc();
}

Map<String, Object?> _object(Object? value, String field) {
  if (value is! Map) throw FormatException(field + ' must be an object.', value);
  try {
    return Map<String, Object?>.from(value);
  } on Object catch (error) {
    throw FormatException(field + ' must have string keys.', error);
  }
}

List<Map<String, Object?>> _objects(Object? value, String field) {
  if (value is! List) throw FormatException(field + ' must be a list.', value);
  return value.map((item) => _object(item, field)).toList();
}

List<String> _stringList(Object? value, String field) {
  if (value is! List || value.any((item) => item is! String)) {
    throw FormatException(field + ' must be a list of strings.', value);
  }
  return List<String>.from(value);
}

Money _money(Object? value, String field) => Money.fromJson(_object(value, field));
).hasMatch(value) || parsed == null) {
    throw FormatException(field + ' must be a valid timezone-qualified ISO-8601 date.', value);
  }
  return parsed.toUtc();
}

Map<String, Object?> _object(Object? value, String field) {
  if (value is! Map) throw FormatException(field + ' must be an object.', value);
  try {
    return Map<String, Object?>.from(value);
  } on Object catch (error) {
    throw FormatException(field + ' must have string keys.', error);
  }
}

List<Map<String, Object?>> _objects(Object? value, String field) {
  if (value is! List) throw FormatException(field + ' must be a list.', value);
  return value.map((item) => _object(item, field)).toList();
}

List<String> _stringList(Object? value, String field) {
  if (value is! List || value.any((item) => item is! String)) {
    throw FormatException(field + ' must be a list of strings.', value);
  }
  return List<String>.from(value);
}

Money _money(Object? value, String field) => Money.fromJson(_object(value, field));
