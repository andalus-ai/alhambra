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

## Accounting UI boundary

- Never repair missing `ky_accounting` UI imports by importing files from the transitional `alhambra/` host or copying host widgets into Finance.
- Reuse the public `packages/alhambra_ui` API for generic presentation primitives; compare semantics and behavior before replacing legacy widgets. Add neutral primitives there only when no suitable reusable API exists.
- Keep financial report/close/work-queue concepts in Accounting. Keep routing, host services and host composition outside the package boundary and inject callbacks/contracts where needed.
- Do not recreate a catch-all `utils/helper.dart`. Shared icon-name parsing is presentation infrastructure; locate or establish one canonical resolver and define unknown-icon behavior before migration.
- See `Docs/capabilities/finance/M1V_ACCOUNTING_UI_BOUNDARY_INVENTORY.md` for the refreshed 58-edge evidence and migration gate.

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


## Billing M1 source findings

- Treat `ky_billing/lib/billing/**` as substantial legacy implementation to audit and selectively harvest, not as an empty placeholder and not as a ready-to-publish SDK.
- The package root currently exports only a Calculator placeholder. Do not expose the entire internal billing barrel as a stable API without splitting domain contracts from Flutter/Riverpod UI and application adapters.
- Current invoice/draft/line/issue-plan monetary fields use `double`; do not use them for authoritative financial calculations or persisted issue totals. Migrate only through the canonical Finance Money/Currency contract and versioned compatibility readers.
- Default invoice creation, outbox persistence and sync adapters are demo/in-memory implementations. Never claim durable issuance, cross-process idempotency, server authorization or transactional outbox semantics from these defaults.
- The current Calculator-only package test is not Billing behavior coverage. Require domain invariant, serialization, tenant/legal-entity scope, issue idempotency, replay, persistence-adapter and host-composition tests.
- Keep product catalogue/cart/checkout, business-domain release/diagnostics workspaces, generic policy-relief workflows, AR allocation and payment execution outside core Billing unless a reviewed ownership decision proves otherwise.
- See `Docs/capabilities/finance/BILLING_SOURCE_AND_CONSUMER_AUDIT_M1.md` for evidence and unresolved consumer/persistence gates.
## M1g local snapshot safeguards

- Treat the eight local snapshot adapters documented in `Docs/capabilities/finance/M1G_LOCAL_SNAPSHOT_AND_RUNTIME_WIRING.md` as confirmed persistence paths, not as proof of production-grade durability.
- Never rely on a fixed/global preference key as tenant or legal-entity isolation. Storage and authorization boundaries must carry trusted tenant/company scope.
- The literal `your-secure-password` is not an acceptable production encryption key. Do not rotate or remove it in place; require host-managed key injection plus a verified re-key, backup and restore migration.
- Snapshot readers must validate `schemaVersion`; unsupported versions, malformed records and storage failures must be observable and fail closed. Do not turn failed ledger hydration into an empty ledger.
- Authoritative writes must be awaited and return a durable commit receipt. Do not use unawaited preference writes as proof of a committed financial operation.
- The authoritative posted ledger is append-only. Do not expose or call a clear/delete operation that can replace persisted history with an empty snapshot; use reversal/adjustment entries and isolate demo reset behavior.
- Inspect the external `LocalDBService` implementation and platform adapters before claiming encryption, atomicity, durability, backup or restore guarantees.
## Billing-specific rules

- Billing owns invoice and billing-document lifecycle; AR owns receivable balances/allocations, Accounting owns GL posting, and Payment/host adapters own provider execution. Do not duplicate these domains inside Billing.
- An issued invoice is an immutable, versioned legal/business snapshot. Corrections use linked credit/debit notes or a governed cancellation flow; never mutate issued totals or lines in place.
- Keep invoice number allocation tenant/legal-entity scoped and durable. A UI-generated number or local counter is not authoritative.
- Preserve tax evidence and distinguish issue date, due date, service period, tax point, timezone, locale and currency.
- A payment callback or delivery receipt is not proof of receivable settlement. Mark paid only after an authoritative AR allocation is committed.
- Recurring schedules and usage metering create billable intents; they do not prove invoice issuance. Use stable source/idempotency identities and reconcile ambiguous retries before repeating external effects.
- Do not introduce Billing-owned Money/Currency, customer master, payment processor, AR ledger or GL posting path. Reuse canonical Finance contracts and host-injected ports.
- Keep offline drafts explicitly non-authoritative until the host durably issues the invoice and reserves its number.
- See `Docs/capabilities/finance/BILLING_CAPABILITY_CONSOLIDATION_M0.md` for the canonical ownership matrix, lifecycle invariants, audit requirements and staged plan.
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


## M1-J append-only posted-ledger guard

- `LocalPostedLedgerRepository.clear()` must fail without mutating memory or writing an empty snapshot. Posted history is corrected through reversal/adjustment postings.
- Keep any destructive reset behavior confined to an explicitly non-authoritative in-memory/demo repository; never expose it through the production local snapshot adapter.
- Preserve the legacy method signature for source compatibility while making the authoritative adapter fail closed. Before removing the method from the interface, trace every caller and provide a documented migration window.
- This guard does not make the current snapshot adapter durable, tenant-scoped, encrypted, or transactionally safe. The external LocalDB implementation remains an unresolved prerequisite.


## M1-K fail-closed ledger hydration

- Keep the posted-ledger snapshot parser independent of the external LocalDB SDK so its compatibility and corruption behavior can be tested with a fake snapshot store.
- Validate the exact supported `schemaVersion` before decoding any postings. Reject unsupported versions, missing/wrong collection shapes and malformed records as a whole; never skip a financial record and install a partial ledger.
- A failed storage read or decode must be observable as a hydration error. Preserve the prior in-memory postings and never present an unhydrated empty list as a successfully loaded ledger.
- Consumers that present authoritative ledger balances/statements must observe `postedLedgerHydrationStatusProvider` and render loading/error/recovery states.
- Do not auto-repair, overwrite or delete corrupt snapshots. Preserve source data for recovery and audit.
- This milestone does not prove LocalDB durability, transaction atomicity, encryption, tenant isolation, backup or restore; inspect the actual host implementation before making those claims.
## M1h storage boundary and migration architecture

