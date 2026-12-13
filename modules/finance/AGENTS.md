# Finance Module Instructions

These rules apply to `modules/finance/**` and supplement repository and `modules/AGENTS.md` guidance. They may refine but never weaken architecture, security, compatibility or consolidation rules.

## Capability ownership

Finance is an optional, independently composable capability. It owns financial truth: monetary value contracts, accounting policy, journals, ledger postings, receivables/payables, billing/settlement contracts, cash/bank balances, wallets/stored value, tax, budgets, closing and financial reporting.

- Commerce owns product/catalog/cart/checkout/order workflows.
- POS owns terminal and cash-session workflows; it does not own a second accounting ledger.
- Project owns project budgets and operational cost attribution; Finance owns accounting treatment and ledger records.
- Inventory/Supply Chain owns stock products, warehouses, movements and quantities. Finance consumes approved valuation events.
- Payment-provider execution is a host/adapter concern. A payment attempt or callback is not itself a ledger posting.
- Syirkah is a specialized Finance policy/domain pack. Keep its contract and profit-allocation rules explicit.

## Dependency direction

- Keep monetary primitives and accounting domain contracts Flutter-independent.
- Keep screens, Riverpod providers, routing, persistence, device APIs, PDF/document export and provider SDKs outside the domain core.
- Use host-injected ports and immutable DTOs across capability boundaries.
- Finance must not depend on POS, Commerce, Project, Inventory UI or the transitional `alhambra/` application.
- Reuse Alhambra's existing plugin API/runtime/host. Do not introduce another module manager or manifest system.
- Keep packages optional and dependencies acyclic.

## Financial correctness

- Never use `double` for authoritative monetary arithmetic. Use exact decimal or integer minor-unit representations with explicit currency and documented rounding.
- Currency is part of a monetary value; never add or compare currencies without an explicit conversion/rate policy.
- Journal drafts must be immutable at API boundaries and contain stable source identity, company/tenant scope, effective date, currency and explicit debit/credit lines.
- Validate positive amounts, balanced totals, account existence/status, posting permissions, open period, company scope and source idempotency before posting.
- Posted entries are immutable. Correct mistakes with reversal/adjustment entries.
- Durable posting must be atomic with ledger lines, idempotency record and required audit/outbox state. Document transaction and concurrency guarantees.
- UI validation or a local service object is not proof of durable posting or authorization.
- Missing trusted tenant/company context, permission, period state or required audit persistence fails closed.
- Do not claim exactly-once delivery; outbox delivery is at-least-once unless an end-to-end protocol proves otherwise. Consumers deduplicate by stable event identity.

## Consolidation and compatibility

Before moving, merging or deleting a finance file:
1. Trace repository imports, exports, `part` directives, routes/deep links, Riverpod registrations and generated sources.
2. Trace persisted JSON/database keys, enum values, IDs, backups and migrations.
3. Inspect tests and downstream package/app consumers.
4. Compare semantic behavior, not only filenames or blob hashes.
5. Record canonical ownership and migration/retirement criteria.

Prefer additive APIs, deprecated forwarding exports and explicit migration windows. Do not merge placeholder Calculator packages or empty `status` files into domain packages. Duplicate README/CHANGELOG/analysis-options scaffolding is not domain duplication.

## Package and plugin readiness

For every nested package, maintain a deliberate public barrel, accurate description/version/SDK constraints/direct dependencies, README usage/limitations/migration guidance, and tests for value invariants, serialization and financial edge cases. Add host tests for injected ports, scope propagation, authorization denial, idempotency, replay and failure recovery. Require plugin metadata/lifecycle conformance only when a package is genuinely a plugin contribution.

Do not publish placeholder packages as production finance capabilities. Derive dependencies from imports and intended package boundaries.

## Required review evidence

For each milestone, record ownership/package boundaries, consumer evidence, duplicate classification, compatibility strategy, exact formatter/analyzer/test/CI outcomes, limitations and next gate.

The inventory and staged plan are maintained in `Docs/FINANCE_MODULE_CONSOLIDATION_M0.md`.

## Monetary serialization migration gate

The source-level JSON serializers for journal drafts and ledger postings currently expose legacy double-based numeric amounts. Treat their `toJson`/`fromJson` shapes as compatibility contracts until callers, repositories, storage adapters, event/API payloads, backups and downstream consumers are traced.

- Do not change or remove legacy monetary JSON fields based only on model inspection.
- Do not infer currency from locale, display symbol or a UI default.
- Use versioned exact coefficient/scale serialization for new authoritative values.
- Legacy numeric conversion requires an explicit, reviewed currency/scale/rounding rule; quarantine ambiguous records rather than guessing.
- Keep compatibility readers and historical fixtures until storage and consumer migration is verified.

See `Docs/FINANCE_MONETARY_PERSISTENCE_AUDIT_M1C.md` for the targeted evidence and remaining acceptance gates.
The exact monetary value contract proposal is maintained in `Docs/FINANCE_MONEY_CONTRACT_M2A.md`; implementation must follow its migration gates.

