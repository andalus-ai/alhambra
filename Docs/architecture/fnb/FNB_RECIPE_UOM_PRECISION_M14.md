# F&B Recipe Units and Quantity Precision (M14)

## Goal
Provide a safe, versioned conversion boundary for recipe and production planning without creating another Commerce Product or Inventory unit master.

## Ownership
- Commerce Product owns canonical product identity.
- Commerce Inventory owns stock quantities, reservations, consumption, waste and movements.
- F&B Core owns recipe and ingredient definitions.
- ky_fnb_production owns production planning and the optional conversion policy.
- Hosts own persistence, trusted scope, authorization and transaction boundaries.

## Contract
- Units have stable IDs, symbols, physical dimensions and target precision.
- Conversion rules use positive integer numerator/denominator ratios.
- Catalogs are immutable and versioned.
- Conversion requires an explicit direct or reverse rule and matching dimensions.
- Rounding occurs once at target-unit precision; results record policy version.
- Unknown legacy units remain unchanged until explicitly mapped.

## Safety
- Never infer kg-to-litre conversions; density is ingredient-specific.
- Never infer supplier package sizes or count-to-weight conversions.
- In-memory doubles are planning values only; Inventory adapters must map to decimal/fixed-point ledger values.
- Recipe demand is not a stock movement.

## Included
- FnbUnitOfMeasure, FnbMeasurementDimension, FnbUnitConversion, FnbConvertedQuantity and FnbUnitCatalog.
- Conservative metric defaults for mg/g/kg, ml/l and piece.
- Tests for conversion, reverse conversion, precision, dimensions and invalid inputs.

## Deferred
- Supplier packaging, ingredient density, yield-loss policies, lot/expiry traceability, UI and Inventory persistence integration.

## Validation
Run dart format lib test, flutter analyze and flutter test from modules/fnb/ky_fnb_production. These commands have not been run in this remote repository-edit workflow.