- Do not replace the legacy `LocalDBService` import until its source, actual backend, deployed keys/payloads, consumers and platform behavior are recovered or explicitly classified as unavailable legacy state.
- `ky_accounting/pubspec.yaml` currently does not declare the imported `kaysir` package; do not paper over this with an invented path or version. Reconcile direct imports and package manifests from actual source evidence.
- Use Alhambra `KeyValueStore`, `LocalStore`, `SecureStore` and `Database` only behind Finance-owned ports. Generic key/value or local record APIs do not provide financial transaction, tenant authorization or append-only guarantees by themselves.
- A Finance persistence contract must require trusted non-null tenant and legal-entity scope, stable idempotency, period concurrency, immutable audit and outbox within one database transaction, and an awaited durable commit receipt.
- Do not treat `Sqlite3LocalStore` or preferences as authoritative ledger storage. The generic `Sqlite3LocalRecordStore` null-organization fallback (`_`) is not an authorization boundary.
- Do not claim SQLite encryption because `SecureStore` exists. Secret storage and database encryption are separate concerns; require an explicit threat model and vetted platform-appropriate encryption/key lifecycle.
- Legacy snapshot migration is read-only until historical payloads, key behavior, backup/restore, tenant/company scope and consumers are verified. Preserve raw evidence, quarantine ambiguous records and reconcile before cutover.
- See `Docs/capabilities/finance/M1H_STORAGE_BOUNDARY_AND_MIGRATION_ARCHITECTURE.md` for the architecture decision, test gates and implementation sequence.
## M1-I adapter conformance safeguards

- Keep `ReferencePostingTransactionPort` under the test tree. Never wire it into production providers or describe its in-memory behavior as durable, multi-process, or crash-safe.
- Require host transaction adapters to pass equivalent conformance scenarios against their actual database, including concurrent duplicate requests, same-key/different-payload conflict, tenant/legal-entity partitioning, stale-period rejection and abort/retry.
- A passing in-memory fixture is necessary behavioral guidance only; it does not prove database uniqueness, transaction isolation, atomic rollback across ledger/approval/audit/outbox, backup or restore.
- Do not wire JournalApprovalScreen or other posting flows until the real host adapter and trusted tenant/legal-entity/actor context are available and verified.
- Keep the current double-based JournalDraft outside authoritative fingerprinting until canonical exact-Money payload serialization is implemented.

See Docs/FINANCE_POSTING_ADAPTER_CONFORMANCE_M1I.md for the conformance scenarios and production acceptance gate.
## M1-H posting coordinator implementation

- Route new posting application commands through the storage-independent PostingCoordinator and its single PostingTransactionPort boundary.
- Require trusted tenant/legal-entity scope, actor, stable source identity/revision/action, idempotency key and canonical payload fingerprint before adapter invocation.
- Treat PostingCommitReceipt as evidence only when returned by a real adapter after commit. Never synthesize a receipt from an in-memory append or snapshot write.
- Keep the existing JournalApprovalScreen and legacy repositories explicitly non-authoritative until trusted host context and a transactionally verified adapter are wired; do not imply this contract alone fixes their lifecycle.
- The coordinator's envelope validation is not authorization, period validation, idempotency enforcement or persistence. The adapter must atomically enforce those controls with ledger, approval, audit and outbox writes.
- Keep canonical fingerprinting versioned and trusted. Do not fingerprint legacy double-based JournalDraft JSON as an authoritative money representation; complete exact-Money and migration gates first.
- Keep the test recording adapter as a unit-test double only. Production readiness requires database-level concurrency, rollback, replay, tenant isolation, backup and restore evidence.

See Docs/FINANCE_POSTING_COORDINATOR_M1H.md for scope and acceptance gates.

## Canonical exact Money package (M2-B)

- Use `modules/finance/ky_money` as the shared Flutter-independent exact Money/Currency value contract for new code.
- `CurrencyCode` validates three-letter uppercase syntax only; do not treat syntax validation as authoritative ISO catalog validation.
- Money values use arbitrary-precision integer coefficient plus bounded non-negative scale. Never add, subtract or compare different currencies.
- Rounding and rational multiplication require an explicit target scale and named rounding mode. Currency minor-unit exponent is metadata, not an implicit rounding rule.
- Serialize coefficient as a decimal string with integer scale; never serialize authoritative Money as a JSON floating-point number.
- Do not add consumer dependencies or migrate legacy double DTOs/persistence in this milestone. Preserve old shapes until import/export, runtime consumers, historical fixtures, backup/restore and versioned migration paths are verified.
- Keep FX quotes, currency catalog authority, locale formatting, persistence, tenant authorization, billing, AR and ledger posting outside this value package.
- The package is an additive foundation, not evidence that legacy Finance or Billing has been migrated or is production release-ready.


## Billing lifecycle and numeric decoding (M2-A)

- At persistence and integration boundaries, decode invoice statuses with `parseBillingInvoiceStatusStrict` or explicitly handle null from `tryParseBillingInvoiceStatus`.
- Never allow an unknown status to silently become `pending`; pending/overdue are collectable states. The deprecated fallback parser exists only for legacy compatibility.
- Reject NaN and positive/negative infinity in legacy Billing draft amounts, line-item quantities, prices, discounts and tax rates.
- Reject finite line-item operands when their multiplication overflows the supported numeric range.
- These guards do not make `double` authoritative money. Keep legacy field/serialization shapes unchanged until the canonical `ky_money` migration gate and consumer/persistence evidence are satisfied.
## Family versus capability ownership

