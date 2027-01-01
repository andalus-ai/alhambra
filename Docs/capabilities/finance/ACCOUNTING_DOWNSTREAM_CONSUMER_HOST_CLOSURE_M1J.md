# Accounting Downstream Consumer and Host Closure — M1j

**Status:** repository-manifest and host-composition audit; documentation only.
**Baseline:** main at `c8345e79ebbc2100d7ac626b97386f7d5a790d4f`.
**Related change:** draft PR #1050 proposes extracting `alhambra_accounting_sqlite`; this audit describes the current main baseline and does not assume that PR is merged.

## Executive decision

The repository does not currently demonstrate a production Alhambra app host consuming the neutral Accounting persistence adapter. The current Alhambra app does not directly depend on `alhambra_accounting`, `ky_accounting`, or `ky_accounting_sqlite`, and its plugin composition does not register an Accounting domain plugin.

Within the 17 Finance package manifests inspected, `ky_accounting_sqlite` is the only direct package dependency on `ky_accounting`. No other Finance manifest inspected declares `ky_accounting_sqlite` or an Accounting adapter dependency. This is manifest-level evidence, not complete source, dynamic, external, or deployed-consumer closure.

**Decision:** do not wire the new SQLite adapter into `alhambra_app` merely to demonstrate use. Accounting is an optional capability. A product host should opt into the Accounting plugin/application composition only when it has a real Accounting use case and trusted tenant/legal-entity/company context, durable storage ownership, authorization policy, and lifecycle management.

## Evidence

### 1. Finance package manifest graph

Inspected all 17 package manifests under `modules/finance`:

- `alhambra_accounting`
- `ky_accounting`
- `ky_accounting_sqlite`
- `alhambra_finance_cash`
- `alhambra_finance_cash_application`
- `alhambra_finance_cash_sqlite`
- `ky_billing`
- `ky_billing_application`
- `ky_billing_domain`
- `ky_billing_sqlite`
- `ky_cashier`
- `ky_currency`
- `ky_financial_core`
- `ky_money`
- `wallet` (manifest package name: `alhambra_finance_wallet`)
- `acc_core`
- `acc_gl`

Manifest observations:

- `ky_accounting` depends on `alhambra_accounting` and `ky_money`.
- `ky_accounting_sqlite` depends on `alhambra_accounting`, `ky_accounting`, and `sqlite3`.
- The remaining Finance manifests inspected do not directly depend on `ky_accounting` or `ky_accounting_sqlite`.
- Cash and Billing use their own domain/application/storage boundaries; no direct dependency on the Accounting SQLite adapter was identified in their manifests.
- The proposed neutral package in PR #1050 would introduce the intended direction `alhambra_accounting_sqlite -> alhambra_accounting + sqlite3`, while the old package retains the legacy adapter and compatibility export.

### 2. Alhambra app host

The current `alhambra_app/pubspec.yaml` declares platform/workbench packages and optional project/commerce integrations. It does not directly depend on any of:

- `alhambra_accounting`
- `ky_accounting`
- `ky_accounting_sqlite`
- `alhambra_accounting_sqlite`

The app's plugin composition uses the generic `BuiltInPluginLoader`. Its `injectedDomainPluginPacksProvider` defaults to an empty list; the standalone app explicitly selects its Community platform plugin bundle. The generic loader itself intentionally imports no domain plugins. No Accounting plugin registration or Accounting persistence host composition is established by these inspected files.

This is consistent with Alhambra being a neutral workbench: the host should not acquire a mandatory Finance/Accounting dependency.

### 3. Legacy Accounting UI integration

`modules/finance/ky_accounting/lib/accounting/accounting_features.dart` defines a legacy `FeaturesBase` route registrar. It imports Kaysir application routes, screens, `go_router`, and `ky_core`. It is not an `AlhambraPlugin` implementation and does not establish integration with the current Alhambra plugin runtime.

The `ky_accounting` public barrel exposes transitional Accounting models, ports and services. It is not itself proof of a running host, durable storage configuration, or app-level registration.

### 4. SQLite compatibility evidence

The current main baseline still exposes the legacy and exact/master-data adapters from the `ky_accounting_sqlite` public barrel. The legacy posting tests exercise the `ky_accounting` models/ports, legacy schema v1, and byte-preserving legacy JSON fixture. PR #1050 proposes moving the exact/master-data implementation while forwarding those APIs from the old barrel.

The current repository evidence does not identify a deployed database path, production host that opens it, external package consumer, backup/restore owner, or migration window.

## Consumer closure confidence

| Surface | Finding | Confidence / limit |
|---|---|---|
| Finance package manifests | Only `ky_accounting_sqlite` directly depends on `ky_accounting`; no other Finance manifest directly references the SQLite adapter | High for the 17 inspected manifests |
| Alhambra app manifest | No direct Finance/Accounting package dependency | High for current manifest |
| Alhambra app plugin composition | Domain plugin injection defaults empty; no Accounting registration shown in inspected host files | High for inspected composition files, not all external hosts |
| Legacy route registration | Kaysir/`ky_core` feature registrar, not current Alhambra plugin | High for inspected file |
| Repository-wide source imports | Not fully closed: code-search results were empty/incomplete and lexical search cannot prove dynamic references | Unverified |
| External packages, dynamic loading, deployed apps/data | Not visible from this repository snapshot | Unknown |

## Integration contract before any real host adoption

A product host that elects to adopt Accounting should compose the layers explicitly:

1. **Capability/domain:** depend on `alhambra_accounting` for scope, exact posting, chart-of-accounts and financial-period contracts.
2. **Application orchestration:** provide host-owned authorization, actor identity, posting policy, transaction coordination and workflow orchestration. Do not place these policies in the SQLite adapter.
3. **Persistence:** select `alhambra_accounting_sqlite` only for an embedded/single-host deployment, or implement/inject a suitable service-backed adapter for multi-host deployment.
4. **Trusted scope:** derive tenant, legal entity and company from authenticated host context. Never accept scope as an untrusted UI-supplied value.
5. **Outbox:** host owns delivery, retries, deduplication, monitoring and dead-letter handling.
6. **Lifecycle and operations:** host owns database path/connection lifetime, backup/restore, encryption, retention, upgrade scheduling and recovery.
7. **Plugin/UI:** expose Accounting screens and navigation only through an optional domain plugin/application pack. Keep UI separate from domain and persistence packages.

## Actions and non-actions

- Keep `ky_accounting_sqlite` and its legacy double-based adapter until real source, external-consumer and deployment evidence permits retirement.
- Keep the compatibility barrel while downstream consumers migrate.
- Do not add Accounting to the generic Alhambra app or platform plugin bundle by default.
- Do not infer that no external consumers exist from the absence of in-repository manifest edges.
- Do not migrate, rewrite or delete persisted rows without identified database owners and a tested migration/rollback plan.
- Treat PR #1050 as pending until its package, test and architecture workflows complete.

## Next gate

The next implementation gate is a reusable, optional Accounting host-composition contract: define the minimum host-provided scope, authorization, storage lifecycle, outbox and plugin registration interfaces without binding the neutral framework to SQLite or a specific product. Implement a concrete composition only in a consuming product that has a verified need and can supply those contracts.
