/// Lifecycle state of a financial reporting period.
enum FinancialPeriodStatus { open, closed, reopened }

/// Product-neutral financial period definition with inclusive calendar dates.
///
/// Date boundaries are compared as calendar dates; timezone conversion belongs
/// to the application boundary and must happen before constructing this value.
class FinancialPeriod {
  FinancialPeriod({
    required this.key,
    required this.label,
    required this.startsOn,
    required this.endsOn,
    this.status = FinancialPeriodStatus.open,
  }) {
    if (key.trim().isEmpty) throw ArgumentError.value(key, 'key', 'must not be empty');
    if (label.trim().isEmpty) throw ArgumentError.value(label, 'label', 'must not be empty');
    if (_date(startsOn).isAfter(_date(endsOn))) {
      throw ArgumentError('Financial period start must not be after its end.');
    }
  }

  final String key;
  final String label;
  final DateTime startsOn;
  final DateTime endsOn;
  final FinancialPeriodStatus status;

  bool contains(DateTime date) {
    final value = _date(date);
    return !value.isBefore(_date(startsOn)) && !value.isAfter(_date(endsOn));
  }

  bool overlaps(FinancialPeriod other) {
    return !_date(endsOn).isBefore(_date(other.startsOn)) &&
        !_date(other.endsOn).isBefore(_date(startsOn));
  }

  FinancialPeriod close() {
    if (status == FinancialPeriodStatus.closed) {
      throw StateError('Financial period is already closed.');
    }
    return FinancialPeriod(key: key, label: label, startsOn: startsOn,
      endsOn: endsOn, status: FinancialPeriodStatus.closed);
  }

  FinancialPeriod reopen({required String reason}) {
    if (status != FinancialPeriodStatus.closed) {
      throw StateError('Only a closed financial period can be reopened.');
    }
    if (reason.trim().isEmpty) {
      throw ArgumentError.value(reason, 'reason', 'is required to reopen a period');
    }
    return FinancialPeriod(key: key, label: label, startsOn: startsOn,
      endsOn: endsOn, status: FinancialPeriodStatus.reopened);
  }

  static DateTime _date(DateTime value) => DateTime(value.year, value.month, value.day);
}

/// Validates period definitions as a collection, including duplicate keys and
/// overlapping date ranges. The caller supplies only one legal-entity scope.
List<String> validateFinancialPeriods(Iterable<FinancialPeriod> periods) {
  final items = periods.toList(growable: false);
  final issues = <String>[];
  final keys = <String>{};
  for (final period in items) {
    if (!keys.add(period.key)) issues.add('Duplicate financial period key: ${period.key}.');
  }
  for (var i = 0; i < items.length; i++) {
    for (var j = i + 1; j < items.length; j++) {
      if (items[i].overlaps(items[j])) {
        issues.add('Financial periods ${items[i].key} and ${items[j].key} overlap.');
      }
    }
  }
  return List.unmodifiable(issues);
}