- Treat `modules/finance/` as an organizational family only. It is not a Dart dependency, package, runtime, plugin or monolithic Finance application.
- Keep each financial capability independently composable with its own domain rules, public API, records, application workflows, ports, tests and optional presentation/adapters.
- `ky_money` is the current shared exact-money primitive. Keep it small and Flutter-independent; do not add ledger, invoice, tax, FX-provider, persistence, authorization or UI concerns to it.
- Do not create `ky_finance_core` / `finance_foundation` as a catch-all. A new shared contract package requires at least two real independent consumers, stable shared semantics, an acyclic dependency and a documented owner.
- Currency metadata/catalog, FX quotes/conversion, fiscal calendars, financial dimensions and scope DTOs are separate concerns. Extract only when real consumers and semantic agreement justify it; do not make optional FX or reference data mandatory for Money.
- Accounting owns journals, chart of accounts, ledger, posting, reversals and ledger-period controls. Billing owns invoice documents/lifecycle. AR/AP own their respective balances and allocation/obligation lifecycles. Payment/host adapters own provider execution and settlement evidence under explicit contracts. Tax owns jurisdictional policy. Reporting owns report definitions/mappings/disclosures. Closing owns orchestration while Accounting owns ledger close state. Wallet owns stored-value lifecycle/liability. Syirkah is a specialized policy/domain pack.
- Inventory owns stock, products, warehouses and stock movements. The legacy `modules/finance/inventory/` path is a migration source, not Finance ownership.
- Capability-to-capability integration must use public versioned contracts, immutable DTOs, host-injected ports, events or read models. Never import sibling private implementation or create mutual package dependencies.
- Keep adapters outside domain contracts. Domain packages must not depend on Flutter, Riverpod, routing, database engines or provider SDKs.
- Keep this file limited to rules that apply across the whole Finance family. Detailed capability rules belong in the capability's own `AGENTS.md`; implementation evidence belongs in a milestone document.
- The family `README.md` is a coordinated family-level source of truth. Capability agents should update their local README/docs, not rewrite family-level architecture for local feature changes. Family README/AGENTS edits require cross-capability impact, current-base review and coordinated minimal section changes. Never append milestone diaries to the family README.
- Before parallel delegated work, assign each agent a capability-owned path scope. Shared family documentation and shared public contracts require one designated owner/reviewer to prevent conflicting edits.
- Do not mass-move legacy paths based on the target layout alone. Trace imports, exports, routes, providers, generated code, persisted formats, backups and consumers; preserve compatibility facades until migration evidence supports retirement.


## M1-L ledger consumer hydration boundary

- Any UI/provider/export that presents posted-ledger balances, general-ledger rows, trial balances, close readiness or financial statements must observe `postedLedgerHydrationStatusProvider` (or the shared `PostedLedgerHydrationGate`) before presenting values.
- Distinguish loading, failed/corrupt/unsupported storage and successfully hydrated states. An empty list is not evidence of a successfully empty ledger.
- On hydration failure, suppress ledger totals and statement output; do not silently substitute dummy/manual transactions or zero balances as an authoritative result.
- Keep approval review available when possible, but disable posting until hydration succeeds. Hydration success is not proof of a durable commit; the posting coordinator/receipt remains a separate gate.
- Retry must restart hydration and visibly return to loading before showing data. Do not auto-clear, repair or overwrite the stored snapshot.
- Keep the manual/demo ledger stream explicitly non-authoritative. Do not mix it into financial statements or describe it as posted GL history.
- M1-L covers GL, trial balance and journal approval entry points only. Trace and gate every remaining report/export consumer before calling the migration complete.


## Billing exact invoice totals contract (M2-C)

- Use `ky_billing_domain` for new exact invoice-level totals contracts; it depends on the shared `ky_money` primitive and must remain Flutter-independent.
- Keep subtotal, discount, tax and total in one currency and validate their reconciliation before accepting a snapshot.
- Treat the versioned Billing totals JSON envelope as a new contract only. Do not reinterpret or rewrite existing numeric-double issue payloads.
- Never derive authoritative `Money` from a legacy `double` without a separately approved source-decimal, currency and rounding migration policy.
- The new domain package is not yet wired into `ky_billing` UI, issue commands, outbox or persistence. Do not claim the legacy Billing capability has migrated.
- The `ky_billing` package manifest currently omits several imported runtime packages and references legacy `ky_core`/ `kaysir` route abstractions without matching manifests in the repository scan. Do not invent dependency versions or duplicate host APIs; resolve the intended Alhambra host/plugin integration before package publication.
## M1-M financial statement and period-close hydration boundary

- Financial statements and report-release outputs must remain hidden until `postedLedgerHydrationStatusProvider` reports successful hydration.
- Financial statement source entries must be projected from `postedLedgerProvider` only. Never feed the legacy `trx_dummy` / manual transaction stream into statutory or management financial statements.
- Disable statement exports, period-close actions and closing-entry posting while hydration is loading or failed; repeat the check inside action handlers so callbacks cannot bypass the UI state.
- A successful legacy snapshot hydration is still not a durable posting receipt or proof of trusted tenant/legal-entity scope, exact monetary arithmetic or complete source coverage.
- Keep the GL's legacy demo/manual projection visibly non-authoritative until a separate migration removes that source and validates all consumers.
- Gate report release/pack workflows as well as the statement screen because they derive from the same financial statement projection.
- M1-M is an initial high-risk consumer boundary, not evidence that every report, note, management-measure, filing or export route has been audited.
## M1-O dependency graph and optionality audit

- Reuse `scripts/architecture/source_dependency_graph.py` as the repository-wide lexical graph source; do not create a competing URI scanner.
- Use `scripts/architecture/finance_dependency_audit.py` to derive Finance ownership edges, Project/Commerce optionality candidates and resolved path-package dependency cycles from the source graph.
- Treat Project/Commerce-to-Finance edges as review candidates, not automatic defects: confirm whether the edge is an intentional optional adapter, test-only reference or accidental mandatory dependency before changing it.
- Keep Finance domain dependencies inward toward small shared contracts such as `ky_money`; never import sibling private implementation or introduce package cycles.
- Review unresolved Finance edges individually. Do not suppress them or add guessed dependencies just to make the scanner green.
- The audit is lexical evidence. Conditional imports, dynamic registration, generated code, reflection, string routes, persisted keys, backups and external consumers still require manual/checkout-backed review.
- CI publishes the Finance ownership/optionality report and full source graph as artifacts. A report with candidates is not a passing architecture decision; every candidate needs an explicit disposition before package/path migration.


## M1-P secondary report hydration boundary

