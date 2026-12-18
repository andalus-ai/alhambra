import 'package:ky_fnb_core/ky_fnb_core.dart';

/// A scaled, immutable demand line for one ingredient product.
class FnbProductionIngredientDemand {
  const FnbProductionIngredientDemand({
    required this.inventoryItemId,
    required this.productId,
    required this.name,
    required this.quantity,
    required this.unit,
    this.preparationNote,
  });

  /// Legacy, location-specific hint; never an authorization input.
  final String inventoryItemId;
  final String? productId;
  final String name;
  final double quantity;
  final String unit;
  final String? preparationNote;

  bool get hasProductReference => productId?.trim().isNotEmpty ?? false;
}

/// Pure production demand derived from a recipe and target yield.
///
/// This is not a persisted production batch or an Inventory reservation.
class FnbProductionBatchPlan {
  FnbProductionBatchPlan._({
    required this.batchId,
    required this.idempotencyKey,
    required this.recipeId,
    required this.recipeRevision,
    required this.warehouseId,
    required this.targetYieldQuantity,
    required this.recipeYieldQuantity,
    required this.yieldUnit,
    required this.ingredientDemands,
  });

  factory FnbProductionBatchPlan.fromRecipe({
    required String batchId,
    required String idempotencyKey,
    required String recipeRevision,
    required String warehouseId,
    required FnbRecipe recipe,
    required double targetYieldQuantity,
  }) {
    _requireText(batchId, 'batchId');
    _requireText(idempotencyKey, 'idempotencyKey');
    _requireText(recipeRevision, 'recipeRevision');
    _requireText(warehouseId, 'warehouseId');
    _requireText(recipe.id, 'recipe.id');
    _requireText(recipe.yieldUnit, 'recipe.yieldUnit');

    if (!targetYieldQuantity.isFinite || targetYieldQuantity <= 0) {
      throw ArgumentError.value(
        targetYieldQuantity,
        'targetYieldQuantity',
        'Must be finite and greater than zero.',
      );
    }
    if (!recipe.yieldQuantity.isFinite || recipe.yieldQuantity <= 0) {
      throw ArgumentError.value(
        recipe.yieldQuantity,
        'recipe.yieldQuantity',
        'Must be finite and greater than zero.',
      );
    }

    final factor = targetYieldQuantity / recipe.yieldQuantity;
    final demands = recipe.ingredients.map((ingredient) {
      if (!ingredient.quantity.isFinite || ingredient.quantity <= 0) {
        throw ArgumentError.value(
          ingredient.quantity,
          'ingredient.quantity',
          'Must be finite and greater than zero.',
        );
      }
      _requireText(ingredient.unit, 'ingredient.unit');
      _requireText(ingredient.inventoryItemId, 'ingredient.inventoryItemId');

      return FnbProductionIngredientDemand(
        inventoryItemId: ingredient.inventoryItemId,
        productId: ingredient.productId,
        name: ingredient.name,
        quantity: ingredient.quantity * factor,
        unit: ingredient.unit,
        preparationNote: ingredient.preparationNote,
      );
    }).toList(growable: false);

    return FnbProductionBatchPlan._(
      batchId: batchId.trim(),
      idempotencyKey: idempotencyKey.trim(),
      recipeId: recipe.id,
      recipeRevision: recipeRevision.trim(),
      warehouseId: warehouseId.trim(),
      targetYieldQuantity: targetYieldQuantity,
      recipeYieldQuantity: recipe.yieldQuantity,
      yieldUnit: recipe.yieldUnit,
      ingredientDemands: List.unmodifiable(demands),
    );
  }

  final String batchId;
  final String idempotencyKey;
  final String recipeId;
  final String recipeRevision;
  final String warehouseId;
  final double targetYieldQuantity;
  final double recipeYieldQuantity;
  final String yieldUnit;
  final List<FnbProductionIngredientDemand> ingredientDemands;

  double get scalingFactor => targetYieldQuantity / recipeYieldQuantity;

  bool get hasUnresolvedProductReferences =>
      ingredientDemands.any((line) => !line.hasProductReference);

  bool get isInventoryResolvable =>
      ingredientDemands.isNotEmpty && !hasUnresolvedProductReferences;

  int get unresolvedIngredientCount =>
      ingredientDemands.where((line) => !line.hasProductReference).length;

  static void _requireText(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'Must not be empty.');
    }
  }
}
