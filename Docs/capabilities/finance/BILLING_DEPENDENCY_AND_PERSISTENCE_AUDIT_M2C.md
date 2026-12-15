# Billing Dependency and Persistence Audit — M2-C

**Status:** Source-backed repository graph plus focused Billing source review. The graph is lexical evidence, not a complete Dart AST or runtime call graph.
**Source revision:** PR #431 head `3543374bb300b697a1dab4f3112d4408ae94ef60` (Finance dependency audit run #95, workflow run `49444715248`).
**Artifact:** `finance-dependency-audit`, generated 2026-12-15. The audit workflow and artifact upload completed successfully after correcting its persistence-marker test.

## Executive finding

The exact-money foundation and strict Billing input validation are now in place, but the existing `ky_billing` package is not yet a usable standalone Billing SDK. Its UI/application source imports dependencies that its generated package manifest does not declare, its public root barrel still exports only a Calculator placeholder, and the source graph found no external in-repository package importing its Billing API.

Billing monetary issue payloads still serialize `double` values. The repository scan found no durable Billing persistence adapter; the current issue outbox implementation remains in-memory and the default invoice creation adapter remains demo-only.

M2-C therefore adds a separate Flutter-independent exact invoice-totals contract. It does not convert legacy records or wire the new contract into the old UI/outbox.

## Repository-wide graph evidence

| Measure | Result |
|---|---:|
| Dart source files scanned | 6,036 |
| Dart package manifests | 84 |
| Literal import/export/part and manifest edges | 27,626 |
| Files with route/provider/persistence markers | 714 |
| Exact-content duplicate groups (candidates only) | 69 |
| Non-resolved edges across repository | 1,008 |
| Finance source/package nodes | 1,092 |
| Edges touching Finance | 5,755 |
| Finance persistence/serialization candidate files | 57 |
| Non-resolved Finance edges | 63 |

The 63 Finance unresolved edges are predominantly legacy relative imports in Accounting source paths. They are not Billing-specific failures.

## `ky_billing` package boundary

The scanner recorded 2,599 source edges under `modules/finance/ky_billing/`: 1,928 imports and 671 exports.

External package imports detected in that source tree:

| Package | Import edges |
|---|---:|
| Flutter | 242 |
| flutter_riverpod | 59 |
| go_router | 5 |
| flutter_test | 3 |
| ky_core | 2 |
| intl | 1 |
| kaysir | 1 |

The current `ky_billing/pubspec.yaml` declares only Flutter as a runtime dependency (and Flutter Test/Lints as dev dependencies). It does not declare Riverpod, GoRouter, intl, ky_core or kaysir. The repository-wide manifest inventory found no local package manifests named `ky_core` or `kaysir`; do not invent package versions or replace these host abstractions with another private API without a deliberate host-integration decision.

The package root `lib/ky_billing.dart` still exports only the generated Calculator placeholder. The graph found no source import of `package:ky_billing` outside the package's own tests. This is a static lexical finding only; dynamic loading, host registration, external consumers and string-based routes are not covered.

## Persistence and issuance evidence

The Finance persistence candidate report contains 57 files. Under `ky_billing`, only two UI files were detected, both through `onCreate` callback markers:

- `lib/billing/widgets/billing_invoice_create_panel.dart`
- `lib/billing/widgets/billing_invoice_create_sheet.dart`

No JSON codec, database, preferences, secure-storage, file-storage or serialization marker was detected in the `ky_billing` source tree by this scanner. This does not prove that no external or dynamically configured persistence exists. Focused source review confirms that the available outbox repository implementation stores entries in a process-local map and that the default invoice create repository is demo-only.

The issue command payload still writes subtotal, discount, tax and total as numeric legacy values. Invoice amount, line-item unit price, quantity, discount and tax-rate fields remain `double`. No historical payload or backup format was changed in M2-C.

## M2-C implementation boundary

Added `modules/finance/ky_billing_domain`, a pure-Dart package depending only on `ky_money`.

Its `BillingInvoiceMoneyTotals` value object:

- stores subtotal, discount, tax and total as exact Money values;
- requires one currency across all four values;
- rejects negative amounts and discounts greater than subtotal;
- validates `total = subtotal - discount + tax` exactly;
- serializes through a strict schema-version-1 envelope and rejects unknown fields, unsupported versions and floating-point Money coefficients.

It stores already-calculated totals. It does not determine tax jurisdiction, tax basis, tax evidence, line-versus-invoice tax rounding, quantity semantics, FX conversion or ledger posting.

The new package is not yet imported by `ky_billing`, and the legacy issue command/outbox/persistence are unchanged. This is intentional: a source `double` does not contain enough provenance to infer its intended currency, decimal scale or rounding policy safely.

## Next gates

1. Repair the legacy `ky_billing` package shell and direct dependency declarations after deciding the canonical Alhambra host route/feature API. Resolve the legacy `ky_core` and `kaysir` references without creating duplicate plugin infrastructure.
2. Establish the actual in-repository and external consumer graph, including host registration, generated code, dynamic routes, serialization and package entry points.
3. Define durable invoice numbering, tenant/legal-entity scope, immutable issued snapshots, idempotency uniqueness and transactionally coupled invoice/outbox persistence.
4. Add explicit adapters from the exact domain totals to new issue commands. Keep legacy payloads readable and versioned; do not silently coerce historical doubles.
5. Only then migrate invoice/line-item monetary fields and retire compatibility code.

## Scanner limitations

The scanner records literal URIs and lexical markers. It does not parse Dart ASTs, prove runtime reachability, detect reflection or dynamic registration, enumerate native/remote stores, identify every serialized field, or establish external downstream usage. Duplicate groups are exact-content candidates, not semantic duplicates. The artifact is a bounded source map and must be combined with manual compatibility fixtures and runtime tests.