- Financial Notes and Management Measures are report-pack-derived consumers; keep their ledger-derived summaries, reconciliation results and review controls behind `PostedLedgerHydrationGate`.
- Reuse `postedLedgerHydrationStatusProvider` and the shared gate. Do not introduce screen-specific loading/error flags or substitute an empty report pack when hydration fails.
- Navigation and non-financial metadata maintenance may remain available where safe, but never expose derived financial amounts, release readiness or report evidence as complete until the posted ledger is hydrated.
- Continue tracing statutory filing, tax outputs, report exports, dashboards and any alternate route/provider entry points. M1-P closes only the two identified secondary screens; it is not proof that every Finance consumer is gated.
- Hydration success remains a read-availability signal only; it does not prove durable commit, trusted tenant/legal-entity scope, exact Money or statutory correctness.
## M1-P dependency edge disposition and targeted repairs

- Review the generated M1-O JSON/Markdown artifact before changing Finance package boundaries; record source path, line, URI, owner pair and explicit disposition.
- Distinguish active Dart directives from commented examples. The current lexical scanner may count commented import snippets; do not create files or dependencies to satisfy a comment false positive. Add comment-aware scanner fixtures before using such findings as defects.
- Keep `ky_accounting_sqlite` dependent on Accounting-owned public contracts through `package:ky_accounting/ky_accounting.dart`; never reverse the dependency or import sibling private implementation paths.
- Treat unresolved Accounting UI imports as a host/UI contract migration. Do not blindly rewrite relative paths, duplicate shared widgets or depend on the full Alhambra app to make imports resolve.
- A zero Project/Commerce-to-Finance candidate count is limited to literal source/manifest edges; still review host registrations, generated code, routes, runtime composition and external consumers.
- Keep Billing, Accounting, `ky_financial_core`, Currency and other legacy areas under separate domain ownership until record semantics and consumers are traced. No mass moves/deletions based on edge counts alone.
- Record CI results by exact commit. A successful Finance graph workflow does not imply the separate repository-wide Package Architecture Guardrails workflow is green.
## Billing host/plugin integration guardrails (M2-D)

- Integrate Billing through Alhambra's existing `AlhambraPlugin`, `PluginContext.ui.views` and `PluginContext.ui.navigation` APIs. Never create a parallel Billing feature/plugin manager.
- Treat host navigation contributions and deep-link/router execution as separate contracts. Do not claim route restoration or authorization based only on a navigation item or query parameter.
- Keep the legacy `ky_core` / `kaysir` route imports behind an explicit compatibility migration; do not invent package versions or duplicate the host route API.
- Keep the exact totals package Flutter-independent. Host plugin adapters, UI, Riverpod and GoRouter integration belong outside the domain package.
- Verify owner-scoped view/navigation cleanup, trusted tenant/legal-entity context injection and authorization before enabling Billing host composition.
- Do not broaden the Billing root barrel until stable public contracts and every direct dependency/consumer have been reviewed.

See `Docs/capabilities/finance/BILLING_HOST_PLUGIN_INTEGRATION_AUDIT_M2D.md`.


## M1-Q comment-aware source dependency scanner

- Use the shared `scripts/architecture/source_dependency_graph.py` scanner; do not add a Finance-specific dependency scanner.
- The scanner masks Dart line and nested block comments before matching literal import/export/part directives. Commented examples are not active dependency edges.
- Preserve URI string literals and original line numbers when changing comment handling; add fixtures for nested comments, inline comments, comment markers in strings and real directives.
- Treat output as lexical evidence only, not a Dart AST, runtime call graph or proof of absence of dynamic/generated/external integration.
- Regenerate and inspect the Finance artifact after scanner changes before updating edge counts or marking imports resolved.
## M1-Q report export hydration boundary

- Treat PDF/CSV report-pack generation and sharing as financial read/export operations. The export dialog must use `PostedLedgerHydrationGate` and `_export` must re-read `postedLedgerHydrationStatusProvider` immediately before capturing report providers or generating bytes.
- Never rely only on the Financial Statements AppBar button being disabled; the dialog can be opened through another caller or later route. Keep the handler-level fail-closed check.
- Do not generate, share, cache or mark a report artifact ready while hydration is loading or failed. Show a retryable unavailable state instead of an empty/zero report.
- Keep report-pack provider and export-service pure transformation contracts distinct from authorization and durable posting guarantees. A hydrated local snapshot is not proof of trusted tenant/legal-entity scope, exact Money, source completeness, tax correctness or statutory compliance.
- Tax/VAT settlement summaries and statutory filing checklists are currently report-pack calculations/operational readiness aids, not tax returns, legal determinations or proof of submission. Do not label them as filing, tax advice or compliance confirmation without jurisdiction-specific validated policy and authoritative source evidence.
- Keep direct service builders usable for deterministic tests, but production export entry points must enforce the hydration boundary before calling them.


## M1-R authoritative consumer boundaries

- Authoritative General Ledger, Trial Balance and financial-statement projections must use posted journal records only. Do not use `combinedLedgerProvider` for authoritative balances; it includes the legacy in-memory demo/manual transaction stream.
- Route journal creation through Journal Approval and the posting workflow. Do not add a UI-only transaction directly to the ledger projection.
- Keep the posted-only projection reusable and separate from legacy compatibility composition. Do not delete `combinedLedgerProvider` until all direct consumers and migration dependencies are traced.
- A hydration gate is not sufficient if the consumer calculates from a mixed or demo source. Review both readiness and provider lineage for every consumer.
- Treat export/share/print handlers as action boundaries: re-check hydration immediately before capturing report providers or generating output. Button disabled state alone is insufficient.
- Distinguish authoritative accounting balances from operational KPIs owned by Commerce, POS, Inventory, Project and other capabilities. Do not relabel operational metrics as posted accounting figures.
- The GL and Trial Balance export affordances currently provide snackbar/queue feedback only; do not claim XLSX/CSV/PDF artifact generation until an implementation and tests prove it.
- See `Docs/capabilities/finance/M1R_AUTHORITATIVE_CONSUMER_AND_EXPORT_INVENTORY.md` for the bounded source inventory, repairs and unresolved cross-capability consumer tracing.


## M1-S ledger export requirements