## Persistence discovery and tenant-scope safeguards

- Use the existing repository-wide source dependency graph scanner for lexical JSON, Hive, preferences, SQL/Drift, object-store and file-backed persistence candidates. Treat every hit as a review lead, not proof of active runtime storage; absence of a hit is not proof of absence.
- Keep the generated Finance persistence candidate artifact with the M1 audit evidence. Complete manual schema/key/adapter/backup/export and legacy-fixture review before changing persisted formats.
- Add regression fixtures for old serializer fields, enum values, schema versions and financial precision before introducing a migration.
- Treat local preference snapshots as prototypes or explicitly local-only caches unless their transaction, durability, backup, encryption and recovery guarantees are proven. They are not automatically suitable as an authoritative general-ledger store.
- Never use a hard-coded/default encryption password or key in a production repository. Require host-managed secret/key injection; preserve compatibility through a verified, tested re-key migration rather than silently changing keys.
- Every authoritative financial read/write must carry explicit tenant and legal-entity/company scope. Global preference keys and unscoped repositories are not acceptable for multi-tenant financial records.
- Do not report posting success until the durable transaction has committed. Posting, source idempotency, period guard, immutable audit and outbox state must share a documented atomic boundary.
- Hydration, persistence, corruption and unsupported-schema failures must be observable and fail closed. Never silently treat failed ledger hydration as a valid empty ledger or skip malformed financial records without quarantine/recovery evidence.
- Snapshot schemaVersion fields require version-aware readers and migration fixtures; a version number that is written but ignored is not a migration strategy.

## Posting lifecycle safeguards

- Treat LedgerPostingService.post as draft validation/construction only; never describe its return value as a committed posting.
- Production posting must flow through one awaited coordinator that owns idempotency, tenant/legal-entity scope, period concurrency, durable ledger write, approval transition, immutable audit and outbox.
- Do not mark an approval posted or show posting success until the durable coordinator returns a committed receipt.
- Keep payable, receivable and period-close journal factories separate from the durable posting authority; they may create commands/drafts but must not create competing commit paths.
- Preserve reversal lineage and enforce one reversal command per original posting at the durable boundary.
- Keep demo/manual ledger transactions visibly separate from the authoritative general ledger and exclude them from financial statements unless explicitly classified as non-posting sample data.
- Add failure-injection and concurrency tests for ledger/approval atomicity, retries, duplicate source identity and closed-period races before production cutover.
## M1f inventory rules

- Maintain a per-record inventory with source path and blob identity, serializer/model, exact field shape, schema/key version, storage engine, tenant/company scope, migration path, fixtures, consumers, confidence and unknowns.
- Separate confirmed serializers from in-memory repositories, document exports and lexical scanner candidates. A `toJson` method or scanner hit does not prove durable storage.
- Mark unverified storage, reachability and external consumers as `unknown`; never infer their absence from a bounded source inspection.
- Keep the machine-readable inventory synchronized with the human-readable review. Do not invent schema versions, keys, adapters, production usage or migration fixtures.
- No source retirement or data migration until every relevant candidate has adapter, backup/restore, historical fixture and consumer evidence plus an approved rollback plan.


## M1-F record compatibility rules

- Preserve legacy enum values as opaque data until a version-aware decoder can validate them. Unknown journal side/source or approval status/action values must be rejected or quarantined; never silently map an unknown value to debit, manual adjustment or another valid business state.
- Treat the current `JournalDraft`, `LedgerPosting` and `JournalApprovalRequest` JSON shapes as legacy compatibility contracts. The `schemaVersion: 1` snapshot marker is not enforced by the current readers.
- Keep the manual/demo `LedgerTransaction` stream separate from authoritative posted-ledger records and financial statements.
- The M1-F machine-readable record inventory must stay synchronized with its human-readable audit. Unknown host storage semantics and incomplete caller graphs must remain explicitly marked unknown.


## M1-G durable posting boundary

- All production journal, payable, receivable, period-close and reversal posting flows must converge on one awaited posting coordinator; domain posting factories may build drafts/posting proposals but must not imply durable commit.
- A generated posting UUID is not an idempotency key. Use stable tenant + legal entity + source identity/revision/action, persist the receipt, and replay the same receipt for an identical retry.
- Revalidate approval, tenant/legal-entity scope and financial period inside the same durable transaction boundary as posting, approval transition, append-only audit and outbox enqueue.
- Do not show posted/success UI or emit a posted event before a durable commit receipt exists. Preference snapshot writes or in-memory provider updates are not proof of commit.
- Keep the coordinator storage-engine independent and host-injected. Do not create a parallel plugin manager or promote current LocalDB preference snapshots to authoritative multi-tenant GL storage.
- Treat M1-G as a contract, not implementation evidence. The host LocalDB transaction, encryption, backup and restore behavior remains unknown until its actual source and runtime are inspected.
