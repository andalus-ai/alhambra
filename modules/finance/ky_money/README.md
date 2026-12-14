# ky_money

A Flutter-independent exact-money contract for Alhambra Finance.

## Value model

Money is represented by a validated uppercase currency code, arbitrary-precision
integer coefficient and non-negative decimal scale:

`value = coefficient × 10^(-scale)`.

Use decimal strings or coefficient/scale values at authoritative boundaries.
The package intentionally has no `double` constructor and rejects floating-point
JSON amounts. Currency-code validation checks syntax only; a host-provided,
versioned currency catalog must establish whether a code is assigned and valid
for a transaction date.

## Arithmetic

- Addition, subtraction and comparison require matching currency codes.
- Arithmetic is exact and does not round implicitly.
- `roundToScale` and `multiplyRatio` require a named rounding mode and target scale.
- Supported modes: half-up, half-even, toward-zero, floor and ceiling.
- The currency minor-unit exponent is metadata; calculation and display scales
  remain explicit and independent.

## Serialization

Canonical JSON uses string coefficient and integer scale:

```json
{"currency":"IDR","coefficient":"12505","scale":2}
```

The codec rejects unknown fields, malformed coefficients, invalid scales and
JSON numeric coefficients. The containing API/storage envelope must supply and
validate its own schema version. Legacy `double` conversion is deliberately
not provided; migration requires an explicit currency, scale and rounding rule.

## Boundaries

This package owns value semantics only. It does not own currency catalogs,
exchange-rate providers, tax, invoices, receivables, payments, ledger posting,
persistence, tenant authorization or UI.