- General Ledger and Trial Balance exports must be generated from the same posted-only source and active filters as their screens. Never export from `combinedLedgerProvider` or the legacy demo/manual ledger stream.
- Re-check `postedLedgerHydrationStatusProvider` at the export action boundary before reading data and again immediately before sharing generated bytes.
- Keep export generation in a reusable service; screens own filter selection and platform share interaction.
- Export CSV text cells defensively against spreadsheet formula injection. Preserve numeric debit/credit values as numeric strings, not escaped text.
- Do not advertise XLSX until an actual XLSX encoder, direct dependency, and tests exist. CSV and PDF are the supported M1-S formats.
- Explicitly disclose that current ledger values are legacy doubles without authoritative currency/scale metadata. These exports are not exact-Money, signed, statutory or audited report packages.
- See `Docs/capabilities/finance/M1S_GL_AND_TRIAL_BALANCE_EXPORTS.md`.


## M1-U host-injected snapshot storage

- Do not import `package:kaysir/services/local_database/local_storage_service.dart` from `ky_accounting`. Host storage implementations belong outside the Accounting capability package.
- Non-ledger application snapshots use `FinanceSnapshotStorage`; the host must return stores bound to trusted authenticated tenant and legal-entity context. Preserve the established snapshot keys and JSON payload shapes while migrating storage.
- Never derive tenant/company scope from snapshot contents, UI selection, locale or an untrusted request. A global preference key is not a tenant boundary.
- The generic `FinanceSnapshotStore` is only a snapshot port; it does not provide atomic ledger posting, durable commit receipts, authorization, encryption or transaction guarantees.
- Posted-ledger persistence remains a separate `PostedLedgerSnapshotStore` host port. Do not back authoritative ledger history with generic preferences or `LocalStore`; use an approved transactional adapter and keep posted history append-only.
- Providers intentionally fail closed until the host overrides the storage providers. Do not add an in-memory or unscoped fallback that makes missing persistence look like an empty successful ledger.
- Legacy Kaysir key/payload migration must be implemented by a host integration that can still access the old store. Read and verify legacy data before writing scoped replacements; preserve backups and raw payload evidence. Do not delete historical data or dual-write indefinitely.
- Propagate hydration and storage errors; never convert a failed read into an empty successful repository.
- See `Docs/capabilities/finance/M1U_HOST_INJECTED_SNAPSHOT_STORAGE.md`.


## Billing host adapter implementation gate (M2-D2)

- The optional Billing host adapter must implement the existing `AlhambraPlugin` API and register views/navigation only through `PluginContext.ui.views` and `PluginContext.ui.navigation`. Never create a Billing-specific plugin manager, route manager or contribution registry.
- Use `PluginManager` and the runtime's owner-scoped cleanup. `registerGroup` through `PluginContext.ui.navigation` assigns the current plugin as group owner; do not access runtime registries directly.
- Navigation context filters are visibility hints only. They do not authorize invoice access. Inject trusted tenant/legal-entity scope and authorization-aware Billing application services from the host; fail closed when missing.
- Keep GoRouter/deep-link compatibility separate from view/navigation contributions. Do not claim navigation entries provide route restoration or authorization.
- Do not make the adapter depend on the mixed legacy `ky_billing` package until a minimal presentation/application surface has a reviewed public barrel and accurate direct dependencies. Keep `ky_billing_domain` Flutter- and plugin-runtime-independent.
- Test activation, duplicate registration, cross-owner ID rejection, partial-activation rollback, deactivation cleanup (including thrown deactivation), and invoice scope/authorization at the application boundary.
- See `Docs/capabilities/finance/BILLING_HOST_ADAPTER_CONTRACT_M2D2.md`.
## M1-W shared UI primitive migration

- For generic presentation used by Accounting, depend directly on `packages/alhambra_ui` and import its public `package:alhambra_ui/alhambra_ui.dart` barrel. Do not import files from the transitional `alhambra/` host or create Finance-local copies of generic primitives.
- Replace a legacy surface only when every used constructor property and behavior maps to the shared component. The first safe batch maps non-interactive `AppSurface` call sites to `AHSectionSurface`; preserve caller-owned financial layout, colors and content.
- Do not map `AppSurface(elevated: true)` to `AHSectionSurface` without an explicit elevation equivalent; do not silently discard shadows or interaction semantics.
- Treat buttons, info rows, text clusters, metric grids, select fields and dialog action layouts as separate semantic migrations. Similar-looking controls are not interchangeable; preserve focus, validation, disabled/loading states, responsive layout and accessibility.
- Keep financial metrics, report pack layout, and report workflow composition in Accounting. Only neutral visual primitives belong in `alhambra_ui`.
- See `Docs/capabilities/finance/M1W_SHARED_UI_PRIMITIVE_MIGRATION.md` for the symbol compatibility matrix and first migrated call sites.

## M1-T Accounting package boundary

- Treat `ky_accounting` as a transitional Flutter application package, not a pure Dart domain package or publishable plugin.
- Keep direct dependencies declared by the package that imports them; never rely on the root Alhambra app's transitive dependencies.
- Do not add guessed Git/path dependencies for missing legacy packages. The known `package:kaysir/services/local_database/local_storage_service.dart` imports are a blocker until replaced by an injected Alhambra storage port or isolated in a separately owned host adapter.
- Keep `ky_money` Flutter-independent and shared; do not fork Money contracts inside Accounting.
- Keep `ky_accounting_sqlite` optional and separate from Accounting UI/domain contracts.
- Do not extract/move domain files until import/export/part, routes, Riverpod providers, serializers, storage keys, tests and downstream consumers have been traced.
- Keep `ky_accounting` unpublished while the unresolved host dependency and mixed UI/domain boundary remain. Do not call the package independently resolvable until Flutter package resolution, analysis and tests pass on the supported toolchain.
- See `Docs/capabilities/finance/M1T_KY_ACCOUNTING_PACKAGE_BOUNDARY.md`.


## Billing host reader source gate (M2-D4)

