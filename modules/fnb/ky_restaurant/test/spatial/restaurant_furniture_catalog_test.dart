import 'package:flutter_test/flutter_test.dart';
import 'package:ky_restaurant/ky_restaurant.dart';

void main() {
  test('built-in shape definitions are valid normalized vector paths', () {
    expect(RestaurantFurnitureCatalog.shapes, isNotEmpty);
    for (final shape in RestaurantFurnitureCatalog.shapes) {
      expect(shape.validated(), same(shape));
    }
    expect(
      RestaurantFurnitureCatalog.shapes
          .map((shape) => shape.reference.assetId)
          .toSet()
          .length,
      RestaurantFurnitureCatalog.shapes.length,
    );
  });

  test('furniture presets have stable versioned IDs and millimetre dimensions', () {
    expect(RestaurantFurnitureCatalog.presets.length, greaterThanOrEqualTo(8));
    for (final preset in RestaurantFurnitureCatalog.presets) {
      expect(preset.validated(), same(preset));
      expect(preset.defaultWidthMm, greaterThan(0));
      expect(preset.defaultHeightMm, greaterThan(0));
      expect(preset.reference.version, 1);
    }
  });

  test('catalog lookup resolves a named preset', () {
    final counter = RestaurantFurnitureCatalog.byId(
      'alhambra.restaurant.furniture.counter',
    );
    expect(counter.name, 'Counter');
    expect(counter.defaultWidthMm, 1800);
    expect(counter.category, RestaurantFurnitureCategory.service);
  });

  test('furniture templates are not operational table or seat records', () {
    final chair = RestaurantFurnitureCatalog.byId(
      'alhambra.restaurant.furniture.chair',
    );
    expect(chair.category, RestaurantFurnitureCategory.seating);
    expect(chair.reference.assetId, isNotEmpty);
    // Presets describe reusable visuals only; placement still goes through
    // the host's RestaurantLayoutPlacementFactory and domain command path.
  });
}
