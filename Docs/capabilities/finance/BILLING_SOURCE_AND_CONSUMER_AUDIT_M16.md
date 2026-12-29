# Billing Source and Consumer Ownership Audit — M16

**Status:** Repository-tree and source-backed ownership audit. No production source, route, provider, package dependency, persisted record or runtime behavior is moved or deleted in this milestone.
**Base revision:** `d933b59d4753560f93558c49e5f79d93a4af2828`.

## Decision

Keep `ky_billing_domain`, `ky_billing_application` and `ky_billing_sqlite` as the narrow invoice-lifecycle foundations. Treat `ky_billing` as a legacy Flutter migration surface, not a single bounded Billing capability package. Do not expand its root barrel or move files until concrete imports, route registrations, host adapters and persisted-data ownership have been verified.

M15's shared empty-state migration is presentation-only. It does not validate the broader legacy package graph or make the package a production SDK.

## Evidence inspected

- Recursive `main` tree and the `ky_billing` source/package paths.
- `modules/finance/ky_billing/README.md`, `pubspec.yaml`, `lib/ky_billing.dart`, `lib/billing/billing.dart`, `billing_features.dart`, `billing_routes.dart`.
- Existing Billing M0/M1, M2-D host/plugin, M2-D4 reader, M2-E persistence, domain and application package documentation.
- Existing Finance family and capability ownership documents.

The earlier M1 source inventory recorded 416 library files and classified 64 models, 8 repositories, 22 provider/state files, 82 utilities and 235 widgets. These are tracked-file counts, not proof that each file is reachable, used, production-ready or safe to move.

The repository tree confirms separate package boundaries already exist for `ky_billing_domain`, `ky_billing_application` and `ky_billing_sqlite`. It also confirms adjacent legacy sources in `modules/finance/billing`, `ky_financial_core`, `ky_accounting` and `ky_cashier`. A tree inventory alone does not prove the full downstream import graph.

## Ownership disposition

| Concern currently present in legacy Billing | Canonical owner / disposition | Migration rule |
|---|---|---|
| Invoice drafts, invoice documents, issue lifecycle, immutable snapshots and numbering | **Billing** | Keep in Billing; use exact `ky_money` and `ky_billing_domain` contracts. |
| Invoice issue command, idempotency, audit and transactional outbox | **Billing application + host persistence adapter** | Keep contracts in Billing; durable implementation must commit snapshot, number, idempotency, audit and outbox atomically. |
| Invoice read projection | **Billing application port** | Host supplies durable authorized source scoped by tenant and legal entity. Do not adapt demo/in-memory legacy repositories. |
| AR balances, allocation, aging and write-off | **Accounts Receivable** | Billing emits invoice facts; AR owns receivable balances and allocation. Any legacy collection panels are presentation/workflow evidence, not AR ownership. |
| GL journals and posting | **Accounting** | Billing must not create a second ledger or post directly from UI state. |
| Payment methods, attempts, provider callbacks and settlement evidence | **Payment / host adapters** | Keep payment execution outside Billing; committed allocation is distinct from provider callback. |
| Tax jurisdiction and determination | **Tax capability** | Billing stores the applied tax evidence and versioned decision; it does not infer tax from locale or currency. |
| Product catalogue, product categories, product cards, cart and checkout | **Commerce / POS** | Extract only after tracing product/order IDs, pricing snapshots, routes and consumers. Billing consumes approved billable source references. |
| Subscription, usage, milestone and external follow-up queues | **Source capability + optional Billing schedule/collection integration** | A schedule creates billable work; it is not an invoice, receivable or payment. Do not make subscription or project dependencies mandatory. |
| Business-domain packs, domain profiles, module catalogs and readiness/blueprint panels | **Product/vertical composition or capability catalog** | These describe how a product is assembled; they are not invoice lifecycle. Identify the actual catalog owner before extraction. |
| Product packages, editions, release channels, launch plans, release manifests, release gates and release workspace | **Product/release management capability** | Move out of Billing only after route, persistence and consumer evidence identifies the owning product capability. Do not create a new generic release package by assumption. |
| Diagnostics route/context/section registries and diagnostics dashboards | **Platform diagnostics / observability composition** | Billing may contribute Billing-specific diagnostic facts; it must not own a general diagnostics framework. |
| Policy exception, relief, approval guidance and remediation plans | **Owning policy/domain capability** | Keep only Billing-specific invoice policy decisions in Billing; cross-domain relief and governance need an explicit owner and authorization boundary. |
| Tenant selection, navigation, route definitions and page builders | **Host composition / optional Billing UI adapter** | Tenant/legal-entity scope is trusted host context, not a Billing route parameter. Use the existing Alhambra plugin API; do not add another route or plugin manager. |
| Cash forecast, collection metrics and dashboard summaries | **Finance reporting / AR read models** | Billing can consume or display governed projections; do not duplicate cash or receivable authority. |

