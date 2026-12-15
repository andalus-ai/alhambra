import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  final idr = CurrencyCode('IDR');
  final usd = CurrencyCode('USD');

  group('Money exact representation', () {
    test('parses decimal strings exactly and normalizes trailing zeros', () {
      final value = Money.parse(currency: idr, value: '00125.0500');
      expect(value.coefficient, BigInt.from(12505));
      expect(value.scale, 2);
      expect(value.toString(), '125.05 IDR');
    });

    test('supports arbitrary precision coefficients', () {
      final value = Money.parse(
        currency: idr,
        value: '999999999999999999999999999999.99',
      );
      expect(value.coefficient.toString(), '99999999999999999999999999999999');
    });

    test('rejects malformed decimal and floating point JSON values', () {
      expect(
        () => Money.parse(currency: idr, value: '1e3'),
        throwsFormatException,
      );
      expect(
        () =>
            Money.fromJson({'currency': 'IDR', 'coefficient': 100, 'scale': 2}),
        throwsFormatException,
      );
    });

    test('adds and compares only within one currency', () {
      final left = Money.parse(currency: idr, value: '10.25');
      final right = Money.parse(currency: idr, value: '0.75');
      expect(left.add(right).toString(), '11 IDR');
      expect(left.compareTo(right), greaterThan(0));
      expect(left.subtract(right).toString(), '9.5 IDR');
      expect(
        Money.parse(currency: idr, value: '1.20'),
        Money.parse(currency: idr, value: '1.2'),
      );
      expect(
        () => left.add(Money.parse(currency: usd, value: '1')),
        throwsArgumentError,
      );
      expect(
        () => left.compareTo(Money.parse(currency: usd, value: '1')),
        throwsArgumentError,
      );
    });

    test('serializes and round-trips canonical coefficient and scale', () {
      final value = Money.parse(currency: idr, value: '-123.450');
      final restored = Money.fromJson(value.toJson());
      expect(restored, value);
      expect(value.toJson(), {
        'currency': 'IDR',
        'coefficient': '-12345',
        'scale': 2,
      });
    });
  });

  group('Money rounding', () {
    test('supports all named modes for positive and negative ties', () {
      final positive = Money.parse(currency: idr, value: '1.25');
      final negative = Money.parse(currency: idr, value: '-1.25');

      expect(
        positive
            .roundToScale(targetScale: 1, mode: MoneyRoundingMode.halfUp)
            .toString(),
        '1.3 IDR',
      );
      expect(
        negative
            .roundToScale(targetScale: 1, mode: MoneyRoundingMode.halfUp)
            .toString(),
        '-1.3 IDR',
      );
      expect(
        positive
            .roundToScale(targetScale: 1, mode: MoneyRoundingMode.halfEven)
            .toString(),
        '1.2 IDR',
      );
      expect(
        negative
            .roundToScale(targetScale: 1, mode: MoneyRoundingMode.halfEven)
            .toString(),
        '-1.2 IDR',
      );
      expect(
        Money.parse(currency: idr, value: '1.35')
            .roundToScale(targetScale: 1, mode: MoneyRoundingMode.halfEven)
            .toString(),
        '1.4 IDR',
      );
      expect(
        Money.parse(currency: idr, value: '-1.35')
            .roundToScale(targetScale: 1, mode: MoneyRoundingMode.halfEven)
            .toString(),
        '-1.4 IDR',
      );
      expect(
        negative
            .roundToScale(targetScale: 1, mode: MoneyRoundingMode.towardZero)
            .toString(),
        '-1.2 IDR',
      );
      expect(
        negative
            .roundToScale(targetScale: 1, mode: MoneyRoundingMode.floor)
            .toString(),
        '-1.3 IDR',
      );
      expect(
        positive
            .roundToScale(targetScale: 1, mode: MoneyRoundingMode.ceiling)
            .toString(),
        '1.3 IDR',
      );
      expect(
        negative
            .roundToScale(targetScale: 1, mode: MoneyRoundingMode.ceiling)
            .toString(),
        '-1.2 IDR',
      );
    });

    test('multiplies exact rational ratios with explicit rounding', () {
      final value = Money.parse(currency: idr, value: '10.00');
      expect(
        value
            .multiplyRatio(
              numerator: BigInt.from(1),
              denominator: BigInt.from(3),
              targetScale: 2,
              mode: MoneyRoundingMode.halfUp,
            )
            .toString(),
        '3.33 IDR',
      );
    });

    test('rejects division by zero', () {
      expect(
        () => divideAndRound(BigInt.one, BigInt.zero, MoneyRoundingMode.halfUp),
        throwsArgumentError,
      );
    });
  });

  group('Currency metadata', () {
    test('validates code syntax and exponent range', () {
      expect(() => CurrencyCode('usd'), throwsFormatException);
      expect(() => CurrencyCode('US'), throwsFormatException);
      expect(
        () => CurrencyDefinition(
          code: idr,
          name: 'Indonesian Rupiah',
          minorUnitExponent: 10,
        ),
        throwsRangeError,
      );
    });
  });
}
