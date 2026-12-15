import 'currency_code.dart';
import 'money_rounding.dart';

/// Maximum supported decimal scale for a Money value or operation.
const int maxMoneyScale = 1000;

/// Exact monetary value represented as coefficient × 10^(-scale).
///
/// No binary floating-point input or implicit rounding is accepted.
final class Money implements Comparable<Money> {
  factory Money({
    required CurrencyCode currency,
    required BigInt coefficient,
    required int scale,
  }) {
    final normalized = _normalizeCoefficient(coefficient, scale);
    return Money._(currency, normalized.$1, normalized.$2);
  }

  Money._(this.currency, this._coefficient, this.scale);

  factory Money.zero(CurrencyCode currency) =>
      Money(currency: currency, coefficient: BigInt.zero, scale: 0);

  factory Money.fromMajorUnits({
    required CurrencyCode currency,
    required BigInt units,
  }) => Money(currency: currency, coefficient: units, scale: 0);

  factory Money.fromMinorUnits({
    required CurrencyCode currency,
    required BigInt units,
    required int minorUnitExponent,
  }) {
    _validateScale(minorUnitExponent);
    return Money(
      currency: currency,
      coefficient: units,
      scale: minorUnitExponent,
    );
  }

  /// Parses a canonical decimal string without exponent notation.
  factory Money.parse({required CurrencyCode currency, required String value}) {
    final match = RegExp(r'^([+-]?)(\d+)(?:\.(\d+))?$').firstMatch(value);
    if (match == null) {
      throw FormatException('Invalid canonical decimal amount.', value);
    }
    final sign = match.group(1) == '-' ? -BigInt.one : BigInt.one;
    final whole = match.group(2)!;
    final fraction = match.group(3) ?? '';
    final digits = '$whole$fraction';
    final coefficient = sign * BigInt.parse(digits);
    return Money(
      currency: currency,
      coefficient: coefficient,
      scale: fraction.length,
    );
  }

  /// Strict versioned-boundary representation.
  ///
  /// The enclosing schema owns the version. This value codec deliberately
  /// accepts only currency/coefficient/scale and rejects JSON doubles.
  factory Money.fromJson(Map<String, Object?> json) {
    const requiredKeys = {'currency', 'coefficient', 'scale'};
    if (json.keys.toSet().difference(requiredKeys).isNotEmpty ||
        !json.keys.toSet().containsAll(requiredKeys)) {
      throw const FormatException(
        'Money JSON must contain exactly currency, coefficient and scale.',
      );
    }
    final currency = json['currency'];
    final coefficient = json['coefficient'];
    final scale = json['scale'];
    if (currency is! String ||
        coefficient is! String ||
        scale is! int ||
        scale < 0 ||
        scale > maxMoneyScale) {
      throw const FormatException('Invalid Money JSON field types or values.');
    }
    if (!RegExp(r'^-?(0|[1-9]\d*)$').hasMatch(coefficient)) {
      throw FormatException(
        'Invalid canonical integer coefficient.',
        coefficient,
      );
    }
    return Money(
      currency: CurrencyCode(currency),
      coefficient: BigInt.parse(coefficient),
      scale: scale,
    );
  }

  final CurrencyCode currency;
  final BigInt _coefficient;
  final int scale;

  BigInt get coefficient => _coefficient;

  Money add(Money other) {
    _requireSameCurrency(other);
    final targetScale = scale > other.scale ? scale : other.scale;
    return Money(
      currency: currency,
      coefficient:
          _coefficient * _powerOfTen(targetScale - scale) +
          other._coefficient * _powerOfTen(targetScale - other.scale),
      scale: targetScale,
    );
  }

  Money subtract(Money other) {
    _requireSameCurrency(other);
    final targetScale = scale > other.scale ? scale : other.scale;
    return Money(
      currency: currency,
      coefficient:
          _coefficient * _powerOfTen(targetScale - scale) -
          other._coefficient * _powerOfTen(targetScale - other.scale),
      scale: targetScale,
    );
  }

  Money negate() =>
      Money(currency: currency, coefficient: -_coefficient, scale: scale);

  Money abs() => _coefficient.isNegative ? negate() : this;

  Money roundToScale({
    required int targetScale,
    required MoneyRoundingMode mode,
  }) {
    _validateScale(targetScale);
    if (targetScale >= scale) {
      return Money(
        currency: currency,
        coefficient: _coefficient * _powerOfTen(targetScale - scale),
        scale: targetScale,
      );
    }
    return Money(
      currency: currency,
      coefficient: divideAndRound(
        _coefficient,
        _powerOfTen(scale - targetScale),
        mode,
      ),
      scale: targetScale,
    );
  }

  /// Multiplies by an exact rational ratio and rounds once to [targetScale].
  Money multiplyRatio({
    required BigInt numerator,
    required BigInt denominator,
    required int targetScale,
    required MoneyRoundingMode mode,
  }) {
    _validateScale(targetScale);
    if (denominator == BigInt.zero) {
      throw ArgumentError.value(
        denominator,
        'denominator',
        'Must not be zero.',
      );
    }
    final exponent = targetScale - scale;
    final scaledNumerator = exponent >= 0
        ? _coefficient * numerator * _powerOfTen(exponent)
        : _coefficient * numerator;
    final scaledDenominator = exponent >= 0
        ? denominator
        : denominator * _powerOfTen(-exponent);
    return Money(
      currency: currency,
      coefficient: divideAndRound(scaledNumerator, scaledDenominator, mode),
      scale: targetScale,
    );
  }

  int compareTo(Money other) {
    _requireSameCurrency(other);
    final targetScale = scale > other.scale ? scale : other.scale;
    final left = _coefficient * _powerOfTen(targetScale - scale);
    final right = other._coefficient * _powerOfTen(targetScale - other.scale);
    return left.compareTo(right);
  }

  Map<String, Object> toJson() => {
    'currency': currency.value,
    'coefficient': _coefficient.toString(),
    'scale': scale,
  };

  void _requireSameCurrency(Money other) {
    if (currency != other.currency) {
      throw ArgumentError(
        'Currency mismatch: ${currency.value} and ${other.currency.value}.',
      );
    }
  }

  static void _validateScale(int scale) {
    if (scale < 0 || scale > maxMoneyScale) {
      throw RangeError.range(scale, 0, maxMoneyScale, 'scale');
    }
  }

  static BigInt _powerOfTen(int exponent) {
    _validateScale(exponent);
    return BigInt.from(10).pow(exponent);
  }

  static (BigInt, int) _normalizeCoefficient(BigInt coefficient, int scale) {
    _validateScale(scale);
    if (coefficient == BigInt.zero) return (BigInt.zero, 0);
    var normalizedCoefficient = coefficient;
    var normalizedScale = scale;
    while (normalizedScale > 0 &&
        normalizedCoefficient.remainder(BigInt.from(10)) == BigInt.zero) {
      normalizedCoefficient ~/= BigInt.from(10);
      normalizedScale--;
    }
    return (normalizedCoefficient, normalizedScale);
  }

  @override
  bool operator ==(Object other) =>
      other is Money &&
      other.currency == currency &&
      other._coefficient == _coefficient &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(currency, _coefficient, scale);

  @override
  String toString() {
    if (scale == 0) return '${_coefficient} ${currency.value}';
    final negative = _coefficient.isNegative;
    final digits = _coefficient.abs().toString().padLeft(scale + 1, '0');
    final split = digits.length - scale;
    final amount = '${digits.substring(0, split)}.${digits.substring(split)}';
    return '${negative ? '-' : ''}$amount ${currency.value}';
  }
}