- Do not implement a production `BillingInvoiceReader` against the current legacy Billing create repository or issue outbox. The supplied create adapter is demo-only and the supplied outbox is process-local memory.
- The legacy `BillingInvoice` carries tenant ID but not legal-entity identity, currency or exact Money totals. Do not infer legal entity from tenant, UI selection, route state or invoice attributes; do not convert legacy `double` amounts into exact Money without approved source currency, scale, rounding and provenance.
- A tenant-only outbox filter is not a tenant/legal-entity read boundary and does not authorize an actor. Navigation visibility is never authorization.
- Do not repurpose `ky_accounting_sqlite` as Billing persistence. Accounting ledger/posting storage and Billing invoice-document storage have distinct ownership and transaction requirements.
- Keep `BillingInvoiceReader` host-injected and fail closed. Do not add a demo/in-memory default reader or return an empty successful result when storage/authorization fails.
- Before implementing a host reader, prove durable schema and migration ownership, stable invoice identity, tenant plus legal-entity query predicates, actor authorization, exact-money persistence/provenance, versioned status handling, observable failures, backup/restore and cross-scope tests.
- Keep `ky_billing_plugin` deferred until the host can inject a real reader; when ready, use only the existing `AlhambraPlugin` / `PluginContext` contribution runtime.
- See `Docs/capabilities/finance/BILLING_HOST_READER_SOURCE_AUDIT_M2D4.md`.
## Billing application read boundary (M2-D3)

- Use `ky_billing_application` for the first host-facing, Flutter-independent Billing read contracts. It depends on `ky_billing_domain` and the shared `ky_money`; do not import legacy `ky_billing` models into this package.
- `BillingScope` must be resolved by the authenticated host and include tenant, legal entity and actor identity. Never construct it from navigation parameters, invoice payloads, local selection state or untrusted request fields.
- Implementations of `BillingInvoiceReader` must enforce actor authorization and constrain every query by both tenant and legal entity. A scope value is context, not a permission grant.
- Invoice read models carry `BillingInvoiceMoneyTotals`; do not map legacy `double` amounts into exact Money without a separately approved currency/scale/rounding migration.
- Keep status codes opaque until legacy status persistence, unknown values and lifecycle compatibility are mapped through an explicit versioned contract. Do not silently map unknown status to pending.
- The current application package is read-only and defines no persistence, pagination, issuance, tax, AR or payment behavior. Do not add demo/in-memory default readers.
- Verify every returned invoice belongs to the requested tenant and legal entity; fail closed on mismatches.
- See `Docs/capabilities/finance/BILLING_APPLICATION_READ_CONTRACT_M2D3.md`.


## Billing persistence architecture decision (M2-E1)

- Reuse the host-injected `alhambra_data.Database` / `DatabaseTransaction` contract for relational Billing persistence. Do not add a second generic database abstraction, global database lifecycle, or Billing-owned connection manager.
- The host owns database open/close, trusted identity/scope, authorization, encryption/key management, backup/restore and plugin composition. Billing adapters receive an already-open database.
- `LocalStore`, `KeyValueStore`, preferences and generic local record stores are not authoritative invoice stores: they lack the required relational scope and transaction boundary.
- Keep Billing invoice-document storage separate from `ky_accounting_sqlite` posting/ledger storage. Billing owns drafts, immutable issued snapshots, numbering, issue idempotency, audit and its transactional outbox; AR owns receivable balances; Accounting owns journals/ledger; Payment owns payment execution.
- Every authoritative Billing record and query must constrain non-null tenant AND legal entity. Actor authorization is an application-service responsibility; scope is not a permission grant. Fail closed on missing scope.
- Persist exact Money via the versioned `BillingInvoiceMoneyTotals` contract; never persist authoritative amounts as JSON doubles or infer currency/scale from locale or legacy DTOs.
- Issue number reservation, immutable snapshot, idempotency, audit and outbox must commit in one database transaction. Same-fingerprint replay returns the original result; changed-fingerprint replay conflicts.
- SQLite is an optional embedded/single-host profile only. The host may provide `Sqlite3Database` from `alhambra_data_sqlite`; do not create another raw sqlite3 manager. Multi-host deployments need a server-grade adapter with equivalent transaction/uniqueness guarantees.
- No production reader or issue workflow is enabled by the M2-E1 architecture decision. Implement schema and adapter only after the M2-E2 acceptance tests are defined and pass.
- See `Docs/capabilities/finance/BILLING_PERSISTENCE_ARCHITECTURE_M2E1.md`.


## M1-X shared status and empty-state validation

- AHStatusPill is a neutral presentation primitive: the caller owns status meaning and semantic color. Preserve the explicit label, color, optional icon, width constraint and truncation behavior when adapting a domain widget.
- EmptyState is a generic visual state, not an accounting workflow. Its title/message/icon/action are presentation inputs; keep action authorization and business behavior in the caller.
- Before migrating a legacy AppStatusPill or AppEmptyState, enumerate actual constructor call sites and compare dark/light theme, dimensions, icon, action, overflow and accessibility behavior. Do not infer drop-in compatibility from names or an import inventory alone.
- Add package-level widget tests for visible labels, semantics, constrained text, optional fields and caller-owned actions. Keep finance-specific close/report status meaning in Accounting.
- The current M1-X batch validates the shared primitives and does not claim the missing legacy imports are resolved. See Docs/capabilities/finance/M1X_STATUS_AND_EMPTY_STATE_VALIDATION.md.


## UI component composition ownership

- Follow `Docs/architecture/UI_COMPONENT_COMPOSITION_MODEL_M0.md` for the atomic → composite → domain-specific component model.
- Keep Finance state-to-label/color/icon mappings and workflow-specific compositions in Accounting/Finance. Use `alhambra_ui` atomics such as `AHStatusPill` as rendering primitives.
- A Finance composite such as a report release status row may compose shared primitives, but must not be moved to `alhambra_ui` unless the same neutral pattern has real consumers in multiple capabilities.
- Shared components receive presentation values and caller-owned callbacks; authorization, posting, approval and report-release transitions remain in Finance application/domain services.


## M1-Z Financial report disclosure composite

- `FinancialReportDisclosureReviewStatusGroup` is Finance-owned and composes disclosure status, priority, owner, note number and standards references.
- Keep disclosure lifecycle mappings and required/advisory semantics in Finance. `AHStatusPill` remains a neutral renderer; `FinancialReportDisclosureStatusBadge` is a Finance compatibility adapter.
- Keep Prepare/Approve/Defer/Clear callbacks and period-close decisions outside the presentation composite. See `Docs/capabilities/finance/M1Z_FINANCIAL_REPORT_DISCLOSURE_COMPOSITE.md`.


## M2-A Financial report presentation composition

