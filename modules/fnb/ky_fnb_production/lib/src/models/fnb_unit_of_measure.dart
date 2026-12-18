enum FnbMeasurementDimension { mass, volume, count, length, time }

class FnbUnitOfMeasure {
  const FnbUnitOfMeasure({required this.id, required this.symbol, required this.dimension, required this.decimalPlaces});
  final String id;
  final String symbol;
  final FnbMeasurementDimension dimension;
  final int decimalPlaces;
}

class FnbUnitConversion {
  const FnbUnitConversion({required this.fromUnitId, required this.toUnitId, required this.numerator, required this.denominator, required this.version});
  final String fromUnitId;
  final String toUnitId;
  final int numerator;
  final int denominator;
  final String version;
}

class FnbConvertedQuantity {
  const FnbConvertedQuantity({required this.quantity, required this.fromUnitId, required this.toUnitId, required this.conversionVersion, required this.decimalPlaces});
  final double quantity;
  final String fromUnitId;
  final String toUnitId;
  final String conversionVersion;
  final int decimalPlaces;
}

/// Immutable, versioned conversion catalog. Only explicit same-dimension rules apply.
class FnbUnitCatalog {
  FnbUnitCatalog({required this.version, required Iterable<FnbUnitOfMeasure> units, required Iterable<FnbUnitConversion> conversions})
      : units = _indexUnits(units), conversions = List.unmodifiable(conversions) {
    if (version.trim().isEmpty) throw ArgumentError.value(version, 'version');
    final seen = <String>{};
    for (final rule in this.conversions) {
      final from = this.units[rule.fromUnitId];
      final to = this.units[rule.toUnitId];
      if (from == null || to == null || from.dimension != to.dimension || rule.numerator <= 0 || rule.denominator <= 0 || rule.version.trim().isEmpty || rule.fromUnitId == rule.toUnitId) {
        throw ArgumentError('Invalid unit conversion rule.');
      }
      if (!seen.add('${rule.fromUnitId}->${rule.toUnitId}')) throw ArgumentError('Duplicate unit conversion rule.');
    }
  }
  final String version;
  final Map<String, FnbUnitOfMeasure> units;
  final List<FnbUnitConversion> conversions;

  FnbConvertedQuantity convert({required double quantity, required String fromUnitId, required String toUnitId}) {
    if (!quantity.isFinite || quantity < 0) throw ArgumentError.value(quantity, 'quantity');
    final from = units[fromUnitId];
    final to = units[toUnitId];
    if (from == null || to == null) throw ArgumentError('Unknown unit.');
    if (from.dimension != to.dimension) throw ArgumentError('Cannot convert across dimensions.');
    var value = quantity;
    if (fromUnitId != toUnitId) {
      final direct = conversions.where((r) => r.fromUnitId == fromUnitId && r.toUnitId == toUnitId);
      final reverse = conversions.where((r) => r.fromUnitId == toUnitId && r.toUnitId == fromUnitId);
      if (direct.length == 1) { value *= direct.single.numerator / direct.single.denominator; }
      else if (reverse.length == 1) { value *= reverse.single.denominator / reverse.single.numerator; }
      else { throw ArgumentError('No explicit conversion is registered.'); }
    }
    var scale = 1;
    for (var i = 0; i < to.decimalPlaces; i++) { scale *= 10; }
    final rounded = (value * scale).round() / scale;
    if (!rounded.isFinite) throw ArgumentError('Converted quantity is out of range.');
    return FnbConvertedQuantity(quantity: rounded, fromUnitId: fromUnitId, toUnitId: toUnitId, conversionVersion: version, decimalPlaces: to.decimalPlaces);
  }

  static Map<String, FnbUnitOfMeasure> _indexUnits(Iterable<FnbUnitOfMeasure> values) {
    final result = <String, FnbUnitOfMeasure>{};
    for (final unit in values) {
      if (unit.id.trim().isEmpty || unit.symbol.trim().isEmpty || unit.decimalPlaces < 0 || unit.decimalPlaces > 9 || result.containsKey(unit.id)) throw ArgumentError('Invalid or duplicate unit.');
      result[unit.id] = unit;
    }
    return Map.unmodifiable(result);
  }
}

FnbUnitCatalog createFnbMetricUnitCatalog({String version = 'metric-v1'}) {
  const units = [
    FnbUnitOfMeasure(id: 'mg', symbol: 'mg', dimension: FnbMeasurementDimension.mass, decimalPlaces: 0),
    FnbUnitOfMeasure(id: 'g', symbol: 'g', dimension: FnbMeasurementDimension.mass, decimalPlaces: 0),
    FnbUnitOfMeasure(id: 'kg', symbol: 'kg', dimension: FnbMeasurementDimension.mass, decimalPlaces: 3),
    FnbUnitOfMeasure(id: 'ml', symbol: 'ml', dimension: FnbMeasurementDimension.volume, decimalPlaces: 0),
    FnbUnitOfMeasure(id: 'l', symbol: 'L', dimension: FnbMeasurementDimension.volume, decimalPlaces: 3),
    FnbUnitOfMeasure(id: 'piece', symbol: 'pc', dimension: FnbMeasurementDimension.count, decimalPlaces: 0),
  ];
  return FnbUnitCatalog(version: version, units: units, conversions: const [
    FnbUnitConversion(fromUnitId: 'mg', toUnitId: 'g', numerator: 1, denominator: 1000, version: 'metric-v1'),
    FnbUnitConversion(fromUnitId: 'g', toUnitId: 'kg', numerator: 1, denominator: 1000, version: 'metric-v1'),
    FnbUnitConversion(fromUnitId: 'ml', toUnitId: 'l', numerator: 1, denominator: 1000, version: 'metric-v1'),
  ]);
}