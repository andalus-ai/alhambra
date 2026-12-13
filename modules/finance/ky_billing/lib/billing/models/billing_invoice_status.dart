enum BillingInvoiceStatus { draft, pending, paid, overdue, voided }

extension BillingInvoiceStatusX on BillingInvoiceStatus {
  String get label {
    switch (this) {
      case BillingInvoiceStatus.draft:
        return 'Draft';
      case BillingInvoiceStatus.pending:
        return 'Pending';
      case BillingInvoiceStatus.paid:
        return 'Paid';
      case BillingInvoiceStatus.overdue:
        return 'Overdue';
      case BillingInvoiceStatus.voided:
        return 'Voided';
    }
  }

  bool get isCollectable {
    switch (this) {
      case BillingInvoiceStatus.pending:
      case BillingInvoiceStatus.overdue:
        return true;
      case BillingInvoiceStatus.draft:
      case BillingInvoiceStatus.paid:
      case BillingInvoiceStatus.voided:
        return false;
    }
  }

  bool get isClosed {
    switch (this) {
      case BillingInvoiceStatus.paid:
      case BillingInvoiceStatus.voided:
        return true;
      case BillingInvoiceStatus.draft:
      case BillingInvoiceStatus.pending:
      case BillingInvoiceStatus.overdue:
        return false;
    }
  }
}

/// Parses a known persisted or wire status without inventing a fallback.
///
/// Returns null for an unknown value so callers can quarantine the record,
/// surface a compatibility error, or apply an explicit versioned migration.
BillingInvoiceStatus? tryParseBillingInvoiceStatus(String value) {
  final normalized = _normalizeBillingInvoiceStatus(value);
  if (normalized.isEmpty) return null;

  for (final status in BillingInvoiceStatus.values) {
    if (status.name == normalized || status.label.toLowerCase() == normalized) {
      return status;
    }
  }
  return null;
}

/// Parses a known status or throws when the value is not recognized.
///
/// Use this at persistence and integration boundaries where silently treating
/// an unknown value as a collectable invoice would be unsafe.
BillingInvoiceStatus parseBillingInvoiceStatusStrict(String value) {
  final parsed = tryParseBillingInvoiceStatus(value);
  if (parsed != null) return parsed;

  throw FormatException('Unknown billing invoice status.', value);
}

/// Legacy compatibility parser.
///
/// This preserves the historical unknown-value-to-pending fallback for
/// existing callers. New persistence and integration code must use
/// [parseBillingInvoiceStatusStrict] or [tryParseBillingInvoiceStatus].
@Deprecated(
  'Use parseBillingInvoiceStatusStrict or tryParseBillingInvoiceStatus. '
  'Unknown values must not silently become pending.',
)
BillingInvoiceStatus parseBillingInvoiceStatus(String value) {
  return tryParseBillingInvoiceStatus(value) ?? BillingInvoiceStatus.pending;
}

String _normalizeBillingInvoiceStatus(String value) {
  return value.trim().toLowerCase().replaceAll('-', '_');
}