- Compose report-pack compliance and release governance only as separate panels; do not collapse their states into one `ReportStatus` or infer release readiness from a compliance ratio.
- `FinancialReportPackView.releaseControlSummary` is optional and must be supplied from the existing Finance release-control workflow. Omitting it preserves the prior view.
- Disclosure review, release sign-off/distribution and ledger period-close controls retain their own models, status mappings and action boundaries.
- Keep the composition presentation-only. Do not add persistence, authorization, approval transitions or release mutations to report widgets.
- See `Docs/capabilities/finance/M2A_FINANCIAL_REPORT_PRESENTATION_COMPOSITION.md`.


## M2-B Financial report release governance tests

- Keep report compliance, package integrity, required sign-off, management-measure readiness and distribution as independent inputs; never collapse them into one synthetic report status.
- Required sign-off and package-integrity checks are release gates. A completed distribution must not mask an incomplete required sign-off, and a changed/unverified package must block distribution.
- Distribution completion must respect recipient acknowledgement requirements; a sent-but-unacknowledged recipient remains incomplete when acknowledgement is required.
- Keep tests deterministic by exercising the existing `FinancialReportReleaseControlService` with explicit model fixtures. Do not introduce a parallel readiness calculator or weaken service rules to satisfy presentation tests.
- Provider invalidation tests must override the existing host-injected repositories/storage ports and prove the actual Riverpod dependency chain; do not infer durable persistence from in-memory notifier updates.
- See `Docs/capabilities/finance/M2A_FINANCIAL_REPORT_PRESENTATION_COMPOSITION.md` for the M2-B regression matrix and validation limits.
- The canonical report-pack screen must pass `currentFinancialReportReleaseControlSummaryProvider` into `FinancialReportPackView.releaseControlSummary`. Reuse this existing provider; do not reconstruct release readiness in the screen or in the presentation widget.
## Billing SQLite schema milestone (M2-E2)

- The optional `ky_billing_sqlite` package reuses the host-injected, already-open `alhambra_data.Database`. Never open/close a connection or add a parallel SQLite manager in a Billing adapter.
- Keep Billing's migration marker and tables separate from Accounting and never mutate SQLite `user_version`.
- Every authoritative Billing key and relationship repeats tenant and legal entity; enforce composite foreign keys and scoped unique constraints. Missing/blank scope is never a global default.
- Issued invoice snapshots are immutable evidence. Do not update/delete snapshot rows; corrections require a separately modeled business action/version.
- Schema creation and its version marker must commit in one host transaction. Reject newer/unknown schema versions and preserve unrelated tables.
- M2-E2 is schema-only: do not claim that numbering, issuance, idempotency replay, audit/outbox writes, authorization or a production reader are implemented. Define and test the issued snapshot payload before enabling writes.
- SQLite is an embedded/single-host adapter. Multi-host deployment requires a separate adapter with equivalent transaction and uniqueness guarantees.
- See `modules/finance/ky_billing_sqlite/README.md` and `Docs/capabilities/finance/BILLING_PERSISTENCE_ARCHITECTURE_M2E1.md`.


## M2-C Report release provider integration

- The canonical release summary is currentFinancialReportReleaseControlSummaryProvider; both the report-pack presentation and Report Release center must consume it rather than building separate summary calculations.
- Provider tests should override financialReportReleaseSignOffRepositoryProvider and financialReportReleaseDistributionRepositoryProvider with explicit repository fixtures, plus override unrelated report inputs such as package integrity and management-measure reconciliations when isolating the dependency graph.
- Exercise the real sign-off and distribution StateNotifier providers. Assert that writes and removals update the canonical summary through Riverpod invalidation; do not manually invalidate or recompute the summary in tests.
- In-memory repository tests prove only the in-process provider dependency contract. They do not establish snapshot durability, tenant/legal-entity isolation, encryption, hydration recovery or transaction guarantees.
- See Docs/capabilities/finance/M2A_FINANCIAL_REPORT_PRESENTATION_COMPOSITION.md for the M2-C scope and validation boundaries.
## Billing immutable invoice snapshot contract (M2-E3)

- Treat `BillingInvoiceSnapshot` as immutable issue-time legal/business evidence, not a mutable invoice aggregate or a calculation service.
- Preserve tenant AND legal-entity scope, invoice number/dates, seller/bill-to and distinct optional party roles, party registration/address snapshots, line descriptions, canonical decimal quantity strings, exact Money line amounts, exact invoice totals, tax evidence, and explicit rounding-policy identity.
- All authoritative monetary fields use shared `ky_money`; never use `double`, infer currency/scale, or recompute line amounts from quantity × unit price in the snapshot layer.
- Line subtotal/discount/tax/total values must reconcile exactly to invoice totals. Tax evidence amounts must reconcile exactly to invoice tax. Evidence is supplied by Tax/source authority; Billing preserves it and does not calculate tax or decide jurisdiction.
- Snapshot JSON is strict and versioned. Unknown fields/versions and malformed values fail closed. Add a new versioned reader/migration before changing persisted snapshot shape.
- Corrections use linked credit/debit notes or governed cancellation; never mutate issued snapshots.
- This package contract does not authorize or issue invoices, allocate numbers, post receivables/GL, or replace host actor authorization. Keep it Flutter/database/provider independent.
- See `Docs/capabilities/finance/BILLING_IMMUTABLE_SNAPSHOT_CONTRACT_M2E3.md`.

## M2-D report-release snapshot persistence boundary

- Keep sign-off and distribution as separate repositories and separate versioned snapshot keys; do not collapse their independent lifecycle evidence.
- The host must inject `FinanceSnapshotStorage` bound to trusted tenant AND legal-entity scope. Never introduce a global/default preference store in Accounting.
- Snapshot readers must validate `schemaVersion` and every collection/entry. Unsupported versions and malformed records fail closed; never silently skip malformed financial evidence or interpret it as an empty snapshot.
- Synchronous notifier mutations that schedule asynchronous writes are not proof of durable commit. Do not report a successful durable save until an awaited application contract returns after storage commit.
- Hydration failures must become observable application state before release actions are enabled. Never suppress a failed hydration and then present the empty in-memory state as authoritative.
- Snapshot decode tests prove serialization boundaries only. They do not prove transaction atomicity, audit/resolution atomic coupling, encryption, backup/restore, cross-device consistency, tenant authorization or crash recovery.
- See `Docs/capabilities/finance/M2D_REPORT_RELEASE_SNAPSHOT_DURABILITY.md` for the current boundary and next application-level gate.

