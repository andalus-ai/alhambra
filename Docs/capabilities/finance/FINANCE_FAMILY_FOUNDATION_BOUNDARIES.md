# Finance family and shared foundation boundaries

## Decision

Treat `modules/finance/` as an organizational family containing independent financial capabilities, shared primitives, adapters and legacy migration sources. It is not a package, runtime, plugin or mandatory dependency.

Do not create a monolithic `ky_finance_core` or `finance_foundation` merely to collect common classes. The existing `ky_money` package is the current shared primitive and should remain narrow.

## Why this boundary

A reusable product foundation needs two properties at once:

1. Financial capabilities share exact, consistent value semantics and selected cross-cutting contracts.
2. A product can adopt Billing, Accounting, Wallet or another capability independently without importing unrelated workflows, storage engines, UI or policy.

A family folder provides discovery and governance without becoming a runtime dependency. A small foundation provides stable shared language without becoming a god package.

## Foundation contents and exclusions

### Current canonical shared primitive

**`ky_money`**
- Exact Money value, currency code value semantics and explicit rounding.
- Flutter-independent; no provider SDK, network, persistence, tenant authorization or UI.
- No currency catalog, FX provider, invoice, tax, receivable, payable or ledger ownership.

### Potential shared contracts — only after proven reuse

- Currency metadata/catalog contract, separate from value semantics and its network/UI adapters.
- FX quote/conversion contracts, separate from the Money primitive and optional for consumers that do not convert currencies.
- Fiscal period/calendar contract, only if Accounting, Tax, Billing and Reporting agree on common semantics and at least two independent consumers need it.
- Financial dimensions and legal-entity scope DTOs, only where their semantics are genuinely shared. Trusted scope and authorization remain host responsibilities.

Do not move a concept into foundation solely because several files use a similarly named class. Verify semantic equivalence, lifecycle, invariants and independent consumers first.

### Explicit exclusions

| Concept | Canonical owner |
|---|---|
| Chart of accounts, journals, ledger, posting and reversal | Accounting |
| Invoice documents and lifecycle | Billing |
| Receivable balances, allocation and collection | AR |
| Payable obligations, vendor settlement and payment runs | AP |
| Provider execution and settlement evidence | Payment / host adapters, with explicit ownership |
| Cash positions, bank accounts and reconciliation | Treasury / Cash |
| Jurisdictional tax decisions and tax returns | Tax |
| Budgets and financial forecasts | Budgeting |
| Report definitions, mappings, disclosures and report packages | Financial Reporting |
| Close orchestration and checklists | Financial Closing; ledger close state remains Accounting-owned |
| Stored-value liability and wallet lifecycle | Wallet |
| Syirkah-specific contracts and profit allocation policy | Syirkah domain/policy pack |
| Stock quantities, warehouse and inventory movement | Inventory / Supply Chain |

Capability boundaries may be split into separate packages only when the source graph, consumer needs and independent lifecycle justify it. The table expresses logical ownership, not a demand to create all packages immediately.

## Dependency direction

```text
Host / Product composition
  |-- selects Accounting
  |-- selects Billing
  |-- selects AR/AP/Payment as needed
  |-- selects Tax/Reporting/Closing as needed
  |
  +--> Capability contracts and adapters
          |
          +--> ky_money and other small shared contracts

Shared primitives -X-> capabilities
Capability A -X-> Capability B private implementation
Capability A ----> Capability B public contract (only when direction is valid)
Adapters --------> capability ports
Capability domain -X-> Flutter, Riverpod, routing, database/provider SDK
```

Cross-capability flows use public versioned contracts, immutable DTOs, host-injected ports, events or read models. Avoid mutual package dependencies. If two capabilities need the same contract, place only that contract in a neutral lower-level owner or mediate through host composition.

## Directory/package organization

