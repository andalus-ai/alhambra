# Persistence and Bootstrap Capability Ownership Consolidation M41

## Decision

Alhambra must reuse existing persistence, storage, lifecycle, backup, security and
recovery capabilities. M41 does not introduce a generic bootstrap package or
rename existing packages. The current POS bootstrap package remains POS-specific
until a second independent domain demonstrates the same abstraction with the same
semantics.

The first implementation is a repository ownership audit and migration policy,
not a claim that the production POS bootstrap is complete.

## Canonical ownership

| Capability | Existing owner | Boundary and reuse decision |
|---|---|---|
| Generic local key/value storage | `alhambra_data` | Canonical engine-neutral `LocalStore`; do not add another generic key/value contract. |
| Secure secret storage | `alhambra_data` | Canonical `SecureStore`; cryptographic key policy and platform protection remain separate concerns. |
| Structured database access | `alhambra_data` | Canonical `Database` and transaction port; adapters belong in `alhambra_data_*`. |
| Database/platform adapters | `alhambra_data_file_local`, `alhambra_data_prefs`, `alhambra_data_secure`, `alhambra_data_sembast`, `alhambra_data_sqflite`, `alhambra_data_sqlite` | Reuse the adapter matching the actual storage semantics. Do not create a POS-only generic database abstraction. |
| Composition snapshot persistence | `alhambra_plugin_api` / `alhambra_plugin_runtime` | Composition graph snapshots and restoration only; not a general application-store bootstrap framework. |
| Composition lifecycle event and maintenance stores | `alhambra_plugin_api` with lifecycle store adapters | Owns composition lifecycle history and maintenance audit, not arbitrary domain records. |
| Lifecycle store adapter contract tests | `alhambra_lifecycle_store_test` | Reusable test helpers for the specific composition lifecycle store contracts. Not a general-purpose evidence-source test framework. |
| Plugin installation backup/restore contracts | `alhambra_plugin_api` | Owns plugin-install backup inventory and verification contracts; do not reuse its plugin-specific component vocabulary for POS or finance. |
| Plugin recovery archive/provenance conformance | `alhambra_plugin_test` | Reusable within plugin recovery contracts only; not a generic persistence conformance package. |
| POS outbox persistence port | `alhambra_commerce_pos_storage` | POS outbox snapshot semantics only. It must remain independent of a particular engine. |
| POS Sembast adapter | `alhambra_commerce_pos_sembast` | Optional POS-specific adapter; does not become the canonical Sembast adapter for all Alhambra domains. |
| POS bootstrap evidence and reservation policy | `alhambra_commerce_pos_bootstrap` | POS-specific evidence vocabulary (outbox, POS manifest, POS journal, legacy POS persistence and store/key metadata). Host-owned authorization and atomicity remain mandatory. |
| POS cryptographic integration | `alhambra_commerce_pos_crypto` | POS-specific integration only; generic secure storage remains owned by `alhambra_data` and its adapters. |
| Backup/recovery archive infrastructure | Existing `alhambra_plugin_api`, `alhambra_plugin_runtime`, recovery packages and documented host contracts | Reuse only where semantics match. Plugin-install and composition recovery are not interchangeable with business-data backup. |

## Naming and package rules

1. Keep names aligned with the capability owner, not the first consumer. Existing
   `alhambra_data` and `alhambra_data_*` names remain the general storage
   foundation and adapters.
2. Keep `alhambra_commerce_pos_*` names for POS-specific contracts and
   implementations. POS evidence kinds must not be renamed to generic terms
   merely to imply cross-domain reuse.
3. Do not create parallel packages such as `alhambra_persistence`,
   `alhambra_bootstrap`, `alhambra_recovery` or a second secure-store/database
   package without a verified capability gap and at least two real consumers.
4. Do not move code based on lexical similarity. A capability is shared only
   when ownership, invariants, lifecycle, authorization and failure semantics
   are genuinely the same.
5. Keep contracts engine-neutral; put concrete engine integrations in existing
   adapter families. Domain-specific schemas, evidence categories and
   initialization policies stay with their domain.
6. A new shared package requires a catalog entry, dependency-closure review,
   source-consumer inventory, migration plan and tests proving the shared
   contract against independent domain consumers.

## What is shared, and what is not

The following are potentially reusable concepts, but M41 does not establish a
new public API for them:

- a tri-state persisted-state observation (present / absent / unknown);
- scoped evidence inspection using trusted host identity;
- atomic inspect-and-reserve coordination;
- conformance fixtures and failure injection;
- durable initialization and recovery guarantees.

These concepts must not be extracted just because POS uses them. In particular,
POS evidence categories encode business-specific facts. A generic observation
type is justified only if it can be expressed without POS terminology and if
another real domain needs the same contract. Atomic reservation is a host
transaction/locking guarantee, not something a sequential collector can claim.

## POS-specific release boundary

The POS bootstrap package currently contains a conservative evidence inventory,
classifier, source interface and sequential collector. The collector always
reports a non-atomic inventory. It may support diagnostics and positive
existing-store detection; it cannot authorize a new store.

A production host must implement and independently verify the complete
inspect-and-reserve operation across every required POS evidence source under
one lock or serializable transaction. A successful isolated unit test or
`inspectionWasAtomic` flag alone is not proof of atomicity.

The existing Sembast POS adapter is an optional adapter and a useful reference
implementation. It does not establish production encryption, key lifecycle,
cross-process coordination, platform durability or coordinated backup/restore.

## M41 disposition

- No new runtime package.
- No package rename or compatibility facade.
- No duplicate generic persistence, bootstrap or recovery contract.
- Existing shared storage and lifecycle owners are documented as canonical.
- POS-specific evidence and outbox contracts remain in POS packages.
- Further extraction is gated on a second concrete consumer and a semantic
  equivalence review.

## Next implementation sequence

1. **M42 — POS evidence-source conformance:** add POS contract tests using the
   existing test infrastructure where appropriate; exercise the actual
   Sembast evidence adapter and define host adapter obligations. Do not create a
   generic package solely for POS.
2. **M43 — Atomic host bootstrap:** implement and verify a real host-owned
   inspect-and-reserve boundary.
3. **M44 — Storage and key lifecycle:** select existing storage/security
   adapters and close production encryption/key-management gaps.
4. **M45 — Durability and recovery:** prove interruption, corruption,
   backup/restore and platform behavior against the selected implementation.
5. **M46 — POS application integration:** wire the qualified host implementation.
6. **M47 — Release qualification:** publish only packages whose API, CI,
   platform and operational evidence meet their declared release profile.

## Validation limits

This milestone is an ownership and architecture decision based on the current
repository package graph and inspected public contracts. It does not claim that
Dart tests, formatters, analyzers, device tests or production durability tests
were executed. Those must run in the repository CI and on supported platforms.
