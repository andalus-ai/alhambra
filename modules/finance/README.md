# Finance module family

modules/finance is a mixed legacy/application source tree and package-candidate area. It is not one package and is not yet a single installable Finance plugin.

## Capability ownership

Finance owns financial truth: monetary contracts, accounting policy, journals and ledger postings, AR/AP, billing/settlement, cash/bank balances, stored-value wallets, tax, budgeting, closing and financial reporting.

Commerce/POS, Project, Workforce and Inventory/Supply Chain integrate through explicit contracts. They must not create duplicate ledgers or silently make Finance a transitive dependency. Inventory owns stock quantities and movements; Finance consumes approved valuation facts.

## Current source map

| Path | Observed role | Current assessment |
|---|---|---|
| ky_accounting/ | Accounting candidate with accounting-core models/services and legacy UI | Canonical vendor-neutral posting contract; legacy double models still block production posting |
| ky_accounting_sqlite/ | Optional SQLite adapter package for ky_accounting posting ports | Embedded/single-host adapter; not required by core and not a multi-host server database |
| ky_financial_core/ | Legacy Finance UI/providers: AP, AR, journal, payment, tax, budget, bank, assets and trial balance | Split by ownership before extraction; not canonical domain core |
| accounting/ | Legacy GL, ledger and statement screens/providers | Overlaps ky_accounting; trace consumers before migration |
| billing/ | Legacy billing UI/source | Trace against AR/AP and ky_billing |
| ky_billing/ | Nested package with placeholder Calculator entry point | Not a usable billing SDK yet |
| cash/ | Cashbook, cash-flow and transaction UI/providers | Cash management presentation; distinct from GL |
| ewallet/ | Minimal wallet source area | Stored-value semantics and ownership require audit |
| financial_closing/ | Closing reports and Syirkah report app | Closing belongs to Accounting; Syirkah remains specialized |
| inventory/ | Product, warehouse, stock movement and inventory screens | Domain leakage; migrate to Inventory/Supply Chain after consumer audit |
| ky_currency/ | Legacy currency converter UI/provider package | Not the canonical value contract; FX mock fallback and UI dependencies remain legacy concerns |
| acc_core/, acc_gl/ | Nested Calculator starter packages | Not Finance Core or GL; do not depend on or publish as such |

## Nested package readiness

The six legacy nested package candidates are acc_core, acc_gl, ky_accounting, ky_billing, ky_currency and ky_financial_core. ky_accounting_sqlite is a separate optional adapter package, not a seventh legacy capability placeholder. Scaffold metadata and manifests do not establish domain boundaries or release readiness. Some public barrels are empty, and Calculator placeholders are not capability implementations.

Do not infer installability from a pubspec.yaml. Verify imports, public exports, tests, generated files, path dependencies and downstream consumers.

## Required engineering rules

- Use `ky_money` for new exact monetary value contracts; no authoritative double arithmetic. Keep legacy adapters until their consumers and persisted payloads are migrated.
- Keep domain contracts Flutter-independent.
- Keep screens, providers, routing, persistence and provider SDKs outside domain core.
- Validate company/tenant scope, permission, period, account state, balanced journal lines and idempotent source identity before posting.
- Posted entries are immutable; correct them with reversal/adjustment entries.
- Durable posting, audit, idempotency and outbox semantics require explicit transactional guarantees. The optional ky_accounting_sqlite adapter is scoped to embedded/single-host use; server deployments need a database-specific adapter with equivalent guarantees.
- Keep database adapters in separate optional packages; do not add SQLite/native database dependencies to the ky_accounting domain package.
- Preserve old import paths with tested compatibility facades during migration.
- Never delete based only on matching hashes or missing code-search results.

## Billing ownership and next gate

Billing is a Finance-owned, independently composable capability. The legacy `billing/` source and placeholder `ky_billing/` package are not yet a canonical installable Billing SDK. Follow the [Billing consolidation baseline](../../Docs/capabilities/finance/BILLING_CAPABILITY_CONSOLIDATION_M0.md) and its audit gates before changing either tree.

## Documentation and next gate

- [M1 source and consumer audit](../../Docs/capabilities/finance/M1_SOURCE_AND_CONSUMER_AUDIT.md) — initial source evidence; repository-wide consumer tracing remains incomplete.
- [M1d ownership and migration disposition](../../Docs/capabilities/finance/M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md) — family-level keep/canonicalize/migrate/forward/freeze/retire guidance and migration gates.
- [M1e persistence and serialization evidence](../../Docs/capabilities/finance/M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md) — lexical persistence markers, CI artifact and manual compatibility inventory requirements.

- [M3-A atomic posting ports](../../Docs/capabilities/finance/M3A_ATOMIC_POSTING_PORTS.md) and [M3-B SQLite adapter](../../Docs/capabilities/finance/M3B_SQLITE_POSTING_ADAPTER.md) — transactional persistence boundary and optional embedded adapter.
- [Finance capability architecture](../../Docs/capabilities/finance/README.md)
- [M0 inventory and staged consolidation plan](../../Docs/FINANCE_MODULE_CONSOLIDATION_M0.md)
- [Finance-specific rules](AGENTS.md)
- [Repository module catalog](../README.md)

The next source milestone should produce a checkout-backed import/export/route/provider/persistence consumer graph and a per-file keep/migrate/forward/deprecate/retire matrix. No source deletion is authorized by this guide.
