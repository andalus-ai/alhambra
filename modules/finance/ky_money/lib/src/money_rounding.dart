/// Explicit rounding modes for operations that reduce decimal scale.
enum MoneyRoundingMode {
  /// Round midpoint ties away from zero.
  halfUp,

  /// Round midpoint ties to the nearest even integer.
  halfEven,

  /// Discard the fractional part toward zero.
  towardZero,

  /// Round toward negative infinity.
  floor,

  /// Round toward positive infinity.
  ceiling,
}

/// Exact integer division with an explicit rounding policy.
BigInt divideAndRound(
  BigInt numerator,
  BigInt denominator,
  MoneyRoundingMode mode,
) {
  if (denominator == BigInt.zero) {
    throw ArgumentError.value(denominator, 'denominator', 'Must not be zero.');
  }

  var n = numerator;
  var d = denominator;
  if (d.isNegative) {
    n = -n;
    d = -d;
  }

  final quotient = n ~/ d;
  final remainder = n.remainder(d);
  if (remainder == BigInt.zero) return quotient;

  switch (mode) {
    case MoneyRoundingMode.towardZero:
      return quotient;
    case MoneyRoundingMode.floor:
      return n.isNegative ? quotient - BigInt.one : quotient;
    case MoneyRoundingMode.ceiling:
      return n.isNegative ? quotient : quotient + BigInt.one;
    case MoneyRoundingMode.halfUp:
      return remainder.abs() * BigInt.from(2) >= d
          ? quotient + (n.isNegative ? -BigInt.one : BigInt.one)
          : quotient;
    case MoneyRoundingMode.halfEven:
      final comparison = remainder.abs() * BigInt.from(2);
      if (comparison < d) return quotient;
      if (comparison > d || quotient.isOdd) {
        return quotient + (n.isNegative ? -BigInt.one : BigInt.one);
      }
      return quotient;
  }
}
