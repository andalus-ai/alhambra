# Finance Money and Currency Contract (M2-A)

**Status:** Contract implemented additively in `modules/finance/ky_money` (M2-B); consumer and persistence migrations remain unauthorized pending dependency-graph and compatibility evidence.  
**Scope:** Shared financial value semantics for all Alhambra capabilities.  
**Depends on:** Finance M0 ownership baseline and M1/M1-B dependency and persistence audit.

## 1. Decision

Define one Flutter-independent monetary contract owned by Finance foundation. All monetary capabilities may depend on this small contract without depending on Accounting UI, billing, POS, Commerce, Project, or the Alhambra host application.

The contract must represent values exactly, carry currency identity, and make every precision/rounding decision explicit. It must not use binary floating point for persisted or authoritative financial values.

## 2. Value model

### Currency

A currency definition is immutable metadata with at least:

- ISO 4217 alphabetic code (uppercase, validated).
- Display name and optional symbol/locale presentation metadata.
- Standard minor-unit exponent where defined by the authoritative currency catalog.
- Catalog/version provenance and effective-date metadata when currency definitions change.

Currency identity is its code plus the catalog semantics used by the operation. Do not infer accounting precision solely from UI formatting or the number of decimal places displayed.

### Money

Represent a monetary amount as:
- currency code;
- signed arbitrary-precision integer coefficient;
- non-negative decimal scale.

The numeric value is coefficient × 10^(-scale). A coefficient/scale representation avoids binary floating point and avoids assuming that all currencies or intermediate accounting calculations fit a machine integer minor-unit field.

The public API must provide explicit constructors/factories for integer major-unit values, integer minor-unit values with an explicit currency exponent, canonical decimal strings, and exact serialized coefficient/scale values.

Do not accept a double constructor or silently parse a JSON floating-point number as authoritative Money.

### Equality and arithmetic

- Addition and subtraction require identical currency codes and normalize scales without rounding.
- Comparison requires identical currency codes.
- Multiplication/division by ratios must declare a rounding policy and target scale.
- FX conversion must use a separately identified quote and explicit target scale/rounding policy.
- Aggregation across currencies is invalid unless an explicit conversion policy is supplied.
- Negative values may exist in adjustments/reversals and calculations; journal-line side and positive-line constraints are validated by Accounting, not hidden inside Money.

## 3. Precision and rounding

Keep these concepts separate:

1. Currency minor-unit exponent — standard currency metadata.
2. Accounting precision — precision accepted by the ledger/accounting policy.
3. Calculation precision — intermediate precision used during calculations.
4. Cash rounding — jurisdiction/payment-method-specific settlement adjustment.
5. Display precision — locale/UI formatting only.

A single global two-decimal-places rule is prohibited.

Rounding must be an explicit operation with a named policy, target scale and documented mode. The API must support at minimum half-up, half-even, toward-zero, floor and ceiling, and tests must cover positive and negative ties. No arithmetic operation may round implicitly.

## 4. Serialization contract

Canonical wire representation:

    {
      "currency": "IDR",
      "coefficient": "125050",
      "scale": 2
    }

- Coefficient is a base-10 string to preserve arbitrary precision across runtimes.
- Scale is a non-negative integer with a documented upper bound.
- Currency is an uppercase validated code.
- Reject unknown fields only where the enclosing schema is configured for strict validation; otherwise preserve forward compatibility at DTO boundaries.
- Never serialize authoritative values as JSON floating-point numbers.
- Existing legacy double payloads require an explicit versioned migration and documented rounding rule; never reinterpret them silently.

## 5. FX quote contract

FX is not Money and is not a currency catalog.

An immutable FX quote should carry base and quote currency codes; exact positive rate coefficient/scale or rational numerator/denominator; provider/source identity; observed-at and, where supplied, effective-at timestamps; quote ID and optional expiry/staleness metadata; and rate convention (units of quote currency per one unit of base currency).

Conversion returns a new Money value plus a conversion record referencing the quote and rounding policy. A failed provider request must remain unavailable/stale/error; mock rates may only be injected by explicit test/demo configuration and must never be returned as a successful production fallback.

## 6. Accounting integration boundary

The Money contract does not own chart of accounts, journal side, posting validation or ledger persistence; tenant/company authorization, accounting period locks or idempotency; invoices, receivables/payables, payment execution, cash sessions or wallet lifecycle; or tax jurisdiction policy and Syirkah profit allocation.

