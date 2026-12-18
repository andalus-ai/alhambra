import 'package:flutter_test/flutter_test.dart';
import 'package:ky_fnb_core/ky_fnb_core.dart';
import 'package:ky_fnb_production/ky_fnb_production.dart';

void main() {
  FnbRecipe recipe({bool linked = true}) => FnbRecipe(
    id: 'rendang',
    name: 'Rendang',
    categoryId: 'mains',
    stationId: 'stove',
    prepMinutes: 20,
    fireMinutes: 40,
    yieldQuantity: 4,
    yieldUnit: 'portions',
    ingredients: [
      FnbRecipeIngredient(
        inventoryItemId: 'legacy-stock-row-rice',
        productId: linked ? 'product-rice' : null,
        name: 'Rice',
        quantity: 1.5,
        unit: 'kg',
      ),
      FnbRecipeIngredient(
        inventoryItemId: 'legacy-stock-row-spice',
        productId: 'product-spice',
        name: 'Spice paste',
        quantity: 300,
        unit: 'g',
      ),
    ],
  );

  FnbProductionBatchPlan plan({
    double targetYield = 10,
    bool linked = true,
  }) => FnbProductionBatchPlan.fromRecipe(
    batchId: 'batch-001',
    idempotencyKey: 'reserve-batch-001',
    recipeRevision: 'rev-7',
    warehouseId: 'central-kitchen',
    recipe: recipe(linked: linked),
    targetYieldQuantity: targetYield,
  );

  test('scales ingredient demand without changing declared units', () {
    final result = plan();

    expect(result.batchId, 'batch-001');
    expect(result.recipeRevision, 'rev-7');
    expect(result.warehouseId, 'central-kitchen');
    expect(result.yieldUnit, 'portions');
    expect(result.scalingFactor, 2.5);
    expect(result.ingredientDemands[0].quantity, 3.75);
    expect(result.ingredientDemands[0].unit, 'kg');
    expect(result.ingredientDemands[1].quantity, 750);
    expect(result.ingredientDemands[1].unit, 'g');
    expect(result.isInventoryResolvable, isTrue);
  });

  test('missing canonical product links remain unresolved', () {
    final result = plan(linked: false);

    expect(result.hasUnresolvedProductReferences, isTrue);
    expect(result.isInventoryResolvable, isFalse);
    expect(result.unresolvedIngredientCount, 1);
    expect(
      result.ingredientDemands.first.inventoryItemId,
      'legacy-stock-row-rice',
    );
  });

  test('rejects invalid yield and missing idempotency or warehouse scope', () {
    expect(() => plan(targetYield: 0), throwsArgumentError);
    expect(
      () => FnbProductionBatchPlan.fromRecipe(
        batchId: 'batch-002',
        idempotencyKey: ' ',
        recipeRevision: 'rev-7',
        warehouseId: 'warehouse',
        recipe: recipe(),
        targetYieldQuantity: 2,
      ),
      throwsArgumentError,
    );
    expect(
      () => FnbProductionBatchPlan.fromRecipe(
        batchId: 'batch-002',
        idempotencyKey: 'reserve-2',
        recipeRevision: 'rev-7',
        warehouseId: ' ',
        recipe: recipe(),
        targetYieldQuantity: 2,
      ),
      throwsArgumentError,
    );
  });

  test('rejects non-finite target yield', () {
    expect(() => plan(targetYield: double.infinity), throwsArgumentError);
    expect(() => plan(targetYield: double.nan), throwsArgumentError);
  });
}
