/// An exact non-negative decimal quantity represented without floating point.
///
/// The represented value is [coefficient] / 10^[scale]. Unit conversion is
/// deliberately outside this value type.
final class InventoryQuantity implements Comparable<InventoryQuantity> {
  InventoryQuantity({
    required this.coefficient,
    required this.scale,
  }) {
    if (coefficient < 0) {
      throw ArgumentError.value(coefficient, 'coefficient', 'Must be >= 0.');
    }
    if (scale < 0 || scale > 9) {
      throw ArgumentError.value(scale, 'scale', 'Must be between 0 and 9.');
    }
  }

  final int coefficient;
  final int scale;

  bool get isZero => coefficient == 0;

  InventoryQuantity subtract(InventoryQuantity other) {
    _requireSameScale(other);
    if (other.coefficient > coefficient) {
      throw StateError('Quantity subtraction cannot produce a negative value.');
    }
    return InventoryQuantity(
      coefficient: coefficient - other.coefficient,
      scale: scale,
    );
  }

  InventoryQuantity add(InventoryQuantity other) {
    _requireSameScale(other);
    return InventoryQuantity(
      coefficient: coefficient + other.coefficient,
      scale: scale,
    );
  }

  @override
  int compareTo(InventoryQuantity other) {
    _requireSameScale(other);
    return coefficient.compareTo(other.coefficient);
  }

  void _requireSameScale(InventoryQuantity other) {
    if (scale != other.scale) {
      throw ArgumentError('Quantity scales must match; convert explicitly.');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is InventoryQuantity &&
      other.coefficient == coefficient &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(coefficient, scale);

  @override
  String toString() => 'InventoryQuantity($coefficient, scale: $scale)';
}
