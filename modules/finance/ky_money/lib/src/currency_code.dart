/// Validated ISO-4217-shaped alphabetic currency identifier.
///
/// This validates syntax only. It does not assert that a code is currently
/// assigned, active, or valid for a particular transaction date.
final class CurrencyCode {
  CurrencyCode(String value) : value = _validate(value);

  final String value;

  static String _validate(String value) {
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(value)) {
      throw FormatException(
        'Currency code must be three uppercase ASCII letters.',
        value,
      );
    }
    return value;
  }

  @override
  String toString() => value;

  @override
  bool operator ==(Object other) =>
      other is CurrencyCode && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// Optional immutable currency presentation/catalog metadata.
///
/// The minor-unit exponent is metadata, not an instruction to round every
/// calculation or display to that scale.
final class CurrencyDefinition {
  CurrencyDefinition({
    required this.code,
    required this.name,
    required this.minorUnitExponent,
    this.symbol,
    this.catalogVersion,
  }) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'Must not be blank.');
    }
    if (minorUnitExponent < 0 || minorUnitExponent > 9) {
      throw RangeError.range(minorUnitExponent, 0, 9, 'minorUnitExponent');
    }
  }

  final CurrencyCode code;
  final String name;
  final int minorUnitExponent;
  final String? symbol;
  final String? catalogVersion;
}
