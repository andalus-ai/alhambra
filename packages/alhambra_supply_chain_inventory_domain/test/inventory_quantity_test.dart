import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'package:test/test.dart';

void main() {
  group('InventoryQuantity', () {
    test('adds and subtracts exact coefficients', () {
      final first = InventoryQuantity(coefficient: 1250, scale: 3);
      final second = InventoryQuantity(coefficient: 250, scale: 3);

      expect(first.add(second), InventoryQuantity(coefficient: 1500, scale: 3));
      expect(first.subtract(second), InventoryQuantity(coefficient: 1000, scale: 3));
    });

    test('rejects negative values and unsupported scales', () {
      expect(
        () => InventoryQuantity(coefficient: -1, scale: 0),
        throwsArgumentError,
      );
      expect(
        () => InventoryQuantity(coefficient: 1, scale: 10),
        throwsArgumentError,
      );
    });

    test('requires explicit scale alignment', () {
      final first = InventoryQuantity(coefficient: 100, scale: 2);
      final second = InventoryQuantity(coefficient: 1000, scale: 3);

      expect(() => first.add(second), throwsArgumentError);
      expect(() => first.compareTo(second), throwsArgumentError);
    });
  });
}