## Billing transactional issue contract (M2-E4)

- Use `BillingInvoiceIssuer` as the single application boundary for authoritative invoice issuance; do not add a second issue coordinator in UI, plugin or persistence packages.
- Resolve `BillingScope` from authenticated host context and call the host authorization port. Scope is not a permission grant; deny/fail closed before mutation.
- Reuse a stable invoice ID and source idempotency tuple (tenant, legal entity, source system/type/ID, request version) across retries. Same fingerprint returns the original committed receipt; changed fingerprint conflicts. Never increment request version just to bypass a conflict.
- Reserve invoice number inside the same host `Database.transaction` as snapshot, invoice lifecycle, idempotency, immutable audit and outbox writes. Concurrency and uniqueness must be enforced by the durable adapter, not an in-memory counter.
- Build the final `BillingInvoiceSnapshot` only after number reservation through a deterministic, side-effect-free factory. Validate snapshot invoice ID, tenant and legal entity against the trusted request scope.
- Return a receipt and report success only after transaction commit. Any failure rolls back number reservation and all writes. Outbox delivery remains at-least-once; consumers deduplicate by event ID.
- Keep fingerprint generation canonical/versioned and host/source-owned. Do not hash arbitrary map iteration or infer an algorithm in the application contract.
- Do not add legacy `double` conversion, tax calculation, AR settlement, GL posting or payment execution to Billing issuance.
- M2-E4 adds contracts/tests only. Do not claim a production issue coordinator, authorization implementation, SQL writer or dispatcher exists until the next adapter milestone passes replay, mismatch, concurrency, scope-isolation and failure-injection tests.
- See `Docs/capabilities/finance/BILLING_TRANSACTIONAL_ISSUE_CONTRACT_M2E4.md`.


## Billing SQLite issue coordinator (M2-E5)

- Use `BillingSqliteInvoiceIssuer` only with an already-open host-injected `alhambra_data.Database`; never open/close the connection or create a parallel database abstraction.
- The host must inject actor authorization, invoice-number formatting policy and clock. Do not invent legal invoice prefixes, period formats, sequence padding or tax rules inside the adapter.
- SQLite `BEGIN IMMEDIATE` and the host transaction boundary must cover scoped counter reservation, immutable snapshot, invoice row, idempotency record, append-only audit and outbox. Return a receipt only after commit.
- Authorize before returning an idempotent replay. A revoked actor must not retrieve a prior receipt through a retry.
- Persist both fingerprint algorithm and content fingerprint. Legacy v1 idempotency rows migrate to `legacy-unspecified`; do not assume their algorithm or replay them as if verified.
- Same scoped source identity + same algorithm/fingerprint + same invoice ID returns the original snapshot. Changed fingerprint/algorithm or invoice ID conflicts. Scope every query by tenant AND legal entity.
- Snapshot factory is deterministic and side-effect-free; validate invoice ID, tenant, legal entity, reserved number and transaction issue time before any insert.
- Outbox writes are transactional; delivery is not implemented here and remains at-least-once. Consumers must deduplicate by event ID.
- M2-E5 does not implement a reader, dispatcher, AR allocation, GL posting, tax calculation or legacy `double` conversion. Keep legacy Billing as a migration source.
- See `Docs/capabilities/finance/BILLING_SQLITE_ISSUE_COORDINATOR_M2E5.md`.
## M2-E report-release mutation contract

- Report Release UI must await `financialReportReleaseGovernanceReadyProvider` before showing sign-off/distribution evidence or enabling actions. Hydration failure is an error, never an empty/default governance state.
- Persisted sign-off/distribution UI actions must call `recordResolutionAndPersist` or `clearResolutionAndPersist`; do not use legacy synchronous notifier mutations for user-visible durable actions.
- Show success only after the awaited repository `persist()` completes. On failure, retain the pending state, block subsequent mutations, and offer `retryPendingPersistence()` rather than replaying the same action and duplicating audit events.
- Keep sign-off and distribution separate. Their independent snapshot keys do not form a cross-store transaction.
- See `Docs/capabilities/finance/M2E_AWAITED_REPORT_RELEASE_MUTATIONS.md`.

 
See `Docs/capabilities/finance/M2F_REPORT_RELEASE_PERSISTENCE_INTEGRITY.md` for the CI findings and corrective changes.

## M2-F report-release persistence integrity

- Awaited sign-off and distribution record, clear and retry mutations serialize per notifier. Do not allow overlapping writes to race snapshots or publish an older completion after a newer mutation.
- A failed write blocks later awaited mutations until the pending snapshot is retried successfully; retries must not append a second audit event for the same user action.
- Test record, clear, concurrent mutation ordering, hydration failure, write failure and retry for both independent repositories.
- Keep sign-off and distribution as separate persistence stores. Per-store serialization does not create a cross-store transaction or atomic release commit.
- Preserve the repository's real public barrel contract in package smoke tests; remove stale template Calculator tests rather than reintroducing placeholder APIs.


## M2-H report-release host persistence contract

- Treat `FinanceSnapshotStore.read/write` as an asynchronous whole-snapshot port only; the interface does not itself guarantee atomic replacement, crash durability, encryption, backup/restore or remote consistency.
- Each report-release snapshot must keep its resolution state and corresponding audit evidence in the same versioned envelope. Do not split one logical mutation into independent resolution and audit writes.
- Local sign-off/distribution repository mutation methods must not launch hidden fire-and-forget persistence for the awaited application path. A logical awaited mutation must have one observable commit result.
- A completed `persist()` call is not proof of atomicity or crash durability until the concrete host adapter documents and tests its commit boundary.
- Bind every snapshot read/write to trusted host-provided tenant AND legal-entity scope. Fail closed on missing scope, malformed records and unsupported schema versions.
- Keep sign-off and distribution independent; no cross-store transaction is implied.
- See `Docs/capabilities/finance/M2H_REPORT_RELEASE_HOST_PERSISTENCE_CONTRACT.md` for the audit findings and adapter acceptance matrix.