Accounting consumes Money and owns immutable journal draft/posting contracts; company/tenant and functional-currency scope; debit/credit balancing in a declared currency context; FX gain/loss and functional-currency translation policy; reversal/adjustment semantics and durable posting transactions.

Journal line drafts should reference stable account IDs, source identity and currency-bearing values. A balanced transaction must define whether lines are balanced in transaction currency, functional currency, or both; do not compare unlike currencies directly.

## 7. Proposed package boundary

Keep one canonical package for the shared value contract, provisionally named ky_finance_core or ky_money only after the M1 graph confirms package naming and consumer impact.

Suggested source separation:

- currency: currency code, immutable metadata and catalog interface.
- money: exact coefficient/scale value, arithmetic and rounding.
- fx: quote contract and conversion policy types; provider implementations remain adapters.
- serialization: canonical JSON codecs and schema version.
- accounting_contracts: only if the dependency graph confirms these contracts belong in a separate layer; avoid coupling Money to GL.

Do not create parallel Money types in POS, Commerce, Project or other Finance packages. Existing monetary models should adapt to this contract at explicit boundaries.

## 8. Required test matrix

- Currency code validation, unknown code and catalog version.
- Zero, positive, negative and very large coefficients.
- Scale normalization, trailing zero equivalence and exact comparison.
- Addition/subtraction across same and different currencies.
- Every rounding mode with positive and negative midpoint cases.
- Currency exponents 0, 2 and 3; calculation scale distinct from display scale.
- Division by zero and invalid/overflow scale handling.
- Canonical JSON round-trip and rejection of floating-point authoritative input.
- Legacy payload migration with explicit version, precision and rounding decisions.
- FX direction, stale quote, unavailable provider, quote provenance and conversion rounding.
- No dependency on Flutter, Material, Riverpod, UI, HTTP clients or host app.

## 9. Migration sequence

1. Complete and review the M1-B graph artifact and manual persistence/route/provider inventory.
2. Select the package name and dependency direction from actual consumer evidence.
3. Implement the value contract with tests before changing any consumer.
4. Add deprecated adapters/forwarding exports for discovered legacy import paths.
5. Migrate Accounting first; then Billing/Treasury/Wallet; then optional POS/Commerce/Project adapters.
6. Add versioned persistence and wire migrations for any stored legacy values.
7. Remove legacy double-based APIs only after consumer and persisted-data gates pass.

## 10. Explicit non-goals

- No exchange-rate provider implementation in the Money package.
- No Flutter converter screen in the Money package.
- No generic payment processor or wallet implementation.
- No ledger persistence or posting service in the Money package.
- No automatic conversion or implicit rounding.
- No deletion of legacy Finance files in M2-A.


## 11. M2-B implementation record

The initial value contract is implemented as the standalone, Flutter-independent
Dart package `modules/finance/ky_money`. The package boundary was selected after
inspecting the existing `ky_financial_core` manifest and source topology: that
package currently depends on Flutter, Riverpod and UI-oriented legacy source,
so placing the canonical value primitive there would violate the required
dependency direction.

Implemented:
- `CurrencyCode` validates uppercase three-letter syntax only; authoritative
  assignment/effective-date validation remains the responsibility of a
  versioned host currency catalog.
- `CurrencyDefinition` provides immutable optional metadata. Its minor-unit
  exponent is not an implicit rounding instruction.
- `Money` uses arbitrary-precision `BigInt` coefficient and bounded scale,
  normalizes trailing zeros, and supports exact same-currency addition,
  subtraction and comparison.
- Exact rational multiplication and scale reduction require an explicit
  target scale and one of the named rounding modes.
- Canonical JSON stores coefficient as a decimal string and rejects numeric
  coefficients, invalid types, invalid scale and unknown fields.

Not yet implemented: a versioned authoritative ISO currency catalog, FX quote
and conversion provenance, locale formatting, currency-aware legacy migration,
Billing/Accounting consumer adapters, persistence envelopes and package release
automation. The package has no consumer migrations in this milestone. Existing
legacy `double` DTOs and serialized shapes remain untouched.

The package test suite covers arbitrary precision, same/different currency
arithmetic, canonical serialization, malformed inputs, rounding ties and exact
rational multiplication. CI execution is required before treating those tests
as verified.