## Confirmed package and integration constraints

1. `ky_billing/lib/ky_billing.dart` remains a generated Calculator placeholder. Do not replace it with a broad barrel over the legacy mixed implementation.
2. `lib/billing/billing.dart` is a Flutter/Riverpod-heavy internal barrel. It exports invoice, issue-outbox, dashboard, business-domain, diagnostics, product-release, policy and navigation surfaces together.
3. `BillingFeatures` still imports legacy `ky_core` feature-route APIs. Existing route audits also identify legacy `kaysir` and GoRouter coupling. This is not the Alhambra plugin API.
4. The existing Alhambra plugin API remains the only host integration direction. A Billing adapter is optional and deferred until package dependencies, views, navigation, lifecycle cleanup and deep-link behavior are verified.
5. The legacy invoice and product DTOs include `double` monetary fields. Never silently map them to exact Money or reinterpret their historical numeric payloads.
6. The default legacy invoice create and issue-outbox implementations are demo/in-memory. They do not prove durable issuance, cross-process idempotency, tenant/legal-entity isolation or atomic audit/outbox behavior.
7. `ky_billing_application` and `ky_billing_domain` are Flutter-independent. Keep UI, Riverpod, GoRouter, persistence SDKs and plugin runtime out of those packages.
8. `ky_billing_sqlite` is an optional adapter over host-injected Alhambra Data contracts. Its existence does not prove a production read path or production issuance coordinator.

## Consumer graph: what is and is not established

The recursive tree and source files establish the presence of the package, legacy route registry, internal exports, separate Billing packages and adjacent Finance sources. They do **not** establish a complete repository-wide downstream import graph, generated-code graph, saved deep-link graph, runtime registration graph, or external consumer inventory.

Before any file move/delete, M17 must produce a checkout-backed graph with:
- every Dart import/export/part reference to the candidate symbols and package URIs;
- package manifests, path dependencies and generated references;
- route registration, deep links, saved navigation identities and page-builder references;
- provider construction/override and host composition sites;
- persistence tables, serialized payloads, backups and migration readers;
- tests, examples, app entrypoints and external/public API consumers.

A code-search miss or an absent path in the tree is not evidence that no consumer exists.

## M16 outcome and next implementation gate

- Ownership boundaries are explicit enough to prevent further growth of `ky_billing` as a catch-all.
- No source was moved or deleted; no API or serialized format changed.
- Do not add package dependencies or public barrels as part of this audit.
- M17 should build the complete source/consumer graph from a checkout and choose one bounded extraction only where all consumers, data ownership and compatibility are proven. Preferred candidate for investigation: Commerce-owned product/cart/checkout surfaces, because their domain ownership is distinct from invoice lifecycle. This is not authorization to move them until graph evidence is complete.
- The package architecture guardrail failure observed on the M15 merge commit remains a separate CI issue; this document does not claim it is resolved.
