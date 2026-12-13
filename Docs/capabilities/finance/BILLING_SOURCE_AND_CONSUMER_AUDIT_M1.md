# Billing Source and Consumer Audit — M1

**Status:** Partial, source-backed audit. No source files, imports, routes, providers, models or persistence were changed.
**Audited branch:** `main` (Git tree inspected recursively; see evidence/limitations below).
**Scope:** `modules/finance/billing/`, `modules/finance/ky_billing/`, and adjacent invoice/AR/payment code in `modules/finance/ky_financial_core/`.

## Executive finding

The M0 description that `ky_billing` is simply a placeholder is incomplete. Its package-level public entry point and manifest are still generated starter scaffolding, but the nested `lib/billing/` tree is a substantial legacy implementation. It must be audited and harvested, not discarded or rebuilt wholesale.

The repository tree contains:

| Area | Tracked files | Observed structure |
|---|---:|---|
| `modules/finance/billing/` | 3 | Two legacy app-style Dart files and an empty `models/status` artifact |
| `modules/finance/ky_billing/` | 424 | 416 library files, one Calculator-only test, package metadata |
| `modules/finance/ky_financial_core/` | 43 | 35 library files plus metadata/test; includes invoice, AR, payment and broad finance UI |

Within `ky_billing/lib/billing/`, 415 Dart files are distributed across 64 models, 8 repositories, 22 state/provider files, 82 utilities and 235 widgets, plus 4 root files. Counts are path-based inventory, not proof that each file is reachable, used or production-ready.

## Evidence-backed source map

### 1. `billing/` — legacy standalone/demo UI

- `billing.dart` defines local Tenant and BillingInvoice models, tenant/invoice/statistics providers and a large dashboard UI in one file.
- Providers return hard-coded demo data after artificial delays. Monetary values are `double`; the UI is not a durable billing backend.
- The file contains duplicate Riverpod imports and sample external logo URLs with malformed repeated `https://` prefixes.
- `bill_prod.dart` combines tenant selection, product catalogue, cart and checkout-like UI. Products/prices are hard-coded, cart totals use `double`, and the checkout button only closes the sheet rather than issuing an order or invoice.
- Disposition: **legacy presentation/demo; preserve as migration evidence, do not canonicalize as domain logic.** Trace routes/imports before forwarding or retiring.

### 2. `ky_billing/` — substantial legacy billing implementation, package shell not ready

- `pubspec.yaml`: generated description, version `0.0.1`, SDK `^3.12.2`, Flutter minimum `>=1.17.0`, and only Flutter declared as runtime dependency despite source imports for Riverpod, intl and other packages. Manifest is not credible package metadata.
- `lib/ky_billing.dart`: only exports a generated `Calculator`; no billing public API is exposed through the package root.
- `test/ky_billing_test.dart`: tests only Calculator.addOne. It provides no invoice, issue, persistence, tenant-scope or host-composition coverage.
- `lib/billing/billing.dart`: a very broad internal barrel exports invoice, issue-outbox, repositories, providers, utilities, widgets, policy/exception-relief and business-domain pack/navigation/diagnostics concerns. It imports Flutter Material and Riverpod, so it is not a domain-only API.
- `billing_routes.dart`: route registry includes dashboard, work center, workspaces, invoices, create invoice, insights, issue outbox, policies, products/checkout and diagnostics. The route catalogue is much wider than core invoice lifecycle.
- Core model files include `BillingInvoice`, `BillingInvoiceDraft`, line items, issue command/plan/policy, payment schedule, tax mode, status and issue outbox records.
- `BillingInvoiceDraft.amount`, `BillingInvoice.amount`, line quantity/unit price/discount/tax rate and issue-plan subtotal/tax/total use `double`. This is a high-priority correctness blocker for authoritative financial use.
- `BillingInvoiceIssueCommand` already carries an idempotency key, draft fingerprint, tenant ID, requested timestamp, channel and a payload snapshot. This is useful design material, but the payload serializes monetary values as numeric doubles and lacks demonstrated versioned exact-money/currency semantics.
- `BillingInvoiceIssueOutboxRepository` has an in-memory implementation with idempotency-key collision checks and fingerprint comparison. This is a useful reference adapter, not durable persistence or cross-process uniqueness.
- `billing_invoice_create_provider.dart` defaults to `DemoBillingInvoiceCreateRepository`; `billing_invoice_issue_outbox_provider.dart` defaults to `InMemoryBillingInvoiceIssueOutboxRepository` and a demo sync client. The visible orchestration enqueues, marks syncing and calls the demo create repository. This does not establish atomic invoice issuance, durable numbering, server-side authorization or a transactionally coupled outbox.
- `BillingInvoiceStatus` includes draft/pending/paid/overdue/voided. The parser falls back to pending for unknown values; this must be reviewed before treating persisted unknown statuses as safe.
- `BillingInvoiceTaxMode` is only exclusive/inclusive/exempt. It is not a jurisdictional tax determination/evidence model.
- Disposition: **harvest and refactor by capability; retain compatibility until consumer and persistence graphs are complete.** Do not publish this package as-is.

### 3. `ky_financial_core/` — competing invoice/AR/payment presentation and demo models

