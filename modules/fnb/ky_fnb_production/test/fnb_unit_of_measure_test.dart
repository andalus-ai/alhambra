import 'package:flutter_test/flutter_test.dart';
import 'package:ky_fnb_production/ky_fnb_production.dart';

void main() {
  final catalog = createFnbMetricUnitCatalog();
  test('converts metric units and applies target precision', () {
    expect(catalog.convert(quantity: 1500, fromUnitId: 'g', toUnitId: 'kg').quantity, 1.5);
    expect(catalog.convert(quantity: 1250, fromUnitId: 'ml', toUnitId: 'l').quantity, 1.25);
    expect(catalog.convert(quantity: 1.23456, fromUnitId: 'kg', toUnitId: 'g').quantity, 1235);
    expect(catalog.convert(quantity: 2, fromUnitId: 'kg', toUnitId: 'g').quantity, 2000);
  });
  test('does not infer density or package conversions', () {
    expect(() => catalog.convert(quantity: 1, fromUnitId: 'kg', toUnitId: 'l'), throwsArgumentError);
    expect(() => catalog.convert(quantity: 1, fromUnitId: 'kg', toUnitId: 'piece'), throwsArgumentError);
  });
  test('rejects invalid quantities and unknown units', () {
    expect(() => catalog.convert(quantity: double.nan, fromUnitId: 'g', toUnitId: 'kg'), throwsArgumentError);
    expect(() => catalog.convert(quantity: -1, fromUnitId: 'g', toUnitId: 'kg'), throwsArgumentError);
    expect(() => catalog.convert(quantity: 1, fromUnitId: 'box', toUnitId: 'g'), throwsArgumentError);
  });
  test('returns policy version and precision', () {
    final result = catalog.convert(quantity: 1500, fromUnitId: 'g', toUnitId: 'kg');
    expect(result.conversionVersion, 'metric-v1');
    expect(result.decimalPlaces, 3);
  });
  test('rejects cross-dimension and duplicate rules', () {
    expect(() => FnbUnitCatalog(version: 'bad', units: catalog.units.values, conversions: const [FnbUnitConversion(fromUnitId: 'kg', toUnitId: 'l', numerator: 1, denominator: 1, version: 'bad')]), throwsArgumentError);
    expect(() => FnbUnitCatalog(version: 'bad', units: catalog.units.values, conversions: const [FnbUnitConversion(fromUnitId: 'g', toUnitId: 'kg', numerator: 1, denominator: 1000, version: 'v1'), FnbUnitConversion(fromUnitId: 'g', toUnitId: 'kg', numerator: 1, denominator: 1000, version: 'v1')]), throwsArgumentError);
  });
}