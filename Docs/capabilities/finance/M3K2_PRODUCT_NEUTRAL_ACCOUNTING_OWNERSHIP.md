# M3-K2 — Product-neutral Alhambra Accounting ownership

## Decision

Accounting is a reusable Alhambra Finance capability. It is not a Kaysir subsystem and has no dependency on any product's application, database, UI, routes, providers, identity model or lifecycle.

The Finance family is an organizational boundary. Accounting is one independently composable capability within it. Products opt in through Alhambra's existing module/plugin composition and explicit public contracts.

## Canonical ownership

Accounting owns:
- chart of accounts and account lifecycle;
- journal draft, approval and posting policies;
- general ledger and immutable posted entries;
- trial balance and accounting statements;
- fiscal/financial-period controls and close evidence;
- accounting dimensions and posting classifications where governed by accounting;
- accounting standards profiles, versioned mappings and report presentation rules.

Other capabilities retain their own operational facts. Commerce owns orders, POS owns terminal sessions, Project owns operational budgets/cost attribution, Inventory owns stock movements and quantities, Billing owns invoice lifecycle, Payment owns provider execution, and Tax owns jurisdiction-specific tax determination. These capabilities publish approved source facts or immutable events; Accounting decides their accounting treatment.

## Package identity migration

The current `ky_accounting` and `ky_accounting_sqlite` names are historical compatibility names. They are not the target Alhambra namespace.

Target package identities:
- `alhambra_accounting`: Flutter-independent Accounting domain/application contracts and policies.
- `alhambra_accounting_sqlite`: optional embedded SQLite persistence adapter.
- A separate Flutter/Riverpod presentation package only where a real host consumer requires it.

Migration is additive and evidence-driven:
1. Inventory every package import, export, `part`, generated source, pubspec path dependency, test, CI workflow and documentation reference.
2. Separate Flutter-independent domain/application contracts from Flutter/Riverpod UI and host composition.
3. Add neutral package paths and forwarding exports without changing serialized payloads or persisted keys.
4. Migrate internal consumers and validate package dependency acyclicity.
5. Add deprecation guidance and a compatibility window for external consumers.
6. Remove legacy package paths only after repository-wide and downstream consumer evidence proves safe retirement.

Do not use a bulk rename, rewrite git history, or break public imports as a shortcut.

## Persistence and transaction ownership

The Accounting domain depends only on ports. Persistence implementations are optional adapters selected by the host:
- SQLite for embedded/single-host deployments;
- server relational database adapters for multi-instance deployments;
- other adapters only when they can meet the same conformance guarantees.

A production posting transaction must atomically include exact ledger entries, source idempotency, authoritative posting context/period guard, immutable audit evidence and outbox records. CoA and financial-period master data must use the same authoritative transaction/session where the selected adapter supports those operations. A process-local lock is not a substitute for cross-process database concurrency control.

Trusted scope is resolved by host authentication/authorization and explicitly binds tenant, legal entity and accounting company. Do not assume those identifiers are equal. Never accept authoritative scope from an untrusted request or imported snapshot.

No adapter may silently degrade to preferences, asynchronous snapshot writes, an in-memory repository or a demo seed for authoritative financial state. Missing persistence, authorization, period state, schema support or transaction capability fails closed.

## Reporting standards

Accounting supports multiple reporting regimes (including PSAK and IFRS) through versioned, effective-dated standard profiles and mappings. Standards are not hard-coded as a single global chart or a single universal statement layout. The entity's reporting basis, jurisdiction, effective date and adopted standard version are explicit inputs to reporting. Preserve historical reports against the standard version used to produce them.

## Readiness gates

A package is not production-ready until:
- domain packages are Flutter-independent and have deliberate public barrels;
- manifests and dependency graphs resolve without product-specific imports;
- exact-money arithmetic and versioned serialization are used for authoritative values;
- database adapter conformance tests prove atomicity, rollback, replay, tenant isolation, period-close/posting races and restart durability;
- migrations preserve historical data and provide quarantine/recovery for malformed or ambiguous records;
- authorization, audit, outbox, observability and failure behavior are tested;
- CI runs formatter, analyzer, unit, integration and compatibility tests on the repository's supported Flutter/Dart toolchain.

## Explicit non-goals

This milestone does not create a new database schema or claim that an absent host database adapter has been implemented. It does not make SQLite mandatory, create a new module manager, import product-specific host code, or migrate historical production data without evidence.

## Next implementation sequence

1. Remove product-specific storage imports by replacing them with explicit Alhambra storage ports.
2. Extract Flutter-independent Accounting contracts into the neutral package path.
3. Extend the SQLite adapter to the shared master-data transaction contract with migration-safe schema evolution.
4. Add server-database adapter conformance tests and implementation when a selected server persistence technology is available.
5. Integrate optional product capabilities through source adapters and versioned events.