- `invoice/invoice.dart` and `invoice/invoice_provider.dart` define another Invoice shape and invoice providers with hard-coded sample records; the provider file includes overlapping provider declarations and demo payment data.
- `ar/ar_provider.dart` calculates receivable/overdue/paid summaries from `invoicesProvider` using `double` and imports invoice state from the adjacent finance source.
- `payment/payment.dart` is a simple invoice-linked payment DTO using `double`; it is not a payment execution/provider contract.
- `ar/ar.dart` is empty.
- Disposition: **AR owns receivable balance and allocation; Payment owns execution/settlement evidence; Billing owns invoice documents and lifecycle.** Preserve compatibility and trace exact consumers before separating or replacing these overlapping models.

## Initial disposition matrix

| Source | Current evidence | Proposed disposition | Gate |
|---|---|---|---|
| `billing/billing.dart` | Monolithic dashboard with demo tenant/invoice/stat providers | Deprecate/replace presentation incrementally | Route/import/provider consumer graph |
| `billing/bill_prod.dart` | Demo catalogue/cart/checkout UI; no actual checkout commit | Split Commerce/POS presentation from Billing; retire only after route migration | Product/cart ownership and app routes |
| `ky_billing/lib/ky_billing.dart` | Calculator-only package entry point | Replace with deliberate public facade after API design | Public API and downstream import inventory |
| `ky_billing/lib/billing/models/*invoice*` | Existing invoice, draft, line, issue and status models | Canonicalize selectively; exact-money and immutable issued snapshot redesign | Serialization, persisted payloads and consumer audit |
| `ky_billing/lib/billing/repositories/*` | Demo create, in-memory outbox, sync abstraction | Keep ports; replace demo adapters with host-injected durable implementations | Storage and transaction contracts |
| `ky_billing/lib/billing/states/*` | Riverpod orchestration defaults to demo/in-memory adapters | Keep in UI/application adapter, remove from domain core | Host composition and provider consumers |
| `ky_billing/lib/billing/utils/*` | Mixed calculation, formatting, policy, route and domain-pack helpers | Split by ownership; retain only billing-domain utilities | Import graph and semantic review |
| `ky_billing/lib/billing/widgets/*` | 235 UI files, including billing and product/release/diagnostics surfaces | Separate invoice UI, billing operations UI and unrelated product/admin workspaces | Route and widget consumer inventory |
| `ky_financial_core/lib/invoice/*` | Legacy invoice DTO/providers with demo records | Compatibility facade/read-model migration to Billing + AR | All consumers and serialized data |
| `ky_financial_core/lib/ar/*` | AR summary over invoice provider; empty AR barrel | Canonical AR read models/allocations, not invoice ownership | Finance contract and ledger integration |
| `ky_financial_core/lib/payment/*` | Simple invoice-linked Payment DTO | Replace/forward to Payment capability contract | Payment ownership and external consumers |

No row above authorizes deletion or data migration.

## Consumer and persistence audit status

The repository tree and selected source files were inspected through GitHub's repository APIs. This provided path inventory and source contents, but not a local checkout.

The following remain **unknown / unverified**:

- Full repository-wide imports, exports, `part` declarations and downstream package consumers.
- Runtime route registration, deep links, dynamic contribution registration and app entry points referencing either legacy Billing area.
- All provider/DI registrations and whether any nested widgets are reachable in current products.
- Actual persistence adapters, database collections/tables/keys, serialized records, backups, exports, external API payloads and historical fixtures for invoice/outbox data.
- Server-side invoice numbering, approval, tenant/legal-entity authorization, tax decisions, AR allocations and ledger posting behavior.
- Whether the in-memory/demo implementations are the only adapters or merely defaults in this package.
- Complete file-by-file semantic equivalence and generated-code relationships.

GitHub code search returned no usable consumer results in this audit session; this is not evidence that there are no consumers. The repository's prescribed `scripts/architecture/source_dependency_graph.py` scanner and its unit tests were not run because no local checkout/command execution was available in this audit. The tree is not truncated, but a tree listing cannot reveal dynamic references or persistence semantics.

## M1 acceptance gates still open

1. Run the repository source dependency graph scanner and its unit tests from a checkout; retain JSON/Markdown artifacts.
2. Complete repository-wide import/export/part, route/deep-link, provider/DI and test consumer graph for the three source areas.
3. Inspect every serializer and persistence adapter, including schema/key versions, backup/restore, export/import and old fixtures.
4. Inventory all 415 files under `ky_billing/lib/billing/` by semantic role and reachability; the current count is not a per-file semantic audit.
5. Confirm canonical Finance Money/Currency, AR, Accounting posting, Tax, Payment, Customer and Document contracts before changing model ownership.
6. Produce a reviewed per-file keep/canonicalize/migrate/forward/deprecate/retire matrix with exact consumers and rollback gates.

## Recommended M2 direction

Do not start by rewriting the 235 widgets. First establish a small Flutter-independent Billing domain contract using the existing Finance Money/Currency primitive, with versioned serialization and immutable issue snapshots. Keep Riverpod, routes, widgets and demo adapters outside that core. Then add host-injected issuance/numbering/audit/outbox ports and integration tests before replacing any current demo repository.

## Validation

- Recursive Git tree inspection completed with `truncated=false`.
- Read representative manifests, public entry points, invoice/draft/line/issue/outbox models, create/outbox repositories/providers, route registry, legacy dashboard/cart UI, adjacent AR/payment sources and the current package test.
- Formatter, analyzer, package tests, repository scanner and CI were not run.
- No source implementation or persisted format was modified.