- Keep `modules/finance/` as a family index, not a Dart import target.
- Use a capability directory for independently owned business behavior.
- Use separate domain/application/ports/adapters/presentation packages only when their dependency and release boundaries warrant it.
- Keep persistence/provider adapters optional and technology-specific.
- Do not create a package per screen, model or folder.
- Do not make a capability installable/plugin-ready based only on a folder or manifest.

Example logical layout (target direction, not an immediate bulk move):

```text
modules/finance/
  ky_money/                 # current exact-money primitive
  accounting/               # capability boundary; migrate ky_accounting sources
  billing/                  # capability boundary; migrate ky_billing sources
  receivables/              # when separately justified
  payables/                 # when separately justified
  payment/                  # provider-neutral contracts; provider adapters separate
  treasury/                 # cash/bank/reconciliation
  tax/
  budgeting/
  reporting/
  closing/
  wallet/
  syirkah/
  adapters/
    accounting_sqlite/      # optional adapter, not domain foundation
```

Do not execute this as a mass rename or directory move. Existing paths and persisted payloads are compatibility surfaces. Move incrementally after import/export, route, provider, persistence, backup, generated-code and consumer tracing.

## How to decide whether to extract a shared package

A shared package is justified only when all conditions hold:

1. At least two independently owned capabilities have real consumers of the same semantics.
2. The concept has stable invariants and a clear owner independent of those capabilities.
3. Reuse cannot be achieved by consuming an existing canonical package or a narrow public contract.
4. The dependency remains acyclic and does not pull UI, storage, provider SDKs or unrelated policies into the primitive.
5. The package has a deliberate public API, versioning/compatibility policy and focused tests.
6. A documented migration plan exists for existing duplicate/legacy implementations.

Otherwise keep the concept in its current owner and expose a small integration contract if needed.

## Preventing delegated-agent README conflicts

- The family README is owned by family-level maintainers and is a concise index/architecture contract.
- Capability agents edit their own capability README, AGENTS, source and capability docs. They do not rewrite the family README to describe local implementation details.
- Family README or family AGENTS changes require explicit cross-capability impact and coordinated review.
- Never append milestone notes to the family README. Put evidence in a milestone document and link it.
- Prefer a small, section-scoped change. Preserve unrelated edits from parallel agents; do not replace the whole file from an old checkout.
- Before editing a shared README, fetch the current base version, inspect recent changes/PRs, rebase or coordinate overlapping work, then update only the required section.
- If a capability's status changes, update its row in the family source map and its own README in the same coordinated change.
- Keep one canonical source for each policy. Other documents link to it instead of copying it.

## Migration gates for the current tree

- `ky_money`: preserve as the canonical exact-money primitive.
- `ky_currency`: separate currency catalog/reference data, FX quote/conversion, network clients and UI; do not expand it into Finance Foundation.
- `ky_financial_core`: inventory and split by ownership; do not rename it to Finance Foundation.
- `ky_accounting` + `accounting/`: converge on Accounting ownership with compatibility facades and consumer evidence.
- `ky_billing` + `billing/`: selectively harvest and canonicalize Billing; do not treat the package shell as ready.
- `financial_closing/`: separate Accounting period/ledger controls, close orchestration and report generation.
- `inventory/`: migrate inventory ownership out of Finance after tracing imports and persisted data.
- `ky_accounting_sqlite`: keep optional and explicitly embedded/single-host unless its adapter guarantees are proven for another deployment model.

## Acceptance criteria

- A product can compose any one financial capability without importing the entire Finance family.
- Shared primitives have no dependencies on capability packages.
- Each capability has a named owner, public API, dependency list, tests and documented lifecycle.
- No cross-capability private imports or cyclic dependencies.
- Family and capability READMEs have distinct responsibilities and no competing copies of the same policy.
- Legacy migration paths preserve imports and data compatibility until evidence supports retirement.
- Package readiness, durability, tenant isolation and production claims are backed by tests and runtime evidence, not documentation alone.
